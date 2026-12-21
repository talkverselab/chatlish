import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/bot_repository.dart';
import '../models/models.dart';
import '../l10n/tr.dart';
import '../state/app_state.dart';
import '../state/progress_state.dart';
import 'chatlish_api.dart';
import 'memory_service.dart';

/// 대화 리포트(2026-11-26) — 폰에 저장된 내 대화를 서버(GB10 Gemma 4)가 분석한 결과.
///
/// 흐름: [generate] → Worker `/api/report`(번호만 받음) → 4초마다 `/api/report/get` → 끝나면 폰에 저장.
/// 서버는 대화 원문을 저장하지 않는다(결과만 메모리에 1시간). 리포트는 학습 언어마다 한 장(가장 최근 것).
class ConversationReport {
  ConversationReport(this.json, this.at);
  final Map<String, dynamic> json;
  final DateTime at;

  String get summary => (json['summary'] as String?) ?? '';
  String get level => (json['level'] as String?) ?? '';
  int get turns => (json['turns'] as num?)?.toInt() ?? 0;
  /// 3축 평가(자연스러움·활용도·학습 가치) — 점수와 한 줄 근거. 옛 리포트에는 없다(null).
  bool get hasAxes => json['axes'] is Map;
  int axisScore(String k) => (((json['axes'] as Map?)?[k] as Map?)?['score'] as num?)?.toInt() ?? 0;
  String axisNote(String k) => '${((json['axes'] as Map?)?[k] as Map?)?['note'] ?? ''}';
  List<Map<String, dynamic>> _maps(String k) =>
      [for (final x in (json[k] as List? ?? const [])) if (x is Map) x.cast<String, dynamic>()];
  List<Map<String, dynamic>> get corrections => _maps('corrections');
  List<Map<String, dynamic>> get weaknesses => _maps('weaknesses');
  /// 모국어로 말해 번역되어 올라간 음성 메시지 — 말하고 싶었던 표현(native → target, tip).
  List<Map<String, dynamic>> get wanted => _maps('wanted');
  List<String> get next => [for (final x in (json['next'] as List? ?? const [])) '$x'];
  /// 지난 리포트의 약점 가운데 이번 대화에서 고쳐진 것(서버가 증거가 있을 때만 준다).
  List<String> get improved => [for (final x in (json['improved'] as List? ?? const [])) '$x'];
}

class ReportService extends ChangeNotifier {
  /// 리포트 한 장 = 직접 쓴 문장 10개(사용자 지시 2026-11-26 "최소 10개는 분석해야 한다. 대화 10개를 묶어서 리포트 하나로").
  /// 오래된 것부터 차례로(선입선출) — 한 번 분석한 문장은 다음 리포트에 다시 쓰지 않는다.
  static const minTurns = 10;
  static const batch = 10;
  static const _seenKey = 'conv_report_seen_v1';
  bool running = false;
  /// 무료 리포트가 서버에서 차례를 기다리는 중(2026-12-04 "만들어지면 알려 드려요" — 유료는 줄 없이 바로 만든다).
  bool queued = false;
  int ahead = 0; // 앞에 있는 리포트 수
  int eta = 0; // 어림 대기 초
  /// 기다리던 리포트가 방금 도착함 — 화면이 한 번 알리고 [ackArrived] 로 끈다.
  bool arrived = false;
  void ackArrived() {
    if (!arrived) return;
    arrived = false;
    notifyListeners();
  }

  /// 리포트 한 장이 도착했을 때(포인트 새로 고침·복습 알림 예약 — main 이 건다).
  void Function(ConversationReport r)? onDone;

  int elapsed = 0; // 만드는 중 경과 초
  String? error;
  SharedPreferences? _prefs;

  Future<void> init() async => _prefs ??= await SharedPreferences.getInstance();

  String _key(String lang) => 'conv_report_v1_$lang';

  /// 리포트 기록(2026-12-11 사용자 "보고서는 3달을 저장하자"): 언어마다 최근 것부터, 90일 지난 것은 뺀다.
  static const keepDays = 90;
  String _histKey(String lang) => 'conv_reports_v2_$lang';

  List<ConversationReport> history(String lang) {
    final p = _prefs;
    if (p == null) return const [];
    final out = <ConversationReport>[];
    final cut = DateTime.now().subtract(const Duration(days: keepDays));
    for (final raw in [...(p.getStringList(_histKey(lang)) ?? const <String>[]), if (p.getString(_key(lang)) != null) p.getString(_key(lang))!]) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        final at = DateTime.parse(m['at'] as String);
        if (at.isBefore(cut) || out.any((r) => r.at == at)) continue;
        out.add(ConversationReport((m['r'] as Map).cast<String, dynamic>(), at));
      } catch (_) {}
    }
    out.sort((a, b) => b.at.compareTo(a.at));
    return out;
  }

  Future<void> _addHistory(String lang, String raw) async {
    final p = _prefs;
    if (p == null) return;
    final cut = DateTime.now().subtract(const Duration(days: keepDays));
    final keep = <String>[raw];
    for (final old in [...(p.getStringList(_histKey(lang)) ?? const <String>[]), if (p.getString(_key(lang)) != null) p.getString(_key(lang))!]) {
      try {
        final at = DateTime.parse((jsonDecode(old) as Map)['at'] as String);
        if (!at.isBefore(cut) && !keep.contains(old)) keep.add(old);
      } catch (_) {}
    }
    await p.setStringList(_histKey(lang), keep);
    await p.remove(_key(lang)); // 예전 한 장짜리 자리는 기록으로 옮겼다
  }

  /// 화면 시험용(integration_test): 서버에서 받은 결과를 기록에 넣는다.
  @visibleForTesting
  Future<void> debugSave(String lang, Map<String, dynamic> result) async {
    await init();
    await _addHistory(lang, jsonEncode({'at': DateTime.now().toIso8601String(), 'r': result}));
    onDone?.call(saved(lang)!);
    notifyListeners();
  }

  ConversationReport? saved(String lang) {
    final h = history(lang);
    return h.isEmpty ? null : h.first;
  }

  // 문장 식별자: 방 + 시각 + 글(같은 방에서 같은 시각에 같은 글을 두 번 보낸 경우만 겹친다)
  String _mid(String room, ChatMessage m) {
    var h = 0x811c9dc5;
    for (final c in '$room|${m.time}|${m.text}'.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return h.toRadixString(16);
  }

  Set<String> _seen() => (_prefs?.getStringList(_seenKey) ?? const <String>[]).toSet();

  bool _own(ChatMessage m) =>
      m.mine && m.text.trim().isNotEmpty && m.usedLevel == null && !(m.audioPath != null && (m.translation ?? '').trim().isNotEmpty);

  /// 리포트에 넣을 만한 문장인가(2026-11-28 사용자 "리포트에 넣을 만한 10개"): "ok"·"yes" 같은 짧은 답은 세지 않는다.
  /// 띄어 쓰는 언어는 낱말 3개 이상, 띄어 쓰지 않는 언어(중국어·일본어·태국어 등)는 글자 6자 이상.
  bool _worth(ChatMessage m) {
    final t = m.text.trim();
    final words = t.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    if (words >= 3) return true;
    final spaced = RegExp(r'[A-Za-z\u00C0-\u024F\u0400-\u04FF\uAC00-\uD7A3\u0600-\u06FF\u0900-\u097F\u0370-\u03FF\u0590-\u05FF]').hasMatch(t);
    return !spaced && t.runes.length >= 6;
  }

  /// 한 장을 만들 때 같이 지나간 짧은 답들 — 분석이 끝나면 함께 "본 것"으로 표시해 다음 장에서 다시 걸리지 않게 한다.
  List<String> _skipped = const [];

  /// 이 학습 언어의 방들(AI 친구·코치) — (방 키, 메시지들).
  List<(String, List<ChatMessage>)> _rooms(String lang) {
    final out = <(String, List<ChatMessage>)>[];
    for (final key in chatMemory.roomKeys()) {
      if (key.startsWith('bot:')) {
        final b = BotRepository.byId(key.substring(4));
        if (b == null || b.lang != lang) continue;
      } else if (lang != appState.targetLang) {
        continue;
      }
      final h = chatMemory.loadRoom(key);
      if (h != null && h.messages.isNotEmpty) out.add((key, h.messages));
    }
    return out;
  }

  /// 아직 리포트에 쓰지 않은, 내가 직접 쓴 문장 수(추천 문장·번역된 음성 제외).
  int waitingCount(String lang) {
    final seen = _seen();
    var n = 0;
    for (final (key, msgs) in _rooms(lang)) {
      for (final m in msgs) {
        if (_own(m) && _worth(m) && !seen.contains(_mid(key, m))) n++;
      }
    }
    return n;
  }

  /// 다음 리포트 한 장 분량: 아직 안 쓴 문장을 오래된 것부터 [batch]개. 맥락으로 그 사이의 상대 말·추천 문장·
  /// 번역된 음성(tr·orig, "말하고 싶었던 표현")·이미 분석한 문장(old)을 함께 보낸다. 돌려주는 ids = 이번에 분석하는 문장들.
  (List<Map<String, dynamic>>, List<String>) nextBatch(String lang) {
    final seen = _seen();
    final turns = <Map<String, dynamic>>[];
    final ids = <String>[];
    final skipped = <String>[];
    for (final (key, msgs) in _rooms(lang)) {
      if (ids.length >= batch) break;
      var started = false;
      for (var i = 0; i < msgs.length; i++) {
        final m = msgs[i];
        if (m.text.trim().isEmpty) continue;
        final unseen = _own(m) && !seen.contains(_mid(key, m));
        final fresh = unseen && _worth(m);
        if (!started) {
          if (!fresh) continue;
          started = true;
          // 바로 앞의 상대 말 하나를 맥락으로
          for (var k = i - 1; k >= 0; k--) {
            if (!msgs[k].mine && msgs[k].text.trim().isNotEmpty) {
              turns.add({'mine': false, 'text': msgs[k].text});
              break;
            }
          }
        }
        if (fresh && ids.length >= batch) break;
        final voiceTr = m.mine && m.audioPath != null && (m.translation ?? '').trim().isNotEmpty;
        turns.add({
          'mine': m.mine,
          'text': m.text,
          if (m.mine && m.usedLevel != null) 'sug': true,
          if (voiceTr) 'tr': true,
          if (voiceTr) 'orig': m.translation,
          if (_own(m) && !fresh) 'old': true, // 이미 본 문장 + 너무 짧아 세지 않는 답 — 맥락으로만
        });
        if (fresh) ids.add(_mid(key, m));
        if (unseen && !fresh) skipped.add(_mid(key, m));
      }
    }
    _skipped = skipped;
    return (turns, ids);
  }

  Future<void> _markSeen(List<String> ids) async {
    final all = [...(_prefs?.getStringList(_seenKey) ?? const <String>[]), ...ids];
    await _prefs?.setStringList(_seenKey, all.length > 600 ? all.sublist(all.length - 600) : all);
  }

  // ---- 하루 1개 무료, 추가는 chatlish+(2026-11-26 사용자 지시 "하루한개 무료 추가는 유료") ----
  // 폰에서 먼저 세고, 서버(Worker cl_usage)도 계정별로 센다 — 서버가 402 를 주면 폰의 표시도 맞춘다.
  static const _dayKey = 'conv_report_day_v1';

  String get _today {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  bool get usedFreeToday => _prefs?.getString(_dayKey) == _today;

  /// 새로 만들려면 chatlish+ 가 필요한가(무료·Basic 이 오늘 1개를 이미 만들었을 때). 만들다 만 것을 이어받는 것은 해당 없음.
  bool needsUpgrade(String lang) =>
      !progress.tier.atLeast(Tier.pro) && usedFreeToday && _pending(lang) == null && !running;

  String _pendingKey(String lang) => 'conv_report_pending_v1_$lang';

  /// 서버에서 만드는 중인 리포트 번호와 시작 시각 — 앱이 뒤로 가거나 꺼졌다 켜져도 이어서 받는다(서버는 결과를 1시간 둔다).
  List<String> _pendingIds(String lang) {
    try {
      final m = jsonDecode(_prefs?.getString(_pendingKey(lang)) ?? '{}') as Map<String, dynamic>;
      return [for (final x in (m['ids'] as List? ?? const [])) '$x'];
    } catch (_) {
      return const [];
    }
  }

  (String, DateTime)? _pending(String lang) {
    final raw = _prefs?.getString(_pendingKey(lang));
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final t0 = DateTime.parse(m['t0'] as String);
      if (DateTime.now().difference(t0).inMinutes >= 55) return null;
      return ('${m['id']}', t0);
    } catch (_) {
      return null;
    }
  }

  /// 만들다 만 리포트가 있으면 이어서 받는다(화면을 열 때 부른다).
  Future<void> resume(String lang) async {
    await init();
    if (!running && _pending(lang) != null) await generate(lang);
  }

  /// [shots] = 다른 메신저 대화 캡처(JPEG base64). 주면 우리 앱의 대화 대신 그 캡처로 리포트를 만든다(2026-12-11 — 무료 1장·유료 3장까지).
  Future<void> generate(String lang, {List<String>? shots}) async {
    if (running) return;
    await init();
    var pend = _pending(lang);
    if (pend == null && needsUpgrade(lang)) return; // 화면에서 chatlish+ 안내를 띄운다
    final (turns, ids) = pend == null && shots == null ? nextBatch(lang) : (const <Map<String, dynamic>>[], const <String>[]);
    if (pend == null && shots == null && ids.length < minTurns) {
      error = tr('직접 쓴 문장(낱말 3개 이상)이 $minTurns개 모이면 만들 수 있어요(지금 ${ids.length}개)',
          'Write $minTurns sentences of your own (3+ words each) to get a report. You have ${ids.length} so far.',
          ja: '自分で書いた文（3語以上）が$minTurns個たまると作れます（今${ids.length}個）',
          zh: '自己写的句子（3个词以上）攒够 $minTurns 句就能生成（目前 ${ids.length} 句）',
          tw: '自己寫的句子（3個字詞以上）累積 $minTurns 句就能產生（目前 ${ids.length} 句）', /*L10N*/ x: {'ar': 'اكتب $minTurns جمل بنفسك (3 كلمات أو أكثر لكل جملة) لتحصل على تقرير. لديك ${ids.length} حتى الآن.', 'de': 'Schreib $minTurns eigene Sätze (je mindestens 3 Wörter), um einen Bericht zu bekommen. Bisher hast du ${ids.length}.', 'el': 'Γράψε $minTurns δικές σου προτάσεις (3+ λέξεις η καθεμία) για να πάρεις αναφορά. Έχεις ${ids.length} μέχρι τώρα.', 'es': 'Escribe $minTurns oraciones tuyas (de 3 palabras o más) para obtener un informe. Llevas ${ids.length}.', 'fa': 'برای گرفتن گزارش، $minTurns جمله از خودتان بنویسید (هر کدام دست‌کم ۳ واژه). تا الان ${ids.length} جمله دارید.', 'fil': 'Sumulat ng $minTurns sarili mong pangungusap (3+ salita bawat isa) para makakuha ng report. May ${ids.length} ka na sa ngayon.', 'fr': 'Écris $minTurns phrases toi-même (3 mots ou plus chacune) pour obtenir un rapport. Tu en as ${ids.length} pour l’instant.', 'hi': 'रिपोर्ट पाने के लिए अपने $minTurns वाक्य लिखें (हर एक में 3+ शब्द)। अब तक ${ids.length} हुए हैं।', 'hu': 'Írj $minTurns saját mondatot (egyenként legalább 3 szó), hogy jelentést kapj. Eddig ${ids.length} van.', 'id': 'Tulis $minTurns kalimatmu sendiri (masing-masing 3+ kata) untuk mendapat laporan. Sejauh ini ada ${ids.length}.', 'it': 'Scrivi $minTurns frasi tue (almeno 3 parole ciascuna) per avere un report. Per ora ne hai ${ids.length}.', 'kk': 'Есеп алу үшін өзіңіз $minTurns сөйлем жазыңыз (әрқайсысы 3+ сөз). Әзірге ${ids.length} сөйлем бар.', 'km': 'សរសេរប្រយោគផ្ទាល់ខ្លួនចំនួន $minTurns (មួយៗ 3 ពាក្យឡើងទៅ) ដើម្បីទទួលរបាយការណ៍។ ឥឡូវអ្នកមាន ${ids.length} ហើយ។', 'lo': 'ຂຽນປະໂຫຍກຂອງທ່ານເອງ $minTurns ປະໂຫຍກ (ປະໂຫຍກລະ 3 ຄຳຂຶ້ນໄປ) ເພື່ອຮັບລາຍງານ ຕອນນີ້ມີ ${ids.length} ປະໂຫຍກແລ້ວ', 'mn': 'Тайлан авахын тулд өөрөө $minTurns өгүүлбэр (тус бүр 3+ үгтэй) бичээрэй. Одоогоор ${ids.length} байна.', 'ms': 'Tulis $minTurns ayat anda sendiri (3+ perkataan setiap satu) untuk mendapat laporan. Setakat ini anda ada ${ids.length}.', 'my': 'အစီရင်ခံစာရဖို့ ကိုယ်တိုင်ရေးတဲ့ ဝါကျ $minTurns ခု (တစ်ခုလျှင် စကားလုံး 3 လုံးနဲ့အထက်) ရေးပါ။ အခု ${ids.length} ခု ရှိပါပြီ။', 'nl': 'Schrijf $minTurns eigen zinnen (elk minstens 3 woorden) voor een rapport. Je hebt er nu ${ids.length}.', 'pl': 'Napisz własne zdania ($minTurns, każde min. 3 słowa), aby dostać raport. Na razie masz ${ids.length}.', 'pt': 'Escreva $minTurns frases suas (com 3 ou mais palavras cada) para receber um relatório. Você tem ${ids.length} até agora.', 'ru': 'Чтобы получить отчёт, напиши своих предложений: $minTurns (от 3 слов в каждом). Пока есть: ${ids.length}.', 'th': 'เขียนประโยคของคุณเอง $minTurns ประโยค (ประโยคละ 3 คำขึ้นไป) เพื่อรับรายงาน ตอนนี้มี ${ids.length} ประโยคแล้ว', 'tr': 'Rapor almak için kendi yazdığın $minTurns cümle gerekir (her biri en az 3 kelime). Şimdiye kadar ${ids.length} cümlen var.', 'uz': 'Hisobot olish uchun oʻzingiz $minTurns ta gap yozing (har biri kamida 3 soʻz). Hozircha ${ids.length} ta bor.', 'vi': 'Hãy tự viết $minTurns câu (mỗi câu từ 3 từ trở lên) để nhận báo cáo. Hiện bạn có ${ids.length} câu.'} /*END*/);
      notifyListeners();
      return;
    }
    running = true;
    elapsed = pend == null ? 0 : DateTime.now().difference(pend.$2).inSeconds;
    error = null;
    notifyListeners();
    try {
      if (pend == null) {
        final start = await ChatlishApi.post('/report', {
          'targetLang': lang,
          'nativeLang': appState.nativeLang,
          'level': appState.level,
          'pro': progress.tier.atLeast(Tier.pro),
          'turns': turns,
          if (shots != null) 'shots': shots,
          if (shots == null && saved(lang) != null && saved(lang)!.weaknesses.isNotEmpty)
            'prev': [for (final w in saved(lang)!.weaknesses.take(4)) '${w['title'] ?? ''}'],
          'tz': DateTime.now().timeZoneOffset.inMinutes, // 서버가 '오늘'을 내 날짜로 센다
        }, timeout: Duration(seconds: shots == null ? 20 : 60));
        final id = '${start['id'] ?? ''}';
        if (id.isEmpty) throw StateError('no id');
        pend = (id, DateTime.now());
        await _prefs?.setString(_pendingKey(lang), jsonEncode({'id': id, 't0': pend.$2.toIso8601String(), 'ids': [...ids, ..._skipped]}));
        await _prefs?.setString(_dayKey, _today); // 오늘 무료분 사용
      }
      final (id, t0) = pend;
      var first = true;
      while (true) {
        // 먼저 묻고, 그다음에 기다린다 — 앱이 한참 멈췄다 돌아와도 이미 끝난 결과를 바로 받는다.
        if (!first) await Future<void>.delayed(Duration(seconds: queued ? 12 : 4));
        first = false;
        elapsed = DateTime.now().difference(t0).inSeconds;
        notifyListeners();
        Map<String, dynamic>? g;
        try {
          g = await ChatlishApi.post('/report/get', {'id': id, 'tz': DateTime.now().timeZoneOffset.inMinutes}, timeout: const Duration(seconds: 15));
        } catch (_) {
          g = null; // 잠깐 끊긴 것 — 다음에 다시 묻는다
        }
        final st = g?['status'];
        final wasQueued = queued;
        queued = st == 'queued';
        if (queued) {
          ahead = (g?['ahead'] as num?)?.toInt() ?? 0;
          eta = (g?['eta'] as num?)?.toInt() ?? 0;
        }
        if (st == 'done' && g!['result'] is Map) {
          if (wasQueued || elapsed > 45) arrived = true; // 기다리게 한 리포트만 도착을 알린다
          await _addHistory(lang, jsonEncode({'at': DateTime.now().toIso8601String(), 'r': g['result']}));
          await _markSeen(_pendingIds(lang)); // 이번에 분석한 문장은 다음 리포트에 다시 쓰지 않는다
          await _prefs?.remove(_pendingKey(lang));
          onDone?.call(saved(lang)!);
          break;
        }
        if (st == 'error' || st == 'gone') {
          await _prefs?.remove(_pendingKey(lang));
          throw StateError('${g?['error'] ?? st}');
        }
        if (elapsed > (queued ? 86000 : 3300)) {
          await _prefs?.remove(_pendingKey(lang));
          throw TimeoutException('report');
        }
      }
    } on TimeoutException {
      error = tr('서버에서 끝나지 않았어요 — 다시 만들어 주세요', 'The report didn’t finish. Please try again.',
          ja: 'サーバーで完了しませんでした。もう一度作成してください', zh: '服务器没有完成，请重新生成', tw: '伺服器沒有完成，請重新產生');
    } catch (e) {
      if ('$e'.contains('too_few')) {
        error = tr('캡처에서 내가 쓴 문장을 3개 이상 찾지 못했어요', 'Couldn’t find 3 of your own sentences in the screenshot', ja: 'スクリーンショットから自分の文を3つ見つけられませんでした', zh: '在截图中没有找到 3 句你自己写的话', tw: '在截圖中沒有找到 3 句你自己寫的話', x: {'ar': 'لم نجد 3 جمل كتبتها أنت في لقطة الشاشة', 'de': 'Im Screenshot wurden keine 3 eigenen Sätze gefunden', 'el': 'Δεν βρέθηκαν 3 δικές σου προτάσεις στο στιγμιότυπο', 'es': 'No encontramos 3 frases tuyas en la captura', 'fa': '۳ جملهٔ نوشتهٔ خودتان در اسکرین‌شات پیدا نشد', 'fil': 'Walang nakitang 3 sarili mong pangungusap sa screenshot', 'fr': 'Nous n’avons pas trouvé 3 de vos phrases dans la capture', 'hi': 'स्क्रीनशॉट में आपके लिखे 3 वाक्य नहीं मिले', 'hu': 'A képernyőképen nem találtunk 3 saját mondatot', 'id': 'Tidak ditemukan 3 kalimat Anda sendiri di tangkapan layar', 'it': 'Non abbiamo trovato 3 tue frasi nello screenshot', 'pl': 'Nie znaleziono 3 Twoich zdań na zrzucie ekranu', 'pt': 'Não encontramos 3 frases suas na captura', 'ru': 'На скриншоте не нашлось 3 ваших фраз', 'th': 'ไม่พบประโยคของคุณ 3 ประโยคในภาพหน้าจอ', 'tr': 'Ekran görüntüsünde size ait 3 cümle bulunamadı', 'vi': 'Không tìm thấy 3 câu của bạn trong ảnh chụp màn hình', 'kk': 'Скриншоттан өзіңіз жазған 3 сөйлем табылмады', 'km': 'រកមិនឃើញប្រយោគផ្ទាល់ខ្លួនរបស់អ្នកចំនួន 3 ក្នុងរូបថតអេក្រង់ទេ', 'lo': 'ບໍ່ພົບປະໂຫຍກຂອງທ່ານເອງ 3 ປະໂຫຍກໃນພາບໜ້າຈໍ', 'mn': 'Скриншотоос таны өөрийн 3 өгүүлбэрийг олж чадсангүй', 'ms': 'Tidak menemui 3 ayat anda sendiri dalam tangkapan skrin', 'my': 'စခရင်ရှော့ထဲမှာ သင်ကိုယ်တိုင်ရေးတဲ့ ဝါကျ 3 ခု ရှာမတွေ့ပါ', 'nl': 'Geen 3 eigen zinnen gevonden in de screenshot', 'uz': 'Skrinshotda oʻzingiz yozgan 3 ta gap topilmadi'});
        running = false;
        queued = false;
        notifyListeners();
        return;
      }
      final m = RegExp(r'chatlish \S+ (\d{3})').firstMatch('$e');
      if (m?.group(1) == '402') {
        // 서버가 센 오늘 무료분을 이미 썼다(다른 폰·재설치 포함) — 화면이 chatlish+ 안내를 띄운다.
        await _prefs?.setString(_dayKey, _today);
        error = tr('오늘 무료 리포트는 이미 만들었어요 — chatlish+ 는 더 만들 수 있어요', 'You’ve used today’s free report. Get more with chatlish+.',
            ja: '今日の無料レポートはもう作成済みです。chatlish+ ならもっと作れます',
            zh: '今天的免费报告已经生成过了，chatlish+ 可以生成更多',
            tw: '今天的免費報告已經產生過了，chatlish+ 可以產生更多');
        running = false;
        queued = false;
        notifyListeners();
        return;
      }
      error = tr('리포트를 만들지 못했어요(${m != null ? '서버 ${m.group(1)}' : '연결 또는 분석 오류'}) — 다시 만들어 주세요',
          'Couldn’t make the report (${m != null ? 'server ${m.group(1)}' : 'connection or analysis error'}). Please try again.',
          ja: 'レポートを作成できませんでした（${m != null ? 'サーバー ${m.group(1)}' : '接続または分析エラー'}）。もう一度作成してください',
          zh: '无法生成报告（${m != null ? '服务器 ${m.group(1)}' : '连接或分析出错'}），请重新生成',
          tw: '無法產生報告（${m != null ? '伺服器 ${m.group(1)}' : '連線或分析錯誤'}），請重新產生');
    } finally {
      running = false;
      queued = false;
      notifyListeners();
    }
  }
}

final reportService = ReportService();
