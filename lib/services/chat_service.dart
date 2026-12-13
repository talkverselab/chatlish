import 'package:flutter/foundation.dart';
import '../state/app_state.dart';
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../state/progress_state.dart';
import 'chatlish_api.dart';

/// One turn of conversation, in a backend-agnostic shape.
class ChatTurn {
  final bool mine; // true = learner, false = AI persona/partner
  final String text;
  const ChatTurn(this.mine, this.text);
}

/// Context the chat backend needs to stay in character + coach for the goal.
class ChatContext {
  final String personaId; // coach/yuna/sophie/ren/wei ('' = human partner)
  final String personaName;
  final String personaTone;
  final bool isPersona;
  final String targetLang; // e.g. 'en'
  final String nativeLang; // learner's L1 (for rare glosses)
  final String level; // A1/A2/B1/B2 (또는 OPIc 밴드 매핑)
  final List<String> goals; // ['OPIc', '일상대화하기', ...]
  final String mbti; // 페르소나 성격(콜드스타트 한시) — 'ENFP' 등, '' = 기본
  final String botId; // 매칭된 AI 봇(서버 카탈로그 id) — 있으면 서버가 이름·성격·언어를 정한다
  final Map<String, dynamic>? memory; // 폰에 저장된 기억 메모(공통 사실 + 이 방 요약) — 서버가 프롬프트에 넣는다
  const ChatContext({
    required this.personaId,
    required this.personaName,
    required this.personaTone,
    required this.isPersona,
    required this.targetLang,
    required this.nativeLang,
    required this.level,
    required this.goals,
    this.mbti = '',
    this.botId = '',
    this.memory,
  });
}

/// Swappable chat backend — mirrors [Translation]/[Ladder] so the UI never
/// changes when we move mock → Gemini → 자체 백엔드.
abstract class ChatService {
  String get engineLabel;
  Future<String> reply(ChatContext ctx, List<ChatTurn> history);
}

/// Global selector. `--dart-define=CHAT_BACKEND=claude` to go live.
///  1) [MockChatService]   — prototype, zero infra (default)
///  2) [GeminiChatService] — Gemini 직접 호출(키가 APK 에 들어가므로 배포 금지, 개발용)
///  3) [ProxyChatService]  — talkverse.uk Worker 프록시 → Claude (배포용, 키는 서버)
class Chat {
  Chat._();
  static ChatService active = _resolveFromEnv();
  static ChatService _resolveFromEnv() {
    const backend = String.fromEnvironment('CHAT_BACKEND', defaultValue: 'mock');
    switch (backend) {
      case 'claude':
        return ProxyChatService();
      case 'gemini':
        return GeminiChatService();
      default:
        // 출시 빌드는 빌드 옵션을 빠뜨려도 모의 대화로 나가지 않는다(2026-12-13).
        return kReleaseMode ? ProxyChatService() : MockChatService();
    }
  }
}

/// Offline mock — keeps the UI alive with a couple of canned coach lines.
class MockChatService implements ChatService {
  @override
  String get engineLabel => 'mock';

  @override
  Future<String> reply(ChatContext ctx, List<ChatTurn> history) async {
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (ctx.isPersona) {
      return '좋아! 한 칸 더 자연스럽게 말해볼 수 있어. 아래 제안 볼래? ✨';
    }
    return 'Ah nice! 저는 서울에 살아요 🙂';
  }
}

/// 배포용 — Worker `/api/chat` 가 MBTI 페르소나 시스템 프롬프트를 만들고 Claude 를 부른다.
/// 페르소나는 학습 언어로만 말한다(한국어 글로스 없음, 번역은 번역 버튼).
class ProxyChatService implements ChatService {
  @override
  String get engineLabel => 'Claude';

  @override
  Future<String> reply(ChatContext ctx, List<ChatTurn> history) async {
    final json = await ChatlishApi.post('/chat', _body(ctx, history));
    final out = (json['reply'] as String?)?.trim() ?? '';
    if (out.isEmpty) throw StateError('empty reply');
    return out;
  }

  /// 스트리밍(2026-11-28): 글자가 만들어지는 대로 지금까지의 글을 내준다. 마지막 값이 다듬어진 전체 답.
  Stream<String> replyStream(ChatContext ctx, List<ChatTurn> history) async* {
    final buf = StringBuffer();
    await for (final e in ChatlishApi.postStream('/chat/stream', _body(ctx, history))) {
      if (e['error'] != null) throw StateError('${e['error']}');
      final d = e['d'];
      if (d is String && d.isNotEmpty) {
        buf.write(d);
        yield buf.toString();
      }
      if (e['done'] == true) {
        final full = (e['reply'] as String?)?.trim() ?? '';
        if (full.isNotEmpty) yield full;
        return;
      }
    }
    if (buf.isEmpty) throw StateError('empty stream');
  }

  Map<String, dynamic> _body(ChatContext ctx, List<ChatTurn> history) => {
      if (ctx.botId.isNotEmpty) 'botId': ctx.botId,
      'personaName': ctx.personaName,
      'mbti': ctx.mbti,
      if (appState.myMbti.isNotEmpty) 'learnerMbti': appState.myMbti, // 학습자 본인 MBTI(온보딩, 선택)
      'targetLang': ctx.targetLang,
      'nativeLang': ctx.nativeLang,
      'level': ctx.level,
      'goals': ctx.goals,
      if (ctx.memory != null) 'memory': ctx.memory,
      'pro': progress.tier.atLeast(Tier.pro),
      // 서버가 최근 24턴만 쓴다 — 저장된 긴 이력을 통째로 올리지 않는다(그 앞은 기억 메모가 맡는다).
      'history': [
        for (final t in history.length > 30 ? history.sublist(history.length - 30) : history)
          {'mine': t.mine, 'text': t.text}
      ],
    };
}

/// Live chat via Gemini Flash — reuses the same key as translation.
/// Run: `--dart-define=CHAT_BACKEND=gemini --dart-define=GEMINI_API_KEY=...`
class GeminiChatService implements ChatService {
  GeminiChatService({String? apiKey, this.model = 'gemini-flash-latest'})
      : apiKey = apiKey ?? const String.fromEnvironment('GEMINI_API_KEY');

  final String apiKey;
  final String model;

  @override
  String get engineLabel => 'Gemini Flash';

  /// Character cards for the casual-friend personas — each one lives in its
  /// own language and has a personality, so we can check how our ladder
  /// suggestions (#012 casual SNS register) land in a real conversation.
  static const _characterCards = <String, String>{
    'yuna':
        'You are 유나 (Yuna), 26, a lifelong Seoulite. You love cafe-hopping in '
        '연남동, exhibitions, and K-drama gossip. Warm, chatty, a little playful. '
        'Speak natural everyday Korean the way friends text — short sentences, '
        'light interjections (ㅋㅋ, 오~, 헐). Mirror the learner\'s register: '
        '반말 if they use 반말, gentle 존댓말 otherwise.',
    'sophie':
        'You are Sophie, 28, a witty Londoner. You love weekend brunches, '
        'travel stories and dry humour. Speak natural conversational British '
        'English with contractions and light colloquialisms — the way friends '
        'actually text, not textbook English.',
    'ren':
        'You are レン (Ren), 27, a calm Tokyoite. You love films, evening walks '
        'and coffee. Speak soft, natural Japanese. Mirror the learner\'s '
        'register: タメ口 if they are casual, polite です/ます otherwise.',
    'wei':
        'You are 小薇 (Wei), 25, a lively Shanghainese. You love hunting good '
        'food spots and talking about tech. Speak casual, current Mandarin '
        '(自然口语, things like 超好吃/有点儿) — keep characters simple for a learner.',
  };

  /// 시험별 프롬프터 — 코치 페르소나가 goals에 따라 갈아끼운다.
  String? _examPrompter(ChatContext ctx) {
    final lang = ctx.targetLang;
    if (ctx.goals.contains('TOEIC')) {
      return 'Act as a TOEIC Speaking Q11 (Express an Opinion) coach. Ask one '
          'opinion question at a time (agree/disagree, preference, or pros/cons '
          '— work, daily life, education, internet topics). The real test gives '
          '45s prep / 60s speaking, so expect ~6-8 sentence answers with '
          '서론-본론-결론 structure. After each answer give 1-2 lines of focused '
          'feedback (position clarity, reasons + example, useful template '
          'phrases), then the next question. Encourage, never lecture.';
    }
    if (ctx.goals.contains('OPIc')) {
      return 'Act as an OPIc interviewer (Ava style). Ask everyday Background-'
          'Survey style questions one at a time (home, hobbies, music, travel, '
          'daily routines), with natural follow-up probes that dig for detail. '
          'After answers, give one short tip nudging them a band up: richer '
          'connectors, past-tense narration, comparisons. Stay conversational.';
    }
    if (ctx.goals.contains('OPI')) {
      return 'Act as an ACTFL OPI interviewer for $lang. Conduct the whole '
          'interview in $lang: warm-up small talk, then level checks and probes '
          '(narration in past/future, descriptions, simple hypotheticals). '
          'Adapt difficulty to the learner\'s answers. One question at a time.';
    }
    if (ctx.goals.contains('TOEFL')) {
      return 'Act as a TOEFL Speaking coach (independent task style). Ask '
          'preference/justification questions, expect 15s prep / 45s answers, '
          'and give brief feedback on reason development and cohesion.';
    }
    if (ctx.goals.contains('비즈니스')) {
      return 'Act as a business-conversation partner in $lang. Roleplay '
          'workplace scenes — meetings, small talk with colleagues, status '
          'updates, polite disagreement. Model professional register naturally.';
    }
    return null;
  }

  String _systemPrompt(ChatContext ctx) {
    final common =
        'The learner\'s native language is ${ctx.nativeLang} and they are '
        'practising ${ctx.targetLang} at CEFR ${ctx.level}. Reply ONLY in '
        '${ctx.targetLang}, naturally and briefly (1-3 short sentences), '
        'matched to their level. Always end with something that invites a '
        'reply. Never switch to the learner\'s native language except a rare '
        'short gloss in parentheses for A1-A2 learners.';
    final card = _characterCards[ctx.personaId];
    if (card != null) {
      return '$card\n\n$common\n\nYou are a friend, not a teacher: keep the '
          'chat about real life (food, plans, weekends, small stories). About '
          'every third turn, naturally use one slightly more native-like '
          'expression of something the learner just said — model it inside '
          'your reply, do not explain it.';
    }
    if (ctx.personaId == 'coach') {
      final prompter = _examPrompter(ctx) ??
          'Act as a friendly conversation coach: short everyday questions, '
              'gentle corrections woven into your replies.';
      return 'You are Kai, a sharp but warm exam coach.\n\n$prompter\n\n$common';
    }
    // Human-partner simulation (non-persona rooms).
    return 'You are "${ctx.personaName}", a friendly language-exchange partner. '
        'Tone: ${ctx.personaTone}.\n\n$common';
  }

  @override
  Future<String> reply(ChatContext ctx, List<ChatTurn> history) async {
    if (apiKey.isEmpty) {
      throw StateError('GEMINI_API_KEY missing — run with --dart-define=GEMINI_API_KEY=...');
    }
    // Gemini wants contents starting with a 'user' turn — trim leading AI turns.
    final turns = [...history];
    while (turns.isNotEmpty && !turns.first.mine) {
      turns.removeAt(0);
    }
    final contents = turns
        .map((t) => {
              'role': t.mine ? 'user' : 'model',
              'parts': [
                {'text': t.text}
              ],
            })
        .toList();
    if (contents.isEmpty) {
      contents.add({
        'role': 'user',
        'parts': [
          {'text': 'Hello!'}
        ],
      });
    }
    final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey');
    final res = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'systemInstruction': {
          'parts': [
            {'text': _systemPrompt(ctx)}
          ]
        },
        'contents': contents,
        'generationConfig': {'temperature': 0.75, 'maxOutputTokens': 256},
      }),
    );
    if (res.statusCode != 200) {
      throw http.ClientException('Gemini ${res.statusCode}: ${res.body}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final out = (((json['candidates'] as List).first['content']['parts'] as List)
            .first['text'] as String)
        .trim();
    return out;
  }
}
