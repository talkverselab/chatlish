import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../l10n/tr.dart';
import '../state/app_state.dart';
import '../state/progress_state.dart';
import 'chatlish_api.dart';

/// Result of a translation, carrying which engine produced it so the UI can
/// surface the cascade tier (mock / Gemini Flash / TranslateGemma 12B·4B).
class TranslationResult {
  final String text;
  final String engine;
  const TranslationResult(this.text, this.engine);
}

/// Swappable translation backend.
///
/// The app only ever talks to this interface, so we can move from a free local
/// mock → a hosted API (Gemini Flash) → self-hosted TranslateGemma (Ollama)
/// endpoint without touching any UI code. See [Translation.active].
abstract class TranslationService {
  String get engineLabel;
  Future<TranslationResult> translate(String text, {required String from, required String to});
}

/// Global selector. Flip `active` (or wire it to a settings screen / dart-define)
/// to change the whole app's translation backend.
///
/// Tiers, per the cascade plan:
///  1) [MockTranslationService]        — prototype, zero infra (default)
///  2) [GeminiFlashTranslationService] — hosted API, no GPU
///  3) `gemma` — self-hosted TranslateGemma on the PC via Ollama:
///     12B on the RTX 3090 (primary, 30s) → 4B on the RTX 2060 (backup, 90s), wrapped in
///     [FallbackTranslationService] so a busy/down primary never blocks the UI.
///     Endpoints: `--dart-define=TRANSLATE_ENDPOINT=http://<PC>:11435/v1/chat/completions`
///     and `--dart-define=TRANSLATE_FALLBACK_ENDPOINT=http://<PC>:11434/v1/chat/completions`.
class Translation {
  Translation._();

  static TranslationService active = _resolveFromEnv();

  static TranslationService _resolveFromEnv() {
    const backend = String.fromEnvironment('TRANSLATE_BACKEND', defaultValue: 'mock');
    switch (backend) {
      case 'gemini':
        return GeminiFlashTranslationService();
      case 'gemma':
        return FallbackTranslationService([
          // 2026-11-26: 맨 앞 = 서버 경유(talkverse.uk/api/translate → GB10 TranslateGemma 27B). Tailscale 이 필요 없다.
          // 아래 직접 연결 둘은 서버가 안 될 때의 예비(테일넷 안에서만 닿는다).
          ChatlishTranslationService(),
          // 주력 = GB10 TranslateGemma 27B(2026-11-25), 모델 이름은 TRANSLATE_MODEL 로 바꿀 수 있다.
          TranslateGemmaService(
            model: const String.fromEnvironment('TRANSLATE_MODEL', defaultValue: 'translategemma:27b'),
            label: 'TranslateGemma 27B',
          ),
          TranslateGemmaService(
            endpoint: const String.fromEnvironment('TRANSLATE_FALLBACK_ENDPOINT',
                defaultValue: 'http://localhost:11434/v1/chat/completions'),
            model: 'translategemma:4b',
            label: 'TranslateGemma 4B',
            // 2060 첫 로딩(HDD)이 ~60초 — 백업은 콜드 스타트까지 기다린다 (2026-09-28 실측 63초).
            timeout: const Duration(seconds: 90),
          ),
        ]);
      default:
        return MockTranslationService();
    }
  }
}

/// 서버 경유 번역 — Worker `/api/translate` → M6 게이트웨이 → GB10 TranslateGemma 27B(보조 2060 4B).
class ChatlishTranslationService implements TranslationService {
  @override
  String get engineLabel => 'TranslateGemma 27B';

  @override
  Future<TranslationResult> translate(String text, {required String from, required String to}) async {
    final r = await ChatlishApi.post(
        '/translate',
        {
          'text': text,
          'from': from,
          'to': to,
          'quality': appState.translateFast ? 'fast' : 'best',
          'pro': progress.tier.atLeast(Tier.pro),
          'tz': DateTime.now().timeZoneOffset.inMinutes,
        },
        timeout: const Duration(seconds: 32));
    final out = ((r['text'] as String?) ?? '').trim();
    if (out.isEmpty) throw http.ClientException('empty translation');
    final m = (r['model'] as String?) ?? '';
    // 정확한 번역(27B)은 무료 하루 10개 — 남은 수를 번역 아래에 같이 알려 준다.
    final left = (r['bestLeft'] as num?)?.toInt();
    final wantBest = !appState.translateFast;
    var label = m.contains(':4b')
        ? tr('빠른 번역', 'Fast translation', ja: '高速翻訳', zh: '快速翻译', tw: '快速翻譯')
        : m.contains(':12b')
            ? tr('빠른 번역', 'Fast translation', ja: '高速翻訳', zh: '快速翻译', tw: '快速翻譯')
            : m.contains('27b')
                ? tr('정확한 번역', 'Accurate translation', ja: '正確な翻訳', zh: '精准翻译', tw: '精準翻譯')
                : tr('번역', 'Translation', ja: '翻訳', zh: '翻译', tw: '翻譯');
    if (left != null && wantBest) {
      final perDay = (r['bestPerDay'] as num?)?.toInt() ?? 10;
      label += left > 0
          ? tr(' · 정확한 번역 오늘 $left개 남음', ' · $left accurate left today', ja: ' · 正確な翻訳は今日あと$left回', zh: ' · 今天还剩 $left 次精准翻译', tw: ' · 今天還剩 $left 次精準翻譯')
          : (m.contains('27b')
              ? tr(' · 오늘의 정확한 번역을 다 썼어요', ' · That was your last accurate translation today', ja: ' · 今日の正確な翻訳を使い切りました', zh: ' · 今天的精准翻译已用完', tw: ' · 今天的精準翻譯已用完')
              : tr(' · 정확한 번역은 하루 $perDay개 (Pro 무제한)', ' · $perDay accurate translations a day (unlimited with chatlish+)', ja: ' · 正確な翻訳は1日$perDay回（chatlish+は無制限）', zh: ' · 精准翻译每天 $perDay 次（chatlish+ 无限制）', tw: ' · 精準翻譯每天 $perDay 次（chatlish+ 無限制）'));
    }
    return TranslationResult(out, label);
  }
}

/// Tries each backend in order; the first success wins. The result's `engine`
/// names the tier that actually answered, so the UI shows when the backup ran.
class FallbackTranslationService implements TranslationService {
  FallbackTranslationService(this.chain) : assert(chain.isNotEmpty);
  final List<TranslationService> chain;

  @override
  String get engineLabel => chain.first.engineLabel;

  @override
  Future<TranslationResult> translate(String text, {required String from, required String to}) async {
    Object? lastError;
    for (final s in chain) {
      try {
        return await s.translate(text, from: from, to: to);
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError!;
  }
}

/// Free, offline mock. Uses a small phrasebook for the demo lines and a tidy
/// placeholder for anything else — enough to exercise the UI end-to-end.
class MockTranslationService implements TranslationService {
  @override
  String get engineLabel => 'mock';

  static const _phrasebook = <String, String>{
    '안녕 John! 오늘은 카페에서 주문하는 상황을 연습해볼까? ☕':
        'Hi John! Want to practice ordering at a cafe today?',
    'Hi! 반가워요 😊 한국어 연습 같이 해요': 'Hi! Nice to meet you, let’s practice Korean together.',
    '좋아! 한 칸 더 자연스럽게 말해볼 수 있어. 아래 제안 볼래? ✨':
        'Nice! You can say it one notch more naturally — check the suggestions.',
    'Ah nice! 저는 서울에 살아요 🙂': 'Ah nice! I live in Seoul.',
  };

  @override
  Future<TranslationResult> translate(String text, {required String from, required String to}) async {
    await Future<void>.delayed(const Duration(milliseconds: 280)); // feel of work
    final hit = _phrasebook[text.trim()];
    return TranslationResult(hit ?? '[$from→$to] $text', engineLabel);
  }
}

/// Live translation via Google Gemini Flash — matches the cascade memo
/// (번역 = Gemini Flash). Runs anywhere (HTTP only, no GPU). Provide the key
/// with `--dart-define=GEMINI_API_KEY=...`.
class GeminiFlashTranslationService implements TranslationService {
  GeminiFlashTranslationService({String? apiKey, this.model = 'gemini-flash-latest'})
      : apiKey = apiKey ?? const String.fromEnvironment('GEMINI_API_KEY');

  final String apiKey;
  final String model;

  @override
  String get engineLabel => 'Gemini Flash';

  @override
  Future<TranslationResult> translate(String text, {required String from, required String to}) async {
    if (apiKey.isEmpty) {
      throw StateError('GEMINI_API_KEY missing — run with --dart-define=GEMINI_API_KEY=...');
    }
    final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey');
    final prompt =
        'Translate the following text from $from to $to. Return ONLY the translation, no quotes or notes.\n\n$text';
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt}
            ]
          }
        ],
        'generationConfig': {'temperature': 0.2}
      }),
    );
    if (res.statusCode != 200) {
      throw http.ClientException('Gemini ${res.statusCode}: ${res.body}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final out = (((json['candidates'] as List).first['content']['parts'] as List).first['text'] as String).trim();
    return TranslationResult(out, engineLabel);
  }
}

/// Self-hosted TranslateGemma served by Ollama on the PC (OpenAI-compatible
/// `/v1/chat/completions`). NEVER run on the dev laptop. Default = 12B on the
/// 3090 instance; the 4B backup on the 2060 instance is the same class with a
/// different endpoint/model (see [Translation]).
class TranslateGemmaService implements TranslationService {
  TranslateGemmaService({
    String? endpoint,
    this.model = 'translategemma:12b',
    this.label = 'TranslateGemma 12B',
    this.timeout = const Duration(seconds: 30), // 넘으면 백업으로 — 3090 은 keep_alive 3m 라 가끔 콜드 로딩
  }) : endpoint = endpoint ??
            const String.fromEnvironment('TRANSLATE_ENDPOINT',
                defaultValue: 'http://localhost:11435/v1/chat/completions');

  final String endpoint;
  final String model;
  final String label;
  final Duration timeout;

  @override
  String get engineLabel => label;

  /// TranslateGemma's recommended single-turn prompt (no system message).
  static String prompt(String text, {required String from, required String to}) {
    final src = from == 'auto' ? 'the source language' : from;
    return 'You are a professional translator into $to. Accurately convey the meaning and '
        'nuances of the original text while adhering to $to grammar, vocabulary, and cultural '
        'sensitivities. Produce only the $to translation, without any additional explanations '
        'or commentary. Please translate the following text from $src into $to:\n\n\n$text';
  }

  @override
  Future<TranslationResult> translate(String text, {required String from, required String to}) async {
    // 연결 불가(폰 Tailscale 꺼짐·PC 꺼짐·포트 닫힘)를 30/90초 타임아웃까지 기다리지 않고
    // 바로 다음 계층으로 넘긴다 — Ollama `/api/version` 4초 프로브 (2026-10-19).
    try {
      await http
          .get(Uri.parse(endpoint).replace(path: '/api/version'))
          .timeout(const Duration(seconds: 4));
    } catch (e) {
      throw http.ClientException('$label unreachable: $e');
    }
    final res = await http
        .post(
          Uri.parse(endpoint),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'model': model,
            'temperature': 0.1,
            'messages': [
              {'role': 'user', 'content': prompt(text, from: from, to: to)}
            ],
          }),
        )
        .timeout(timeout);
    if (res.statusCode != 200) {
      throw http.ClientException('$label ${res.statusCode}: ${res.body}');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final out = (json['choices'][0]['message']['content'] as String).trim();
    return TranslationResult(out, engineLabel);
  }
}
