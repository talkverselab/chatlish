import '../../widgets/two_pane.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../data/bot_repository.dart';
import '../../data/ladder_repository.dart';
import '../../data/nuance_data.dart';
import '../../data/testprep_repository.dart';
import '../../l10n/tr.dart';
import '../../models/models.dart';
import '../../services/ladder_service.dart';
import '../../services/translation_service.dart';
import '../../services/chat_service.dart';
import '../../services/chatlish_api.dart';
import '../../services/flashcard_service.dart';
import '../../services/memory_service.dart';
import '../../services/pron_service.dart';
import '../../state/app_state.dart';
import '../../state/progress_state.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';
import '../../widgets/lang_flag.dart';
import '../../widgets/pron_thumbs.dart';
import '../../widgets/bot_avatar.dart';
import '../../widgets/smart_image.dart';
import '../../widgets/ui_kit.dart';
import '../paywall/upgrade_sheet.dart';
import 'exam_sheet.dart';
import 'mbti_sheet.dart';
import 'suggestion_panel.dart';
import 'translate_sheet.dart';

class ChatRoom extends StatefulWidget {
  const ChatRoom({
    super.key,
    required this.title,
    required this.photoSeed,
    required this.isPersona,
    required this.partnerNative,
    required this.myTarget,
    this.online = false,
    this.bot,
  });

  /// 매칭된 AI 봇의 방이면 그 봇 — 첫 인사·성격·언어가 봇을 따른다.
  final Bot? bot;
  final String title;
  final String photoSeed;
  final bool isPersona;
  final String partnerNative;
  final String myTarget;
  final bool online;

  @override
  State<ChatRoom> createState() => _ChatRoomState();
}

/// 기본 AI 친구의 첫 인사(대화 목록 미리 보기용).
String personaOpener(String id) => _ChatRoomState.personaOpener(id);

class _ChatRoomState extends State<ChatRoom> {
  final _scroll = ScrollController();
  final _input = TextEditingController();
  final _focus = FocusNode();
  final List<ChatMessage> _messages = [];

  bool _learningMode = true;
  bool _suggestionOpen = true; // subtly present by default, just above composer
  bool _typing = false; // partner/AI is composing a reply
  LadderMeaning? _meaning; // the meaning the retrieval service mapped the draft to
  // AI 문장 추천(2026-11-26): AI 친구 방에서는 미리 만든 사다리 대신 서버(Gemma 4)가 대화 흐름에 맞춰 만든다.
  LadderSuggestion? _aiSuggestion;
  bool _aiLoading = false;
  int _aiSeq = 0; // 늦게 도착한 옛 응답을 버리기 위한 번호
  bool get _aiLadder =>
      (widget.bot != null || widget.isPersona) && Chat.active.engineLabel == 'Claude' && _examMode == null;
  String _register = 'casual'; // 반말/casual ↔ 존댓말/polite (ko·ja targets)
  String? _pendingLevel;
  List<String> _pendingDeltas = const [];
  NuanceEntry? _nuance; // 채택한 표현의 위험도/문화 함의 (메모 10-G·J)

  // 시험모드 (TOEIC S Q11 / OPIc vertical) — 페르소나 챗방에서만.
  String? _examMode; // 'TOEIC_S' | 'OPIc' | null
  ExamItem? _examItem;
  bool _examAnswered = false;

  // 온디바이스 음성 입력(speech_to_text) — 마이크 버튼. 발음 채점은 별도(Azure, 미연결).
  final _stt = stt.SpeechToText();
  bool _sttReady = false;
  bool _listening = false;

  // 음성 메시지(2026-11-26) — 마이크를 누르면 녹음(최대 30초) → 보내면 서버(GB10 Whisper)가 받아쓴다.
  // 받아쓰기만 하려면 마이크를 길게 누른다(온디바이스, 글이 입력창에 들어감). 시험 모드는 누르면 받아쓰기.
  final _rec = AudioRecorder();
  bool _recording = false;
  int _recSec = 0;
  String? _recPath;
  Timer? _recTimer;

  // 10초 동안 입력이 없으면 ✦ 단추를 가리키는 작은 안내를 띄운다(방에 들어와 3번까지).
  final _sparkLink = LayerLink();
  final _hintCtl = OverlayPortalController();
  final _hintKey = GlobalKey(); // 입력줄이 다시 짜일 때 안내가 새로 만들어지지 않고 옮겨지게(컨트롤러가 두 번 붙는 오류 방지)
  Timer? _idleTimer;
  Timer? _hintHide;
  int _hintCount = 0;

  void _onRootPush() {
    _idleTimer?.cancel();
    _hideHint();
  }

  void _hideHint() {
    _hintHide?.cancel();
    if (_hintCtl.isShowing) _hintCtl.hide();
  }

  void _armIdleHint() {
    _idleTimer?.cancel();
    _hideHint();
    if (_hintCount >= 3) return;
    _idleTimer = Timer(const Duration(seconds: 10), () {
      if (!mounted || _suggestionOpen || _recording) return;
      _hintCount++;
      _hintCtl.show();
      _hintHide = Timer(const Duration(seconds: 8), () {
        if (mounted) _hideHint();
      });
    });
  }

  Widget _sparkHint() {
    final rtl = uiRtl;
    final arrow = Padding(
      padding: EdgeInsets.only(left: rtl ? 16 : 0, right: rtl ? 0 : 16),
      child: Transform.translate(
        offset: const Offset(0, -6),
        child: Transform.rotate(
          angle: 0.785398,
          child: Container(width: 11, height: 11, color: AppColors.ink),
        ),
      ),
    );
    return Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _sparkLink,
        showWhenUnlinked: false,
        targetAnchor: Alignment.topCenter,
        followerAnchor: rtl ? Alignment.bottomLeft : Alignment.bottomRight,
        offset: Offset(rtl ? -18 : 24, 2),
        child: GestureDetector(
          key: const ValueKey('spark_hint'),
          onTap: () {
            _hideHint();
            _openSuggestion();
          },
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: rtl ? CrossAxisAlignment.start : CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 10, offset: const Offset(0, 3))],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.auto_awesome_rounded, size: 14, color: Colors.amber),
                      const SizedBox(width: 6),
                      Text(
                        tr('추천 문장', 'Suggested replies', ja: 'おすすめの文', zh: '推荐句子', tw: '推薦句子',
                      /*L10N*/ x: {'ar': 'جمل مقترحة', 'de': 'Satzvorschläge', 'el': 'Προτεινόμενες προτάσεις', 'es': 'Frases sugeridas', 'fa': 'جمله‌های پیشنهادی', 'fil': 'Mga mungkahing pangungusap', 'fr': 'Phrases suggérées', 'hi': 'सुझाए गए वाक्य', 'hu': 'Javasolt mondatok', 'id': 'Kalimat saran', 'it': 'Frasi suggerite', 'pl': 'Proponowane zdania', 'pt': 'Frases sugeridas', 'ru': 'Предлагаемые фразы', 'th': 'ประโยคแนะนำ', 'tr': 'Önerilen cümleler', 'vi': 'Câu gợi ý', 'kk': 'Ұсынылған сөйлемдер', 'km': 'ប្រយោគណែនាំ', 'lo': 'ປະໂຫຍກແນະນຳ', 'mn': 'Санал болгосон хариулт', 'ms': 'Ayat cadangan', 'my': 'အကြံပြု အဖြေများ', 'nl': 'Zinsuggesties', 'uz': 'Tavsiya etilgan javoblar'} /*END*/),
                        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                arrow,
              ],
            ),
          ),
        ),
      ),
    );
  }
  static const _maxVoiceSec = 30;

  // 플래시카드 자동 추출 — 방을 나갈 때 이 인덱스 이후 턴만 보낸다(중복 추출 방지).
  int _extractedUpTo = 0;
  bool _extracting = false;

  // 기억(2026-11-22) — 방별 이력을 폰에 저장하고, 이 인덱스 이후 턴으로 기억 메모를 갱신한다.
  int _memorizedUpTo = 0;
  bool _finishing = false;
  bool _memorizing = false;

  /// 저장 키 — AI 봇 방·기본 페르소나 방만 저장한다('' = 저장 안 함).
  String get _roomKey => widget.bot != null
      ? 'bot:${widget.bot!.id}'
      : widget.isPersona
          ? 'persona:${appState.persona.id}'
          : '';

  void _persist() => chatMemory.saveRoom(_roomKey, _messages, cardUpTo: _extractedUpTo, memUpTo: _memorizedUpTo);

  @override
  void initState() {
    super.initState();
    rootPushed.addListener(_onRootPush);
    _seed();
    _extractedUpTo = _messages.length;
    // 지난 대화가 저장돼 있으면 첫 인사 대신 그 이력으로 이어 간다.
    final saved = _roomKey.isEmpty ? null : chatMemory.loadRoom(_roomKey);
    if (saved != null && saved.messages.isNotEmpty) {
      _messages
        ..clear()
        ..addAll(saved.messages);
      _extractedUpTo = saved.cardUpTo;
      _memorizedUpTo = saved.memUpTo;
      _scrollToBottom();
    }
    if (_aiLadder) {
      _suggestionOpen = false; // AI 친구 방: ✦ 를 누를 때 만든다
    } else {
      _refreshLadder();
    }
    // Only update the send/mic button as the user types — the ladder stays put
    // while composing (it refreshes on a new turn or manual ↻, not per keystroke).
    _input.addListener(() {
      _armIdleHint();
      setState(() {});
    });
    _armIdleHint();
  }

  /// First message per persona — each friend opens in their own language so
  /// the room immediately demonstrates that language's register/ladder.
  /// 기본 AI 친구의 첫 인사 — 대화 목록의 미리 보기도 이 글을 쓴다(지어낸 '안 읽은 메시지' 대신).
  static String personaOpener(String id) => (_personaSeeds[id] ?? _personaSeeds['coach']!).$1;

  static const _personaSeeds = <String, (String, String)>{
    'coach': (
      '안녕! 난 시험 코치 Kai야. 목표 시험에 맞춰서 질문할게 — 상단 🎯시험모드를 켜면 실전 문제도 풀 수 있어.',
      "Hi! I'm Kai, your exam coach. I'll ask questions tuned to your target test.",
    ),
    'yuna': (
      '안녕! 나 유나야 ㅎㅎ 오늘 연남동에서 진짜 맛있는 커피 마셨는데, 너는 오늘 뭐 했어?',
      'Hi! I\'m Yuna ㅎㅎ I had a really good coffee in Yeonnam-dong today — what did you do?',
    ),
    'sophie': (
      "Hey! I'm Sophie. Just back from the best brunch ever — so, what's a typical weekend like for you?",
      '안녕! 나 소피야. 방금 인생 브런치 먹고 왔어 — 너는 주말을 보통 어떻게 보내?',
    ),
    'ren': (
      'はじめまして、レンです。昨日すごくいい映画を見たんですが、最近何か見ましたか？',
      '처음 뵙겠습니다, 렌이에요. 어제 정말 좋은 영화를 봤는데, 최근에 뭐 본 거 있어요?',
    ),
    'wei': (
      '你好！我是小薇。今天我发现了一家超好吃的面馆，你吃饭了吗？',
      '안녕! 나 샤오웨이야. 오늘 진짜 맛있는 국수집을 발견했어. 너 밥 먹었어?',
    ),
  };

  void _seed() {
    final name = widget.title.split(' · ').first;
    if (widget.bot != null) {
      _messages.add(ChatMessage(text: widget.bot!.opener, mine: false, time: _now(), fromPersona: true));
    } else if (widget.isPersona) {
      final seed = _personaSeeds[appState.persona.id] ?? _personaSeeds['coach']!;
      _messages.addAll([
        ChatMessage(
            text: seed.$1,
            mine: false,
            time: _now(),
            fromPersona: true,
            translation: seed.$2),
      ]);
    } else {
      _messages.addAll([
        ChatMessage(
            text: 'Hi! 반가워요 😊 한국어 연습 같이 해요',
            mine: false,
            time: '13:58',
            translation: 'Hi! Nice to meet you, let’s practice Korean together.'),
        ChatMessage(text: 'Sure! Where are you from, $name?', mine: true, time: '13:59'),
      ]);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 240,
            duration: const Duration(milliseconds: 320), curve: Curves.easeOut);
      }
    });
  }

  void _openSuggestion() {
    _idleTimer?.cancel();
    _hideHint();
    setState(() => _suggestionOpen = true);
    if (_aiLadder && _aiSuggestion == null && !_aiLoading) _fetchAiSuggestion();
  }

  /// 서버에 문장 추천을 요청한다. 입력창에 쓰다 만 글이 있으면(모국어여도) 그 뜻으로 만든다.
  Future<void> _fetchAiSuggestion({bool fresh = false}) async {
    if (_aiLoading) return; // 만드는 중에 ↻ 를 또 누르면 두 건이 겹쳐 더 느려진다
    final seq = ++_aiSeq;
    setState(() {
      _aiLoading = true;
      _aiSuggestion = null;
      _suggestionOpen = true;
    });
    LadderSuggestion? out;
    var why = tr('답이 비어 있음', 'empty reply', ja: '返答が空です', zh: '回复为空', tw: '回覆為空');
    try {
      final recent = _messages.length > 8 ? _messages.sublist(_messages.length - 8) : _messages;
      final d = await ChatlishApi.post('/suggest', {
        'targetLang': widget.myTarget,
        'nativeLang': appState.nativeLang,
        'level': appState.level,
        'draft': _input.text.trim(),
        'history': [for (final m in recent) {'mine': m.mine, 'text': m.text}],
        if (fresh) 'fresh': true,
      }, timeout: const Duration(seconds: 60));
      const order = ['A2', 'B1', 'B2'];
      final lv = appState.level.length >= 2 ? appState.level.substring(0, 2) : 'A2';
      var next = order[(order.indexOf(lv) + 1).clamp(0, 2)]; // A1→A2, A2→B1, B1 이상→B2
      // 무료는 B2 가 잠겨 있다 — 잠긴 줄을 강조하면 첫 경험이 구독 안내로 끝나므로 열린 줄 중 가장 높은 B1 을 강조한다.
      if (progress.rungLocked(next)) next = 'B1';
      final rungs = <LadderRung>[
        for (final r in (d['rungs'] as List? ?? const []))
          if (r is Map && '${r['text'] ?? ''}'.trim().isNotEmpty)
            LadderRung('${r['band'] ?? 'B1'}', '${r['text']}'.trim(), '', isNext: r['band'] == next),
      ];
      if (rungs.isNotEmpty) {
        final label = tr('AI 추천', 'AI suggestion', ja: 'AIのおすすめ', zh: 'AI推荐', tw: 'AI推薦');
        out = LadderSuggestion('$label · ${d['intent'] ?? ''}', rungs);
      }
    } on TimeoutException {
      why = tr('60초 안에 답이 없음', 'no reply within 60 seconds',
          ja: '60秒以内に返答がありません',
          zh: '60秒内没有回复',
          tw: '60秒內沒有回覆');
    } catch (e) {
      // 원인을 화면에서 알 수 있게 짧게 남긴다(서버 코드·연결 오류)
      final m = RegExp(r'chatlish \S+ (\d{3})').firstMatch('$e');
      why = m != null
          ? tr('서버 ${m.group(1)}', 'server ${m.group(1)}',
              ja: 'サーバー ${m.group(1)}', zh: '服务器 ${m.group(1)}', tw: '伺服器 ${m.group(1)}', /*L10N*/ x: {'ar': 'الخادم ${m.group(1)}', 'de': 'Server ${m.group(1)}', 'el': 'διακομιστής ${m.group(1)}', 'es': 'servidor ${m.group(1)}', 'fa': 'سرور ${m.group(1)}', 'fil': 'server ${m.group(1)}', 'fr': 'serveur ${m.group(1)}', 'hi': 'सर्वर ${m.group(1)}', 'hu': 'szerver: ${m.group(1)}', 'id': 'server ${m.group(1)}', 'it': 'server ${m.group(1)}', 'pl': 'serwer ${m.group(1)}', 'pt': 'servidor ${m.group(1)}', 'ru': 'сервер ${m.group(1)}', 'th': 'เซิร์ฟเวอร์ ${m.group(1)}', 'tr': 'sunucu ${m.group(1)}', 'vi': 'máy chủ ${m.group(1)}', 'kk': 'сервер ${m.group(1)}', 'km': 'ម៉ាស៊ីនមេ ${m.group(1)}', 'lo': 'ເຊີບເວີ ${m.group(1)}', 'mn': 'сервер ${m.group(1)}', 'ms': 'pelayan ${m.group(1)}', 'my': 'ဆာဗာ ${m.group(1)}', 'nl': 'server ${m.group(1)}', 'uz': 'server ${m.group(1)}'} /*END*/)
          : tr('연결 오류', 'connection error', ja: '接続エラー', zh: '连接错误', tw: '連線錯誤');
      out = null;
    }
    if (!mounted || seq != _aiSeq) return;
    setState(() {
      _aiLoading = false;
      _aiSuggestion = out ?? LadderSuggestion(tr('추천을 만들지 못했어요($why) — ↻ 로 다시 시도', "Couldn't make a suggestion ($why) — tap ↻ to try again",
          ja: 'おすすめを作れませんでした($why) — ↻ で再試行',
          zh: '无法生成推荐($why) — 点 ↻ 重试',
          tw: '無法產生推薦($why) — 點 ↻ 重試', /*L10N*/ x: {'ar': 'تعذّر إنشاء اقتراح ($why) — اضغط ↻ للمحاولة مجددًا', 'de': 'Vorschlag fehlgeschlagen ($why) — tippe auf ↻ für einen neuen Versuch', 'el': 'Δεν βγήκε υπόδειξη ($why) — πάτα ↻ για νέα προσπάθεια', 'es': 'No se pudo crear una sugerencia ($why) — toca ↻ para reintentar', 'fa': 'پیشنهادی ساخته نشد ($why) — برای تلاش دوباره روی ↻ بزنید', 'fil': 'Hindi nakagawa ng suggestion ($why) — i-tap ang ↻ para subukan ulit', 'fr': 'Impossible de créer une suggestion ($why) — touche ↻ pour réessayer', 'hi': 'सुझाव नहीं बन पाया ($why) — दोबारा कोशिश के लिए ↻ टैप करें', 'hu': 'Nem sikerült javaslatot készíteni ($why) — koppints a ↻ gombra az újrapróbáláshoz', 'id': 'Saran gagal dibuat ($why) — ketuk ↻ untuk coba lagi', 'it': 'Suggerimento non riuscito ($why) — tocca ↻ per riprovare', 'pl': 'Nie udało się przygotować podpowiedzi ($why) — stuknij ↻, aby spróbować ponownie', 'pt': 'Não deu para criar uma sugestão ($why) — toque em ↻ para tentar de novo', 'ru': 'Не удалось составить подсказку ($why) — нажми ↻, чтобы повторить', 'th': 'สร้างประโยคแนะนำไม่ได้ ($why) — แตะ ↻ เพื่อลองอีกครั้ง', 'tr': 'Öneri oluşturulamadı ($why) — tekrar denemek için ↻ simgesine dokun', 'vi': 'Chưa tạo được gợi ý ($why) — nhấn ↻ để thử lại', 'kk': 'Ұсыныс жасалмады ($why) — қайталау үшін ↻ басыңыз', 'km': 'មិនអាចបង្កើតការណែនាំបានទេ ($why) — ចុច ↻ ដើម្បីសាកម្ដងទៀត', 'lo': 'ສ້າງປະໂຫຍກແນະນຳບໍ່ໄດ້ ($why) — ແຕະ ↻ ເພື່ອລອງໃໝ່', 'mn': 'Санал гаргаж чадсангүй ($why) — ↻ дарж дахин оролдоно уу', 'ms': 'Tidak dapat membuat cadangan ($why) — ketik ↻ untuk cuba lagi', 'my': 'အကြံပြုချက် မထုတ်နိုင်ပါ ($why) — ထပ်စမ်းရန် ↻ ကို နှိပ်ပါ', 'nl': 'Suggestie maken mislukt ($why) — tik op ↻ om het opnieuw te proberen', 'uz': 'Tavsiya tayyorlab boʻlmadi ($why) — qayta urinish uchun ↻ ni bosing'} /*END*/), const []);
    });
  }

  void _closeSuggestion() => setState(() => _suggestionOpen = false);

  /// Resolve the current draft → a meaning via the (swappable) retrieval
  /// service, then surface that meaning's ladder. Mock rotates; Http calls
  /// /ladder/match. A miss (out-of-cluster) hides the ladder for this turn.
  Future<void> _refreshLadder() async {
    if (_aiLadder) return _fetchAiSuggestion(fresh: true);
    final repo = LadderRepository.instance;
    if (repo.length == 0) return;
    try {
      final m = await Ladder.active.match(_input.text.trim(), targetLang: widget.myTarget);
      if (!mounted) return;
      if (!m.hit) {
        setState(() => _suggestionOpen = false);
        return;
      }
      final meaning = repo.meanings.firstWhere(
        (x) => x.meaningId == m.meaningId,
        orElse: () => repo.meaningAt(0),
      );
      setState(() {
        _meaning = meaning;
        _suggestionOpen = true;
      });
    } catch (_) {
      // backend unreachable → keep the last meaning visible.
    }
  }

  void _toggleRegister() {
    setState(() => _register = _register == 'casual' ? 'polite' : 'casual');
  }

  // ---- 시험모드 ----------------------------------------------------------

  /// Exams the user can run here (persona rooms only, gated by onboarding goals).
  List<String> get _availableExams => widget.isPersona
      ? TestPrepRepository.instance.examsForGoals(appState.goals, widget.myTarget)
      : const [];

  String _examLabel(String exam) => exam == 'TOEIC_S' ? 'TOEIC S' : 'OPIc';

  void _startExam(String exam) {
    HapticFeedback.selectionClick();
    setState(() {
      _examMode = exam;
      _suggestionOpen = false;
    });
    _askExamItem();
  }

  void _exitExam() {
    setState(() {
      _examMode = null;
      _examItem = null;
      _examAnswered = false;
    });
  }

  /// Persona asks the next item: short framing line + the prompt itself
  /// (prompt ships in 4 languages — native rides along as the translation).
  Future<void> _askExamItem() async {
    final exam = _examMode;
    if (exam == null) return;
    final item = TestPrepRepository.instance.nextItem(exam);
    if (item == null) return;
    setState(() {
      _examItem = item;
      _examAnswered = false;
      _typing = true;
    });
    _scrollToBottom();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted || _examMode != exam) return;
    setState(() {
      _typing = false;
      _messages.add(ChatMessage(
        text: item.promptIn(widget.myTarget),
        mine: false,
        time: _now(),
        fromPersona: true,
        translation: item.promptIn(appState.nativeLang),
      ));
    });
    _scrollToBottom();
  }

  /// Exam turn: skip the chat backend, acknowledge deterministically and light
  /// up the 모범답안 button instead.
  Future<void> _examAcknowledge() async {
    setState(() => _typing = true);
    _scrollToBottom();
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() {
      _typing = false;
      _examAnswered = true;
      _messages.add(ChatMessage(
        text: tr('잘했어! 위의 모범답안 버튼으로 레벨별 답안과 비교해봐. 핵심 표현은 사다리로 이어져 🎯',
            'Nice work! Tap Model answers above to compare with answers at each level. Key expressions link to the ladder 🎯',
            ja: 'よくできました！上の「模範解答」でレベル別の解答と比べてみましょう。重要表現は表現ラダーにつながります 🎯',
            zh: '做得好！点上方的“范例答案”，和各级别的答案比一比。重点表达可以连到表达阶梯 🎯',
            tw: '做得好！點上方的「範例答案」，和各級別的答案比一比。重點表達可以連到表達階梯 🎯'),
        mine: false,
        time: _now(),
        fromPersona: true,
      ));
    });
    _scrollToBottom();
  }

  Future<void> _openExamSheet() async {
    final item = _examItem;
    final exam = _examMode;
    if (item == null || exam == null) return;
    final repo = TestPrepRepository.instance;
    final result = await showModalBottomSheet<ExamSheetResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ExamSheet(
        item: item,
        answers: repo.answersFor(item.itemId),
        templates: exam == 'TOEIC_S' ? repo.templatesFor(item.part) : const [],
        targetLang: widget.myTarget,
        nativeLang: appState.nativeLang,
        userLevel: appState.level,
      ),
    );
    if (!mounted || result == null) return;
    if (result.meaningId != null) {
      final m = LadderRepository.instance.meaningById(result.meaningId!);
      if (m != null) {
        setState(() {
          _meaning = m;
          _suggestionOpen = true;
        });
      }
    } else if (result.insertText != null) {
      _input.text = result.insertText!;
      _input.selection = TextSelection.collapsed(offset: _input.text.length);
      _focus.requestFocus();
    }
  }

  /// Build the live ladder for the current turn from the matched meaning.
  LadderSuggestion _currentSuggestion() {
    if (_aiLadder) {
      return _aiSuggestion ??
          LadderSuggestion(_aiLoading
                  ? tr('AI 추천 · 문장을 만드는 중…', 'AI suggestion · writing sentences…',
                      ja: 'AIのおすすめ · 文を作成中…',
                      zh: 'AI推荐 · 正在生成句子…',
                      tw: 'AI推薦 · 正在產生句子…')
                  : tr('AI 추천 · ↻ 를 누르면 만들어요', 'AI suggestion · tap ↻ to get one',
                      ja: 'AIのおすすめ · ↻ をタップすると作成します',
                      zh: 'AI推荐 · 点 ↻ 生成',
                      tw: 'AI推薦 · 點 ↻ 產生'), const []);
    }
    final repo = LadderRepository.instance;
    final meaning = _meaning ?? repo.meaningAt(0);
    return repo.suggestionFor(
      meaning,
      targetLang: widget.myTarget,
      nativeLang: appState.nativeLang,
      register: _register,
      userLevel: appState.level,
    );
  }

  /// Tapping a ladder rung fills the composer (user stays in control), tags the
  /// chosen register, and collapses the panel. Free 티어의 B2 이상 룽은
  /// 업그레이드 트리거로 연결 (메모 09 Trigger 4).
  void _useRung(LadderRung rung) {
    if (progress.rungLocked(rung.level)) {
      showUpgradeSheet(context,
          trigger: tr('${rung.level} 표현은 chatlish+부터 열려요 — 사다리 전 레벨 잠금 해제',
              '${rung.level} expressions open with chatlish+ — unlock every ladder level',
              ja: '${rung.level} の表現は chatlish+ で使えます — 表現ラダーの全レベルを解放',
              zh: '${rung.level} 表达需要 chatlish+ — 解锁表达阶梯全部级别',
              tw: '${rung.level} 表達需要 chatlish+ — 解鎖表達階梯全部級別', /*L10N*/ x: {'ar': 'تعابير ${rung.level} متاحة مع chatlish+ — افتح كل مستويات السلّم', 'de': '${rung.level}-Ausdrücke gibt es mit chatlish+ — schalte alle Stufen der Leiter frei', 'el': 'Οι εκφράσεις ${rung.level} ανοίγουν με το chatlish+ — ξεκλείδωσε όλα τα επίπεδα της σκάλας', 'es': 'Las expresiones ${rung.level} se abren con chatlish+ — desbloquea todos los niveles de la escalera', 'fa': 'عبارت‌های ${rung.level} با chatlish+ باز می‌شوند — همهٔ سطح‌های نردبان را باز کنید', 'fil': 'Bukas sa chatlish+ ang mga ${rung.level} expression — i-unlock ang lahat ng level ng ladder', 'fr': 'Les expressions ${rung.level} s’ouvrent avec chatlish+ — débloque tous les niveaux de l’échelle', 'hi': '${rung.level} एक्सप्रेशन chatlish+ से खुलते हैं — लैडर का हर लेवल अनलॉक करें', 'hu': '${rung.level} szintű kifejezések: chatlish+ előfizetéssel — nyisd meg a létra minden szintjét', 'id': 'Ekspresi ${rung.level} terbuka dengan chatlish+ — buka semua level tangga', 'it': 'Le espressioni ${rung.level} si aprono con chatlish+ — sblocca tutti i livelli della scala', 'pl': 'Wyrażenia ${rung.level} otwiera chatlish+ — odblokuj wszystkie poziomy drabinki', 'pt': 'As expressões ${rung.level} abrem com o chatlish+ — desbloqueie todos os níveis da escada', 'ru': 'Выражения уровня ${rung.level} доступны с chatlish+ — открой все уровни лестницы', 'th': 'สำนวนระดับ ${rung.level} ใช้ได้กับ chatlish+ — ปลดล็อกบันไดสำนวนทุกระดับ', 'tr': '${rung.level} ifadeleri chatlish+ ile açılır — merdivenin tüm seviyelerini aç', 'vi': 'Cách diễn đạt ${rung.level} mở với chatlish+ — mở khóa mọi cấp độ của thang', 'kk': '${rung.level} тіркестері chatlish+ арқылы ашылады — баспалдақтың барлық деңгейін ашыңыз', 'km': 'ឃ្លាកម្រិត ${rung.level} បើកជាមួយ chatlish+ — ដោះសោគ្រប់កម្រិតជណ្ដើរ', 'lo': 'ສຳນວນລະດັບ ${rung.level} ເປີດໃຊ້ດ້ວຍ chatlish+ — ປົດລັອກຂັ້ນໄດທຸກລະດັບ', 'mn': '${rung.level} түвшний хэллэг chatlish+ дээр нээгдэнэ — шатлалын бүх түвшнийг нээгээрэй', 'ms': 'Ungkapan ${rung.level} dibuka dengan chatlish+ — buka semua tahap tangga', 'my': '${rung.level} အသုံးအနှုန်းများကို chatlish+ နဲ့ ဖွင့်နိုင်ပါတယ် — လှေကားအဆင့်အားလုံး ဖွင့်ပါ', 'nl': '${rung.level}-uitdrukkingen krijg je met chatlish+ — ontgrendel elk ladderniveau', 'uz': '${rung.level} iboralari chatlish+ bilan ochiladi — narvonning barcha darajalarini oching'} /*END*/));
      return;
    }
    HapticFeedback.selectionClick();
    progress.awardLearn(); // 학습 행위 → 학습 점수 (닫힌 루프의 앞 절반)
    _input.text = rung.text;
    _input.selection = TextSelection.collapsed(offset: rung.text.length);
    _pendingLevel = rung.level;
    _pendingDeltas = rung.delta;
    setState(() => _nuance = NuanceData.match(rung.text, widget.myTarget));
    _closeSuggestion();
    _focus.requestFocus();
  }

  void _send() {
    _armIdleHint();
    final text = _input.text.trim();
    if (text.isEmpty) return;
    final level = _pendingLevel;
    final deltas = _pendingDeltas;
    setState(() {
      _messages.add(ChatMessage(text: text, mine: true, time: _now(), usedLevel: level));
      _input.clear();
      _pendingLevel = null;
      _pendingDeltas = const [];
      _nuance = null;
      _suggestionOpen = false;
      _aiSuggestion = null;
      _aiSeq++;
      _aiLoading = false;
    });
    // 사다리 표현으로 실제 발화 = 실전 점수 (닫힌 루프의 뒤 절반, 메모 01).
    if (level != null && _learningMode) {
      final pts = progress.awardUse(level, deltas: deltas);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        duration: const Duration(milliseconds: 1400),
        content: Row(
          children: [
            const Icon(Icons.auto_awesome_rounded, size: 15, color: Colors.amber),
            const SizedBox(width: 8),
            Text(tr('실전 점수 +$pts · 총 ${progress.usePoints}점', 'Practice points +$pts · ${progress.usePoints} total',
                ja: '実践ポイント +$pts · 合計 ${progress.usePoints}点',
                zh: '实战积分 +$pts · 共 ${progress.usePoints} 分',
                tw: '實戰積分 +$pts · 共 ${progress.usePoints} 分', /*L10N*/ x: {'ar': 'نقاط التدريب +$pts · المجموع ${progress.usePoints}', 'de': 'Übungspunkte +$pts · ${progress.usePoints} insgesamt', 'el': 'Πόντοι εξάσκησης +$pts · σύνολο ${progress.usePoints}', 'es': 'Puntos de práctica +$pts · ${progress.usePoints} en total', 'fa': 'امتیاز تمرین +$pts · مجموع ${progress.usePoints}', 'fil': 'Practice points +$pts · ${progress.usePoints} lahat', 'fr': 'Points de pratique +$pts · ${progress.usePoints} au total', 'hi': 'प्रैक्टिस पॉइंट +$pts · कुल ${progress.usePoints}', 'hu': 'Gyakorlópontok: +$pts · összesen ${progress.usePoints}', 'id': 'Poin latihan +$pts · total ${progress.usePoints}', 'it': 'Punti pratica +$pts · ${progress.usePoints} in totale', 'pl': 'Punkty za praktykę +$pts · razem ${progress.usePoints}', 'pt': 'Pontos de prática +$pts · ${progress.usePoints} no total', 'ru': 'Очки за практику +$pts · всего ${progress.usePoints}', 'th': 'คะแนนฝึกฝน +$pts · รวม ${progress.usePoints}', 'tr': 'Pratik puanı +$pts · toplam ${progress.usePoints}', 'vi': 'Điểm thực hành +$pts · tổng ${progress.usePoints}', 'kk': 'Тәжірибе ұпайы +$pts · барлығы ${progress.usePoints}', 'km': 'ពិន្ទុអនុវត្ត +$pts · សរុប ${progress.usePoints}', 'lo': 'ຄະແນນຝຶກໃຊ້ +$pts · ລວມ ${progress.usePoints}', 'mn': 'Дадлагын оноо +$pts · нийт ${progress.usePoints}', 'ms': 'Mata latihan +$pts · jumlah ${progress.usePoints}', 'my': 'လေ့ကျင့်မှုအမှတ် +$pts · စုစုပေါင်း ${progress.usePoints}', 'nl': 'Oefenpunten +$pts · ${progress.usePoints} totaal', 'uz': 'Amaliyot ballari +$pts · jami ${progress.usePoints}'} /*END*/),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          ],
        ),
      ));
    }
    _scrollToBottom();
    // 시험모드의 답변 턴은 결정론적으로 처리 (모범답안 비교가 다음 행동).
    if (_examMode != null && _examItem != null && !_examAnswered) {
      _examAcknowledge();
      return;
    }
    _simulateReply();
  }

  /// Ask the (swappable) chat backend for the next turn. Mock returns a canned
  /// coach line; Gemini stays in persona + coaches toward the next level.
  /// On any error we fall back to a canned line so the flow never breaks.
  Future<void> _simulateReply() async {
    setState(() => _typing = true);
    _scrollToBottom();
    String text;
    final ctx = ChatContext(
          botId: widget.bot?.id ?? '',
          personaId: widget.isPersona ? appState.persona.id : '',
          personaName: widget.title.split(' · ').first,
          personaTone:
              widget.isPersona ? appState.persona.tone : 'a friendly language exchange partner',
          isPersona: widget.isPersona,
          targetLang: widget.myTarget,
          nativeLang: appState.nativeLang,
          level: appState.level,
          goals: appState.goals.toList(),
          mbti: widget.bot?.mbti ?? appState.mbti,
          memory: _roomKey.isEmpty ? null : chatMemory.forRoom(_roomKey),
        );
    final turns = _messages.where((m) => m.text.isNotEmpty).map((m) => ChatTurn(m.mine, m.text)).toList();
    // 스트리밍(2026-11-28): 글자가 오는 대로 말풍선에 써 넣는다. 스트림이 안 되면 아래 일반 요청으로.
    final svc = Chat.active;
    if (svc is ProxyChatService) {
      ChatMessage? live;
      final at = _now();
      try {
        await for (final sofar in svc.replyStream(ctx, turns)) {
          if (!mounted) return;
          final next = ChatMessage(text: sofar, mine: false, time: at, fromPersona: widget.isPersona);
          setState(() {
            _typing = false;
            final i = live == null ? -1 : _messages.indexOf(live!);
            if (i >= 0) {
              _messages[i] = next;
            } else {
              _messages.add(next);
            }
            live = next;
          });
          _scrollToBottom();
        }
      } catch (_) {
        // 일부만 받고 끊겼으면 받은 데까지 둔다. 하나도 못 받았으면 일반 요청으로 다시.
      }
      if (!mounted) return;
      if (live != null) {
        _afterReply();
        return;
      }
    }
    try {
      text = await Chat.active.reply(ctx, turns);
    } catch (e) {
      // 실서버 백엔드면 실패를 숨기지 않는다(테스터가 알아야 함). mock 만 캔드 라인.
      text = Chat.active.engineLabel != 'mock'
          ? tr('(AI 친구 연결에 실패했어요 — 잠시 후 다시 보내 주세요. ${e.runtimeType})',
              "(Couldn't reach your AI friend — please send it again in a moment. ${e.runtimeType})",
              ja: '(AIフレンドに接続できませんでした — しばらくしてからもう一度送ってください。${e.runtimeType})',
              zh: '(无法连接AI朋友 — 请稍后再发送一次。${e.runtimeType})',
              tw: '(無法連線AI朋友 — 請稍後再傳送一次。${e.runtimeType})', /*L10N*/ x: {'ar': '(تعذّر الوصول إلى صديقك AI — أعد الإرسال بعد قليل. ${e.runtimeType})', 'de': '(Dein AI-Freund ist gerade nicht erreichbar — bitte sende es gleich noch einmal. ${e.runtimeType})', 'el': '(Δεν ήταν δυνατή η σύνδεση με τον AI φίλο σου — στείλ\' το ξανά σε λίγο. ${e.runtimeType})', 'es': '(No se pudo contactar a tu amigo AI — envíalo de nuevo en un momento. ${e.runtimeType})', 'fa': '(به دوست AI وصل نشدیم — لطفاً کمی بعد دوباره بفرستید. ${e.runtimeType})', 'fil': '(Hindi ma-reach ang AI friend mo — paki-send ulit maya-maya. ${e.runtimeType})', 'fr': '(Impossible de joindre ton ami IA — renvoie ton message dans un instant. ${e.runtimeType})', 'hi': '(आपके AI दोस्त से संपर्क नहीं हो पाया — थोड़ी देर में दोबारा भेजें। ${e.runtimeType})', 'hu': '(Nem sikerült elérni az AI-barátodat — küldd el újra egy pillanat múlva. ${e.runtimeType})', 'id': '(Teman AI-mu tidak bisa dihubungi — kirim lagi sebentar lagi, ya. ${e.runtimeType})', 'it': '(Impossibile raggiungere il tuo amico AI — riprova a inviare tra un attimo. ${e.runtimeType})', 'pl': '(Nie udało się połączyć ze znajomym AI — wyślij wiadomość ponownie za chwilę. ${e.runtimeType})', 'pt': '(Não deu para falar com seu amigo AI — envie de novo daqui a pouco. ${e.runtimeType})', 'ru': '(Не удалось связаться с AI-другом — отправь ещё раз чуть позже. ${e.runtimeType})', 'th': '(ติดต่อเพื่อน AI ไม่ได้ — ลองส่งอีกครั้งในอีกสักครู่ ${e.runtimeType})', 'tr': '(AI arkadaşına ulaşılamadı — birazdan tekrar gönder. ${e.runtimeType})', 'vi': '(Chưa kết nối được với bạn AI — bạn gửi lại sau giây lát nhé. ${e.runtimeType})', 'kk': '(AI досыңызға хабарласу мүмкін болмады — сәлден соң қайта жіберіңіз. ${e.runtimeType})', 'km': '(មិនអាចភ្ជាប់ទៅមិត្ត AI បានទេ — សូមផ្ញើម្ដងទៀតបន្តិចក្រោយ។ ${e.runtimeType})', 'lo': '(ຕິດຕໍ່ໝູ່ AI ບໍ່ໄດ້ — ກະລຸນາສົ່ງໃໝ່ໃນອີກຈັກໜ້ອຍ ${e.runtimeType})', 'mn': '(AI найзтай холбогдож чадсангүй — түр хүлээгээд дахин илгээнэ үү. ${e.runtimeType})', 'ms': '(Tidak dapat menghubungi kawan AI anda — sila hantar semula sebentar lagi. ${e.runtimeType})', 'my': '(AI သူငယ်ချင်းနဲ့ ချိတ်ဆက်မရပါ — ခဏနေ ထပ်ပို့ကြည့်ပါ။ ${e.runtimeType})', 'nl': '(Je AI-vriend is even niet bereikbaar — stuur het zo nog eens. ${e.runtimeType})', 'uz': '(AI doʻstingizga ulanib boʻlmadi — birozdan soʻng qayta yuboring. ${e.runtimeType})'} /*END*/)
          : widget.isPersona
              ? '좋아! 한 칸 더 자연스럽게 말해볼 수 있어. 아래 제안 볼래? ✨'
              : 'Ah nice! 저는 서울에 살아요 🙂';
    }
    if (!mounted) return;
    setState(() {
      _typing = false;
      _messages.add(ChatMessage(
        text: text,
        mine: false,
        time: _now(),
        fromPersona: widget.isPersona,
      ));
      if (_aiLadder && !_suggestionOpen) {
        _aiSuggestion = null;
        _aiSeq++;
        _aiLoading = false;
      }
    });
    _afterReply();
  }

  void _afterReply() {
    _scrollToBottom();
    _persist();
    // 대화가 길어지면 서버가 보는 최근 24턴 밖으로 밀려나기 전에 기억 메모로 옮겨 둔다.
    if (_messages.length - _memorizedUpTo >= 20) _memorize();
    // Re-run retrieval for the new turn (stays subtly present on a hit).
    // AI 친구 방은 자동으로 만들지 않는다 — ✦ 를 누를 때만 서버에 요청(GB10 부하·응답 7초).
    if (!_aiLadder) _refreshLadder();
  }

  String _now() {
    final t = TimeOfDay.now();
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // 뒤로 가기(버튼·제스처 모두) → 이번 세션 턴으로 플래시카드 추출을 백그라운드에 맡긴다.
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _wrapUp();
      },
      child: Scaffold(
      backgroundColor: AppColors.bg,
      appBar: _appBar(context),
      body: Column(
        children: [
          _learningBanner(),
          if (_examMode != null) _examStrip(),
          Expanded(
            child: GestureDetector(
              onTap: () => _focus.unfocus(),
              child: ListView.builder(
                controller: _scroll,
                // 아이폰 관용: 리스트를 끌어내리면 키보드가 따라 내려간다 (안드로이드도 무해).
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                itemCount: _messages.length + 1 + (_typing ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i == 0) return _dayDivider();
                  if (_typing && i == _messages.length + 1) {
                    return const _TypingBubble();
                  }
                  final m = _messages[i - 1];
                  final ai = (widget.bot != null || widget.isPersona) && !m.mine && m.text.isNotEmpty;
                  return _MessageBubble(
                      msg: m,
                      onReport: ai ? () => _reportAi(i - 1) : null,
                      onPickCandidate: m.candidates.isEmpty ? null : (c) => _pickCandidate(m, c),
                      practiceLang: (m.mine && m.audioPath != null && (m.translation ?? '').isNotEmpty) ? widget.myTarget : null);
                },
              ),
            ),
          ),
          // Suggestion panel (rises above the composer, 떴다 사라졌다).
          SuggestionPanel(
            open: _suggestionOpen,
            suggestion: _currentSuggestion(),
            myTarget: widget.myTarget,
            registerSupported: LadderRepository.instance.supportsRegister(widget.myTarget),
            register: _register,
            onToggleRegister: _toggleRegister,
            onUse: _useRung,
            onClose: _closeSuggestion,
            onCycle: _refreshLadder,
            isLocked: (r) => progress.rungLocked(r.level),
          ),
          if (_nuance != null) _nuanceStrip(_nuance!),
          if (_showSurvivalChips) _survivalChips(),
          _composer(),
        ],
      ),
      ),
    );
  }

  PreferredSizeWidget _appBar(BuildContext context) {
    return AppBar(
      titleSpacing: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        onPressed: _leave,
      ),
      title: Row(
        children: [
          _headerAvatar(),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(widget.title.split(' · ').first,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                GestureDetector(
                  onTap: widget.isPersona && widget.bot == null ? _changeMbti : null,
                  child: Text(
                    widget.bot != null
                        ? widget.bot!.subtitle
                        : widget.isPersona
                        ? tr('AI 친구 · ${appState.mbti} · 성격 바꾸기', 'AI friend · ${appState.mbti} · change personality',
                            ja: 'AIフレンド · ${appState.mbti} · 性格を変える',
                            zh: 'AI朋友 · ${appState.mbti} · 更换性格',
                            tw: 'AI朋友 · ${appState.mbti} · 更換個性', /*L10N*/ x: {'ar': 'صديق AI · ${appState.mbti} · تغيير الشخصية', 'de': 'AI-Freund · ${appState.mbti} · Persönlichkeit ändern', 'el': 'AI φίλος · ${appState.mbti} · αλλαγή προσωπικότητας', 'es': 'Amigo AI · ${appState.mbti} · cambiar personalidad', 'fa': 'دوست AI · ${appState.mbti} · تغییر شخصیت', 'fil': 'AI friend · ${appState.mbti} · palitan ang personality', 'fr': 'Ami IA · ${appState.mbti} · changer de personnalité', 'hi': 'AI दोस्त · ${appState.mbti} · पर्सनैलिटी बदलें', 'hu': 'AI-barát · ${appState.mbti} · személyiség módosítása', 'id': 'Teman AI · ${appState.mbti} · ubah kepribadian', 'it': 'Amico AI · ${appState.mbti} · cambia personalità', 'pl': 'Znajomy AI · ${appState.mbti} · zmień osobowość', 'pt': 'Amigo AI · ${appState.mbti} · mudar personalidade', 'ru': 'AI-друг · ${appState.mbti} · сменить характер', 'th': 'เพื่อน AI · ${appState.mbti} · เปลี่ยนบุคลิก', 'tr': 'AI arkadaş · ${appState.mbti} · kişiliği değiştir', 'vi': 'Bạn AI · ${appState.mbti} · đổi tính cách', 'kk': 'AI дос · ${appState.mbti} · мінезін өзгерту', 'km': 'មិត្ត AI · ${appState.mbti} · ប្ដូរបុគ្គលិកលក្ខណៈ', 'lo': 'ໝູ່ AI · ${appState.mbti} · ປ່ຽນບຸກຄະລິກ', 'mn': 'AI найз · ${appState.mbti} · зан чанар солих', 'ms': 'Kawan AI · ${appState.mbti} · tukar personaliti', 'my': 'AI သူငယ်ချင်း · ${appState.mbti} · စရိုက် ပြောင်းရန်', 'nl': 'AI-vriend · ${appState.mbti} · persoonlijkheid wijzigen', 'uz': 'AI doʻst · ${appState.mbti} · xarakterni oʻzgartirish'} /*END*/)
                        : (widget.online ? tr('● 온라인', '● Online', ja: '● オンライン', zh: '● 在线', tw: '● 線上') : tr('오프라인', 'Offline',
                            ja: 'オフライン',
                            zh: '离线',
                            tw: '離線')),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: widget.isPersona
                          ? AppColors.teal
                          : (widget.online ? AppColors.online : AppColors.inkFaint),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (widget.isPersona)
          IconButton(
            tooltip: tr('지금까지 대화에서 카드 만들기', 'Make flashcards from this chat',
                ja: 'これまでの会話からカードを作る',
                zh: '用目前的对话生成闪卡',
                tw: '用目前的對話製作單字卡'),
            onPressed: _extracting ? null : () => _extractCards(manual: true),
            icon: _extracting
                ? const SizedBox(
                    width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.teal))
                : const Icon(Icons.style_rounded, size: 21, color: AppColors.inkSoft),
          )
        else
          const SizedBox(width: 8),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: AppColors.line),
      ),
    );
  }

  Widget _headerAvatar() {
    if (widget.bot != null) return BotAvatar(botId: widget.bot!.id, size: 36, radius: 12);
    if (widget.isPersona) {
      return Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: AppColors.brandSunset),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SmartImage(
        url: Img.person(widget.photoSeed, w: 120, h: 120),
        seed: widget.photoSeed,
        width: 36,
        height: 36,
      ),
    );
  }

  /// Per memo 16 — explicit learning-language indicator + small toggle.
  /// Slim, low-key strip so it informs without competing with the conversation.
  Widget _learningBanner() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 7, 10, 7),
      child: Row(
        children: [
          if (widget.partnerNative != widget.myTarget) ...[
            LangFlag(lang: widget.partnerNative, size: 15, ring: false),
            const SizedBox(width: 3),
            Icon(Icons.arrow_right_alt_rounded, size: 14, color: AppColors.inkFaint),
            const SizedBox(width: 3),
          ],
          LangFlag(lang: widget.myTarget, size: 15, ring: false),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              _learningMode
                  ? tr('${Language.byCode(widget.myTarget).native} 학습 모드 — 이 언어 발화만 평가',
                      '${Language.byCode(widget.myTarget).native} learning mode — only this language is scored',
                      ja: '${Language.byCode(widget.myTarget).native} 学習モード — この言語の発話だけを評価',
                      zh: '${Language.byCode(widget.myTarget).native} 学习模式 — 只对该语言的发言评分',
                      tw: '${Language.byCode(widget.myTarget).native} 學習模式 — 只對該語言的發言評分', /*L10N*/ x: {'ar': 'وضع تعلّم ${Language.byCode(widget.myTarget).native} — التقييم لهذه اللغة فقط', 'de': 'Lernmodus ${Language.byCode(widget.myTarget).native} — nur diese Sprache wird bewertet', 'el': 'Λειτουργία εκμάθησης: ${Language.byCode(widget.myTarget).native} — βαθμολογείται μόνο αυτή η γλώσσα', 'es': 'Modo de aprendizaje de ${Language.byCode(widget.myTarget).native} — solo se evalúa este idioma', 'fa': 'حالت یادگیری ${Language.byCode(widget.myTarget).native} — فقط همین زبان ارزیابی می‌شود', 'fil': '${Language.byCode(widget.myTarget).native} learning mode — ang wikang ito lang ang may score', 'fr': 'Mode apprentissage ${Language.byCode(widget.myTarget).native} — seule cette langue est notée', 'hi': '${Language.byCode(widget.myTarget).native} लर्निंग मोड — सिर्फ़ इसी भाषा पर स्कोर मिलता है', 'hu': '${Language.byCode(widget.myTarget).native} tanulómód — csak ezt a nyelvet értékeljük', 'id': 'Mode belajar ${Language.byCode(widget.myTarget).native} — hanya bahasa ini yang dinilai', 'it': 'Modalità studio ${Language.byCode(widget.myTarget).native} — viene valutata solo questa lingua', 'pl': 'Tryb nauki: ${Language.byCode(widget.myTarget).native} — oceniany jest tylko ten język', 'pt': 'Modo de estudo de ${Language.byCode(widget.myTarget).native} — só este idioma é avaliado', 'ru': 'Режим изучения: ${Language.byCode(widget.myTarget).native} — оценивается только этот язык', 'th': 'โหมดเรียน${Language.byCode(widget.myTarget).native} — ให้คะแนนเฉพาะภาษานี้', 'tr': '${Language.byCode(widget.myTarget).native} öğrenme modu — yalnızca bu dil puanlanır', 'vi': 'Chế độ học ${Language.byCode(widget.myTarget).native} — chỉ ngôn ngữ này được chấm điểm', 'kk': 'Үйрену режимі: ${Language.byCode(widget.myTarget).native} — тек осы тіл бағаланады', 'km': 'របៀបរៀន ${Language.byCode(widget.myTarget).native} — ដាក់ពិន្ទុតែភាសានេះប៉ុណ្ណោះ', 'lo': 'ໂໝດຮຽນ ${Language.byCode(widget.myTarget).native} — ໃຫ້ຄະແນນສະເພາະພາສານີ້', 'mn': '${Language.byCode(widget.myTarget).native} сурах горим — зөвхөн энэ хэлийг үнэлнэ', 'ms': 'Mod belajar ${Language.byCode(widget.myTarget).native} — hanya bahasa ini dinilai', 'my': '${Language.byCode(widget.myTarget).native} သင်ယူမှုမုဒ် — ဒီဘာသာစကားကိုသာ အမှတ်ပေးပါတယ်', 'nl': 'Leermodus ${Language.byCode(widget.myTarget).native} — alleen deze taal wordt beoordeeld', 'uz': '${Language.byCode(widget.myTarget).native} oʻrganish rejimi — faqat shu til baholanadi'} /*END*/)
                  : tr('일반 대화 — 평가하지 않음', 'Casual chat — not scored',
                      ja: '普通の会話 — 評価しません',
                      zh: '普通聊天 — 不评分',
                      tw: '一般聊天 — 不評分'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.1,
                color: _learningMode ? AppColors.tealDeep : AppColors.inkFaint,
              ),
            ),
          ),
          if (_examMode == null && _availableExams.isNotEmpty) _examEntryChip(),
          Transform.scale(
            scale: 0.66,
            child: Switch(
              value: _learningMode,
              activeThumbColor: Colors.white,
              activeTrackColor: AppColors.teal,
              onChanged: (v) => setState(() => _learningMode = v),
            ),
          ),
        ],
      ),
    );
  }

  /// 🎯 entry — one goal starts straight away, two goals open a tiny picker.
  Widget _examEntryChip() {
    final exams = _availableExams;
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Tappable(
        onTap: () async {
          if (exams.length == 1) {
            _startExam(exams.first);
            return;
          }
          final box = context.findRenderObject() as RenderBox?;
          final picked = await showMenu<String>(
            context: context,
            position: RelativeRect.fromLTRB(
              (box?.size.width ?? 300) - 160, 140, 12, 0),
            items: [
              for (final e in exams)
                PopupMenuItem(value: e, height: 40, child: Text(_examLabel(e))),
            ],
          );
          if (picked != null) _startExam(picked);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.coral.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: AppColors.coral.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.track_changes_rounded, size: 12, color: AppColors.coral),
              const SizedBox(width: 4),
              Text(tr('시험모드', 'Exam mode', ja: '試験モード', zh: '考试模式', tw: '考試模式'),
                  style: const TextStyle(
                      fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.coral)),
            ],
          ),
        ),
      ),
    );
  }

  /// Active-exam strip — current topic + 모범답안/다음 문제/종료.
  Widget _examStrip() {
    final item = _examItem;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.coral.withValues(alpha: 0.06),
        border: const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      child: Row(
        children: [
          const Icon(Icons.track_changes_rounded, size: 13, color: AppColors.coral),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              item == null
                  ? _examLabel(_examMode!)
                  : '${_examLabel(_examMode!)} · ${uiKo && item.topicKo.isNotEmpty ? item.topicKo : item.topic}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.coral),
            ),
          ),
          _examAction(
            label: tr('모범답안', 'Model answers', ja: '模範解答', zh: '范例答案', tw: '範例答案'),
            icon: Icons.menu_book_rounded,
            emphasized: _examAnswered,
            onTap: _openExamSheet,
          ),
          const SizedBox(width: 6),
          _examAction(
            label: tr('다음 문제', 'Next question', ja: '次の問題', zh: '下一题', tw: '下一題'),
            icon: Icons.skip_next_rounded,
            onTap: _askExamItem,
          ),
          IconButton(
            onPressed: _exitExam,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close_rounded, size: 16, color: AppColors.inkFaint),
          ),
        ],
      ),
    );
  }

  Widget _examAction({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool emphasized = false,
  }) {
    return Tappable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: emphasized ? AppColors.coral : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
              color: emphasized ? AppColors.coral : AppColors.line),
          boxShadow: emphasized
              ? [BoxShadow(color: AppColors.coral.withValues(alpha: 0.35), blurRadius: 8)]
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: 12, color: emphasized ? Colors.white : AppColors.inkSoft),
            const SizedBox(width: 3),
            Text(label,
                style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: emphasized ? Colors.white : AppColors.inkSoft)),
          ],
        ),
      ),
    );
  }

  /// 채택한 표현의 위험도/문화 함의 경고 (메모 10-G·J) — 컴포저 바로 위 한 줄.
  Widget _nuanceStrip(NuanceEntry n) {
    return Container(
      width: double.infinity,
      color: n.riskColor.withValues(alpha: 0.09),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: Row(
        children: [
          Icon(n.risk >= 3 ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
              size: 14, color: n.riskColor),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              '${n.riskLabel} · ${n.tip}',
              maxLines: 2,
              style: TextStyle(
                  fontSize: 11,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: n.riskColor),
            ),
          ),
        ],
      ),
    );
  }

  /// 메타학습 퀵칩 (메모 10-T) — A1·A2 학습자, 빈 컴포저에서만 노출.
  /// "이거 ○○어로 뭐예요?" 같은 생존 표현은 앱 밖 학습을 스스로 이어가게 한다.
  bool get _showSurvivalChips {
    final band = appState.level.split('-').first;
    return _learningMode &&
        _examMode == null &&
        _input.text.isEmpty &&
        (band == 'A1' || band == 'A2');
  }

  Widget _survivalChips() {
    final phrases = survivalFor(widget.myTarget);
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.only(top: 6),
      child: SizedBox(
        height: 32,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (final p in phrases)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Tappable(
                  scale: 0.95,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    progress.awardLearn(1);
                    _input.text = p;
                    _input.selection =
                        TextSelection.collapsed(offset: p.length);
                    _focus.requestFocus();
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.tealSoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(p,
                        style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.tealDeep)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dayDivider() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(tr('오늘', 'Today', ja: '今日', zh: '今天', tw: '今天'), style: AppType.micro),
        ),
      ),
    );
  }

  Widget _composer() {
    final hasText = _input.text.trim().isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: _recording ? _recordingBar() : Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _composerIcon(Icons.translate_rounded, _openTranslator),
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 42, maxHeight: 120),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(22),
                    border: _pendingLevel != null
                        ? Border.all(color: AppColors.teal.withValues(alpha: 0.6), width: 1.4)
                        : null,
                  ),
                  child: Row(
                    children: [
                      if (_pendingLevel != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Tag(text: _pendingLevel!, color: AppColors.teal, filled: true),
                        ),
                      Expanded(
                        child: TextField(
                          controller: _input,
                          focusNode: _focus,
                          minLines: 1,
                          maxLines: 5,
                          style: const TextStyle(fontSize: 14, height: 1.35, color: AppColors.ink),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: tr('메시지 입력…', 'Type a message…',
                                ja: 'メッセージを入力…',
                                zh: '输入消息…',
                                tw: '輸入訊息…'),
                            hintStyle: const TextStyle(fontSize: 14, color: AppColors.inkFaint),
                          ),
                          onSubmitted: (_) => _send(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // "✦ AI" 추천 문장 단추 — 2026-12-18 사용자 "AI버튼 AI라고 글자 넣고 음성녹음도 바로 옆에": 입력 칸 밖으로 빼서 마이크 바로 왼쪽에 둔다.
              CompositedTransformTarget(
                link: _sparkLink,
                child: OverlayPortal(
                  key: _hintKey,
                  controller: _hintCtl,
                  overlayChildBuilder: (_) => _sparkHint(),
                  child: _SparkleButton(
                    active: _suggestionOpen,
                    onTap: () => _suggestionOpen ? _closeSuggestion() : _openSuggestion(),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _sendOrMic(hasText),
            ],
          ),
        ),
      ),
    );
  }

  /// 번역 도구 — 입력 중인 문장을 들고 열고, "입력창에 넣기"면 번역문으로 교체.
  Future<void> _openTranslator() async {
    _focus.unfocus();
    final inserted = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TranslateSheet(
        nativeLang: appState.nativeLang,
        targetLang: widget.myTarget,
        initialText: _input.text,
      ),
    );
    if (inserted == null || !mounted) return;
    _input.text = inserted;
    _input.selection = TextSelection.collapsed(offset: inserted.length);
    _focus.requestFocus();
  }

  Widget _composerIcon(IconData icon, VoidCallback onTap) => IconButton(
        onPressed: onTap,
        icon: Icon(icon, color: AppColors.inkSoft, size: 24),
        visualDensity: VisualDensity.compact,
      );

  /// 듣는 중 = 빨간 정지 버튼(탭하면 멈추고 받아쓴 글이 입력창에 남음) /
  /// 글이 있으면 보내기 / 비어 있으면 마이크.
  Widget _sendOrMic(bool hasText) {
    final send = hasText && !_listening;
    return GestureDetector(
      onLongPress: (!hasText && !_listening) ? _startListening : null,
      child: Tappable(
      onTap: _listening
          ? _stopListening
          : (hasText ? _send : (_examMode != null ? _startListening : _startRecording)),
      scale: 0.9,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          gradient: send ? const LinearGradient(colors: AppColors.brandSunset) : null,
          color: send ? null : (_listening ? AppColors.coral : AppColors.surfaceAlt),
          shape: BoxShape.circle,
        ),
        child: Icon(
          _listening ? Icons.stop_rounded : (hasText ? Icons.arrow_upward_rounded : Icons.mic_none_rounded),
          color: (send || _listening) ? Colors.white : AppColors.inkSoft,
          size: 21,
        ),
      ),
      ),
    );
  }

  // ---- 음성 메시지 ----------------------------------------------------------

  String _mmss(int sec) => '${sec ~/ 60}:${(sec % 60).toString().padLeft(2, '0')}';

  void _voiceSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(msg)));
  }

  Future<void> _startRecording() async {
    if (_recording) return;
    try {
      if (!await _rec.hasPermission()) {
        _voiceSnack(tr('마이크 권한이 필요해요', 'Microphone permission is needed',
            ja: 'マイクの許可が必要です',
            zh: '需要麦克风权限',
            tw: '需要麥克風權限'));
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final vdir = Directory('${dir.path}/voice');
      await vdir.create(recursive: true);
      final path = '${vdir.path}/v_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _rec.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, sampleRate: 16000, numChannels: 1, bitRate: 32000),
        path: path,
      );
      if (!mounted) return;
      _focus.unfocus();
      setState(() {
        _recording = true;
        _recSec = 0;
        _recPath = path;
      });
      _recTimer?.cancel();
      _recTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || !_recording) return;
        setState(() => _recSec++);
        if (_recSec >= _maxVoiceSec) _finishRecording(send: true);
      });
    } catch (_) {
      _voiceSnack(tr('녹음을 시작하지 못했어요', "Couldn't start recording",
          ja: '録音を開始できませんでした',
          zh: '无法开始录音',
          tw: '無法開始錄音'));
    }
  }

  Future<void> _finishRecording({required bool send}) async {
    if (!_recording || _finishing) return;
    _finishing = true;
    _recTimer?.cancel();
    final sec = _recSec;
    String? path;
    try {
      path = await _rec.stop();
    } catch (_) {}
    path ??= _recPath;
    _finishing = false;
    if (!mounted) return;
    setState(() => _recording = false);
    if (path == null) return;
    if (!send || sec < 1) {
      try {
        File(path).deleteSync();
      } catch (_) {}
      if (send) {
        _voiceSnack(tr('너무 짧아요 — 1초 이상 말해 주세요', 'Too short — speak for at least a second',
            ja: '短すぎます — 1秒以上話してください', zh: '太短了 — 请说 1 秒以上', tw: '太短了 — 請說 1 秒以上'));
      }
      return;
    }
    final msg = ChatMessage(text: '', mine: true, time: _now(), audioPath: path, audioSec: sec, pending: true);
    setState(() {
      _messages.add(msg);
      _aiSuggestion = null;
      _aiSeq++;
      _aiLoading = false;
      _suggestionOpen = false;
    });
    _scrollToBottom();
    var text = '';
    var pronScore = 0; // 학습 언어로 말했을 때만 서버가 준다(1~5)
    var cands = <String>[];
    String? original; // 모국어로 말했으면 서버가 학습 언어로 옮겨 준다 — 받아쓴 원문은 작게 같이 보여 준다
    try {
      final bytes = await File(path).readAsBytes();
      final r = await ChatlishApi.post(
        '/transcribe',
        {
          'audio': base64Encode(bytes),
          'targetLang': widget.myTarget,
          'nativeLang': appState.nativeLang,
          'level': appState.level,
          'prev': _messages.lastWhere((m) => !m.mine && m.text.isNotEmpty, orElse: () => ChatMessage(text: '', mine: false, time: '')).text,
        },
        timeout: const Duration(seconds: 45),
      );
      text = ((r['text'] as String?) ?? '').trim();
      final o = ((r['original'] as String?) ?? '').trim();
      if (o.isNotEmpty && o != text) original = o;
      pronScore = (r['pron'] as num?)?.toInt() ?? 0;
      cands = [for (final c in (r['candidates'] as List?) ?? const []) '$c'.trim()].where((c) => c.isNotEmpty).toList();
    } catch (_) {}
    if (!mounted) return;
    final i = _messages.indexOf(msg);
    if (i < 0) return;
    setState(() => _messages[i] =
        ChatMessage(text: text, mine: true, time: msg.time, audioPath: path, audioSec: sec, translation: original, pron: pronScore, candidates: cands, ts: msg.ts));
    _persist();
    if (text.isEmpty) return; // 말풍선에 "받아쓰지 못했어요" 가 보인다 — 답은 청하지 않는다
    _simulateReply();
  }

  /// 녹음 중 입력줄: 취소 · 경과 시간 · 보내기.
  Widget _recordingBar() {
    return Row(
      children: [
        IconButton(
          onPressed: () => _finishRecording(send: false),
          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.inkSoft, size: 24),
          tooltip: tr('취소', 'Cancel', ja: 'キャンセル', zh: '取消', tw: '取消'),
        ),
        Expanded(
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(22)),
            child: Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(color: AppColors.coral, shape: BoxShape.circle),
                ),
                const SizedBox(width: 9),
                Text(tr('녹음 중 ${_mmss(_recSec)}', 'Recording ${_mmss(_recSec)}',
                    ja: '録音中 ${_mmss(_recSec)}',
                    zh: '录音中 ${_mmss(_recSec)}',
                    tw: '錄音中 ${_mmss(_recSec)}', /*L10N*/ x: {'ar': 'جارٍ التسجيل ${_mmss(_recSec)}', 'de': 'Aufnahme ${_mmss(_recSec)}', 'el': 'Ηχογράφηση ${_mmss(_recSec)}', 'es': 'Grabando ${_mmss(_recSec)}', 'fa': 'در حال ضبط ${_mmss(_recSec)}', 'fil': 'Nagre-record ${_mmss(_recSec)}', 'fr': 'Enregistrement ${_mmss(_recSec)}', 'hi': 'रिकॉर्डिंग ${_mmss(_recSec)}', 'hu': 'Felvétel: ${_mmss(_recSec)}', 'id': 'Merekam ${_mmss(_recSec)}', 'it': 'Registrazione ${_mmss(_recSec)}', 'pl': 'Nagrywanie ${_mmss(_recSec)}', 'pt': 'Gravando ${_mmss(_recSec)}', 'ru': 'Запись ${_mmss(_recSec)}', 'th': 'กำลังบันทึก ${_mmss(_recSec)}', 'tr': 'Kaydediliyor ${_mmss(_recSec)}', 'vi': 'Đang ghi âm ${_mmss(_recSec)}', 'kk': 'Жазылып жатыр ${_mmss(_recSec)}', 'km': 'កំពុងថត ${_mmss(_recSec)}', 'lo': 'ກຳລັງອັດສຽງ ${_mmss(_recSec)}', 'mn': 'Бичиж байна ${_mmss(_recSec)}', 'ms': 'Merakam ${_mmss(_recSec)}', 'my': 'အသံသွင်းနေပါတယ် ${_mmss(_recSec)}', 'nl': 'Opname ${_mmss(_recSec)}', 'uz': 'Yozilmoqda ${_mmss(_recSec)}'} /*END*/),
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const Spacer(),
                Text(tr('최대 ${_mmss(_maxVoiceSec)}', 'Max ${_mmss(_maxVoiceSec)}',
                    ja: '最大 ${_mmss(_maxVoiceSec)}',
                    zh: '最长 ${_mmss(_maxVoiceSec)}',
                    tw: '最長 ${_mmss(_maxVoiceSec)}', /*L10N*/ x: {'ar': 'الحد الأقصى ${_mmss(_maxVoiceSec)}', 'de': 'Max. ${_mmss(_maxVoiceSec)}', 'el': 'Μέγ. ${_mmss(_maxVoiceSec)}', 'es': 'Máx. ${_mmss(_maxVoiceSec)}', 'fa': 'حداکثر ${_mmss(_maxVoiceSec)}', 'fil': 'Max ${_mmss(_maxVoiceSec)}', 'fr': 'Max ${_mmss(_maxVoiceSec)}', 'hi': 'अधिकतम ${_mmss(_maxVoiceSec)}', 'hu': 'Max. ${_mmss(_maxVoiceSec)}', 'id': 'Maks. ${_mmss(_maxVoiceSec)}', 'it': 'Max ${_mmss(_maxVoiceSec)}', 'pl': 'Maks. ${_mmss(_maxVoiceSec)}', 'pt': 'Máx. ${_mmss(_maxVoiceSec)}', 'ru': 'Макс. ${_mmss(_maxVoiceSec)}', 'th': 'สูงสุด ${_mmss(_maxVoiceSec)}', 'tr': 'En fazla ${_mmss(_maxVoiceSec)}', 'vi': 'Tối đa ${_mmss(_maxVoiceSec)}', 'kk': 'Ең көбі ${_mmss(_maxVoiceSec)}', 'km': 'អតិបរមា ${_mmss(_maxVoiceSec)}', 'lo': 'ສູງສຸດ ${_mmss(_maxVoiceSec)}', 'mn': 'Дээд тал нь ${_mmss(_maxVoiceSec)}', 'ms': 'Maks. ${_mmss(_maxVoiceSec)}', 'my': 'အများဆုံး ${_mmss(_maxVoiceSec)}', 'nl': 'Max. ${_mmss(_maxVoiceSec)}', 'uz': 'Koʻpi bilan ${_mmss(_maxVoiceSec)}'} /*END*/), style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tappable(
          onTap: () => _finishRecording(send: true),
          scale: 0.9,
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: AppColors.brandSunset),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 21),
          ),
        ),
      ],
    );
  }

  // ---- 음성 입력 ------------------------------------------------------------

  static String _localeFor(String lang) => switch (lang) {
        'ko' => 'ko_KR',
        'ja' => 'ja_JP',
        'zh' => 'zh_CN',
        'tw' => 'zh_TW',
        'vi' => 'vi_VN',
        'id' => 'id_ID',
        'th' => 'th_TH',
        'fil' => 'fil_PH',
        'hi' => 'hi_IN',
        'bn' => 'bn_BD',
        'gu' => 'gu_IN',
        'kn' => 'kn_IN',
        'ml' => 'ml_IN',
        'mr' => 'mr_IN',
        'pa' => 'pa_IN',
        'ta' => 'ta_IN',
        'te' => 'te_IN',
        'ur' => 'ur_PK',
        'ar-eg' => 'ar_EG',
        'ar-sa' => 'ar_SA',
        'fa' => 'fa_IR',
        'he' => 'he_IL',
        'tr' => 'tr_TR',
        'sw-ke' => 'sw_KE',
        'sw-tz' => 'sw_TZ',
        'zu' => 'zu_ZA',
        'de' => 'de_DE',
        'fr-fr' => 'fr_FR',
        'fr-ca' => 'fr_CA',
        'es-mx' => 'es_MX',
        'it' => 'it_IT',
        'pt-br' => 'pt_BR',
        'pt-pt' => 'pt_PT',
        'nl' => 'nl_NL',
        'ca-es' => 'ca_ES',
        'da' => 'da_DK',
        'sv' => 'sv_SE',
        'no' => 'nb_NO',
        'fi' => 'fi_FI',
        'is' => 'is_IS',
        'et' => 'et_EE',
        'lv' => 'lv_LV',
        'lt' => 'lt_LT',
        'ru' => 'ru_RU',
        'uk' => 'uk_UA',
        'pl' => 'pl_PL',
        'cs' => 'cs_CZ',
        'sk' => 'sk_SK',
        'sl' => 'sl_SI',
        'hr' => 'hr_HR',
        'sr' => 'sr_RS',
        'bg' => 'bg_BG',
        'ro' => 'ro_RO',
        'hu' => 'hu_HU',
        'el' => 'el_GR',
        _ => 'en_US',
      };

  Future<void> _startListening() async {
    if (!_sttReady) {
      _sttReady = await _stt.initialize(
        onStatus: (st) {
          if (!mounted) return;
          if (st == 'done' || st == 'notListening') setState(() => _listening = false);
        },
        onError: (_) {
          if (mounted) setState(() => _listening = false);
        },
      );
      if (!_sttReady) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(tr('이 기기에서 음성 인식을 쓸 수 없어요 (마이크 권한을 확인해 주세요)',
              "Speech recognition isn't available on this device (check microphone permission)",
              ja: 'この端末では音声認識を使えません（マイクの許可を確認してください）',
              zh: '此设备无法使用语音识别（请检查麦克风权限）',
              tw: '此裝置無法使用語音辨識（請檢查麥克風權限）')),
        ));
        return;
      }
    }
    _focus.unfocus();
    setState(() => _listening = true);
    await _stt.listen(
      listenOptions: stt.SpeechListenOptions(
        localeId: _localeFor(widget.myTarget),
        partialResults: true,
        listenMode: stt.ListenMode.dictation,
        cancelOnError: true,
        pauseFor: const Duration(seconds: 4),
        listenFor: const Duration(seconds: 60),
      ),
      onResult: (r) {
        if (!mounted) return;
        _input.text = r.recognizedWords;
        _input.selection = TextSelection.collapsed(offset: _input.text.length);
      },
    );
  }

  Future<void> _stopListening() async {
    await _stt.stop();
    if (mounted) setState(() => _listening = false);
  }

  // ---- 성격(MBTI) ------------------------------------------------------------

  Future<void> _changeMbti() async {
    final picked = await showMbtiSheet(context, current: appState.mbti);
    if (picked == null || picked == appState.mbti || !mounted) return;
    appState.setMbti(picked);
    setState(() {});
  }

  // ---- 플래시카드 추출 --------------------------------------------------------

  List<ChatTurn> get _unextractedTurns =>
      _messages.skip(_extractedUpTo).map((m) => ChatTurn(m.mine, m.text)).toList();

  /// 수동(앱바 카드 버튼) 또는 자동(방을 나갈 때). 학습자 발화 2턴 미만이면 건너뛴다.
  Future<void> _extractCards({required bool manual}) async {
    if (!widget.isPersona || _extracting) return;
    final turns = _unextractedTurns;
    if (turns.where((t) => t.mine).length < 2) {
      if (manual && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(tr('조금 더 대화한 뒤에 카드를 만들 수 있어요 (내 메시지 2개 이상)',
              'Chat a little more first — flashcards need at least 2 of your messages',
              ja: 'もう少し会話するとカードを作れます（自分のメッセージ2件以上）',
              zh: '再多聊几句才能生成闪卡（至少需要你的 2 条消息）',
              tw: '再多聊幾句才能製作單字卡（至少需要你的 2 則訊息）')),
        ));
      }
      return;
    }
    final upTo = _messages.length;
    if (mounted) setState(() => _extracting = true);
    try {
      final added = await FlashcardExtractor.extract(
        history: turns,
        targetLang: widget.myTarget,
        nativeLang: appState.nativeLang,
        level: appState.level,
        source: widget.title.split(' · ').first,
      );
      _extractedUpTo = upTo;
      _persist();
      if (manual && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.ink,
          content: Text(added > 0
              ? tr('표현 $added개를 플래시카드로 저장했어요 ✨',
                  added == 1 ? 'Saved 1 expression to flashcards ✨' : 'Saved $added expressions to flashcards ✨',
                  ja: '表現 $added 件をフラッシュカードに保存しました ✨',
                  zh: '已将 $added 个表达存入闪卡 ✨',
                  tw: '已將 $added 個表達存入單字卡 ✨')
              : tr('새로 저장할 표현이 없었어요', 'No new expressions to save',
                  ja: '新しく保存する表現はありませんでした',
                  zh: '没有新的表达可保存',
                  tw: '沒有新的表達可儲存')),
        ));
      }
    } catch (e) {
      if (manual && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(tr('카드 만들기에 실패했어요 (${e.runtimeType})', "Couldn't make flashcards (${e.runtimeType})",
              ja: 'カードを作れませんでした (${e.runtimeType})',
              zh: '闪卡生成失败 (${e.runtimeType})',
              tw: '單字卡製作失敗 (${e.runtimeType})', /*L10N*/ x: {'ar': 'تعذّر إنشاء البطاقات (${e.runtimeType})', 'de': 'Karteikarten konnten nicht erstellt werden (${e.runtimeType})', 'el': 'Δεν ήταν δυνατή η δημιουργία καρτών (${e.runtimeType})', 'es': 'No se pudieron crear las tarjetas (${e.runtimeType})', 'fa': 'فلش‌کارت ساخته نشد (${e.runtimeType})', 'fil': 'Hindi nakagawa ng flashcards (${e.runtimeType})', 'fr': 'Impossible de créer les cartes (${e.runtimeType})', 'hi': 'फ़्लैशकार्ड नहीं बन पाए (${e.runtimeType})', 'hu': 'Nem sikerült szókártyákat készíteni (${e.runtimeType})', 'id': 'Flashcard gagal dibuat (${e.runtimeType})', 'it': 'Impossibile creare le flashcard (${e.runtimeType})', 'pl': 'Nie udało się zrobić fiszek (${e.runtimeType})', 'pt': 'Não deu para criar os flashcards (${e.runtimeType})', 'ru': 'Не удалось сделать карточки (${e.runtimeType})', 'th': 'สร้างแฟลชการ์ดไม่ได้ (${e.runtimeType})', 'tr': 'Kartlar oluşturulamadı (${e.runtimeType})', 'vi': 'Chưa tạo được thẻ ghi nhớ (${e.runtimeType})', 'kk': 'Карточка жасалмады (${e.runtimeType})', 'km': 'មិនអាចបង្កើតកាតរំលឹកបានទេ (${e.runtimeType})', 'lo': 'ສ້າງບັດທົບທວນບໍ່ໄດ້ (${e.runtimeType})', 'mn': 'Карт үүсгэж чадсангүй (${e.runtimeType})', 'ms': 'Tidak dapat membuat kad imbas (${e.runtimeType})', 'my': 'ဖလက်ရှ်ကတ် လုပ်မရပါ (${e.runtimeType})', 'nl': 'Flashcards maken mislukt (${e.runtimeType})', 'uz': 'Kartochkalarni yaratib boʻlmadi (${e.runtimeType})'} /*END*/)),
        ));
      }
    } finally {
      if (mounted) setState(() => _extracting = false);
    }
  }

  /// 기억 메모 갱신 — 아직 반영 안 된 턴에 학습자 발화가 2개 이상일 때만. 실패하면 조용히 다음 기회에.
  Future<void> _memorize() async {
    if (_roomKey.isEmpty || _memorizing || Chat.active.engineLabel == 'mock') return;
    final turns = _messages.skip(_memorizedUpTo).map((m) => ChatTurn(m.mine, m.text)).toList();
    if (turns.where((t) => t.mine).length < 2) return;
    final upTo = _messages.length;
    _memorizing = true;
    try {
      await chatMemory.extract(roomKey: _roomKey, turns: turns, targetLang: widget.myTarget);
      _memorizedUpTo = upTo;
      _persist();
    } catch (_) {
      // 네트워크·모델 실패 — 인덱스를 그대로 둬서 다음에 다시 시도한다.
    } finally {
      _memorizing = false;
    }
  }

  /// 방을 떠날 때 한 번: 플래시카드 추출·기억 메모 갱신을 뒤에서 돌린다. 뒤로 가기(PopScope)와
  /// 두 화면에서 다른 화면이 이 방을 밀어낼 때(dispose) 둘 다 여기로 온다.
  bool _wrapped = false;
  void _wrapUp() {
    if (_wrapped) return;
    _wrapped = true;
    if (widget.isPersona && !_extracting) _extractCards(manual: false);
    _memorize();
  }

  /// 뒤로 가기 — 추출은 PopScope 콜백이 백그라운드로 보낸다(결과는 플래시카드 화면·배너에).
  void _leave() => Navigator.pop(context);

  /// "이 문장을 말하신 건가요?"에서 고른 문장을 발음 연습 목록(학습 리포트)에 넣는다.
  void _pickCandidate(ChatMessage m, String? chosen) {
    final i = _messages.indexOf(m);
    if (i < 0) return;
    if (chosen != null) {
      pron.add(PronItem(widget.myTarget, chosen, m.text, m.pron, DateTime.now().millisecondsSinceEpoch));
    }
    setState(() => _messages[i] = ChatMessage(
        text: m.text, mine: true, time: m.time, audioPath: m.audioPath, audioSec: m.audioSec, translation: m.translation, pron: m.pron, ts: m.ts));
    _persist();
    if (chosen != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 1800),
          content: Text(tr('학습 리포트의 발음 연습에 넣었어요', 'Added to pronunciation practice in your learning report',
              ja: '学習レポートの発音練習に追加しました',
              zh: '已加入学习报告的发音练习',
              tw: '已加入學習報告的發音練習'))));
    }
  }

  /// AI 답변 신고: 신고한 답과 바로 앞 내 말만 서버로 보낸다.
  Future<void> _reportAi(int idx) async {
    final reasons = [
      ('offensive', tr('불쾌하거나 혐오스러운 말', 'Offensive or hateful', ja: '不快・差別的な発言', zh: '冒犯或仇恨言论', tw: '冒犯或仇恨言論')),
      ('sexual', tr('성적인 내용', 'Sexual content', ja: '性的な内容', zh: '色情内容', tw: '性相關內容')),
      ('dangerous', tr('위험하거나 해로운 안내', 'Dangerous or harmful advice',
          ja: '危険・有害なアドバイス',
          zh: '危险或有害的建议',
          tw: '危險或有害的建議')),
      ('wrong', tr('틀린 설명·잘못된 교정', 'Wrong explanation or correction',
          ja: '誤った説明・添削',
          zh: '错误的解释或纠正',
          tw: '錯誤的解釋或糾正')),
      ('other', tr('그 밖의 문제', 'Something else', ja: 'その他の問題', zh: '其他问题', tw: '其他問題')),
    ];
    final reason = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 4),
              child: Text(tr('AI 답변 신고', 'Report AI reply', ja: 'AIの返答を報告', zh: '举报AI回复', tw: '檢舉AI回覆'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
              child: Text(tr('이 답과 바로 앞의 내 말만 전송돼요. 검토해서 서비스에 반영합니다.', "Only this reply and your message just before it are sent. We'll review it and use it to improve.",
                  ja: 'この返答と直前の自分のメッセージだけが送信されます。確認してサービスの改善に役立てます。',
                  zh: '只会发送这条回复和你上一条消息。我们会审核并用于改进服务。',
                  tw: '只會傳送這則回覆和你上一則訊息。我們會審查並用於改善服務。'),
                  style: Theme.of(c).textTheme.bodySmall),
            ),
            for (final r in reasons)
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 22),
                title: Text(r.$2, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink)),
                onTap: () => Navigator.pop(c, r.$1),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (reason == null || !mounted || idx >= _messages.length) return;
    String prev = '';
    for (var j = idx - 1; j >= 0; j--) {
      if (_messages[j].mine && _messages[j].text.isNotEmpty) {
        prev = _messages[j].text;
        break;
      }
    }
    var ok = true;
    try {
      await ChatlishApi.post('/ai-report', {
        'bot': widget.bot?.id ?? 'persona',
        'lang': appState.targetLang,
        'reason': reason,
        'text': _messages[idx].text,
        'prev': prev,
        'tz': DateTime.now().timeZoneOffset.inMinutes,
      }, timeout: const Duration(seconds: 15));
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text(ok
          ? tr('신고가 접수됐어요. 고맙습니다.', 'Report received. Thank you.',
              ja: '報告を受け付けました。ありがとうございます。',
              zh: '举报已收到，谢谢。',
              tw: '檢舉已收到，謝謝。')
          : tr('신고를 보내지 못했어요. 잠시 뒤 다시 시도해 주세요.', "Couldn't send the report. Please try again in a moment.",
              ja: '報告を送信できませんでした。しばらくしてからもう一度お試しください。',
              zh: '举报发送失败，请稍后再试。',
              tw: '檢舉傳送失敗，請稍後再試。')),
    ));
  }

  @override
  void dispose() {
    rootPushed.removeListener(_onRootPush);
    _persist();
    _wrapUp();
    _stt.stop();
    _recTimer?.cancel();
    _idleTimer?.cancel();
    _hintHide?.cancel();
    _rec.dispose();
    _scroll.dispose();
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }
}

class _SparkleButton extends StatefulWidget {
  const _SparkleButton({required this.active, required this.onTap});
  final bool active;
  final VoidCallback onTap;

  @override
  State<_SparkleButton> createState() => _SparkleButtonState();
}

class _SparkleButtonState extends State<_SparkleButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat(reverse: true);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.only(left: 6),
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final glow = 0.5 + 0.5 * _c.value;
            return Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 11),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: widget.active
                      ? AppColors.brandSunset
                      : [AppColors.teal, AppColors.coral],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.coral.withValues(alpha: 0.35 * glow),
                    blurRadius: 10 * glow,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.active ? Icons.keyboard_arrow_down_rounded : Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  const Text('AI',
                      style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.2)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }
}

class _MessageBubble extends StatefulWidget {
  const _MessageBubble({required this.msg, this.onReport, this.onPickCandidate, this.practiceLang});

  /// 모국어로 말해 학습 언어로 옮겨진 음성 메시지에 "발음 연습에 넣기" 단추를 보일 때의 학습 언어(없으면 안 보임).
  final String? practiceLang;

  /// 발음 후보 고르기(null = 둘 다 아님).
  final void Function(String?)? onPickCandidate;
  final ChatMessage msg;

  /// AI 답변 신고(스토어의 AI 생성 콘텐츠 정책). AI 방의 상대 말풍선에만 준다.
  final VoidCallback? onReport;

  @override
  State<_MessageBubble> createState() => _MessageBubbleState();
}

class _MessageBubbleState extends State<_MessageBubble> {
  bool _showTranslation = false;
  bool _loading = false;
  String? _translated;
  String? _trNote; // 어떤 번역인지 · 정확한 번역 남은 수

  Future<void> _toggleTranslation() async {
    setState(() => _showTranslation = !_showTranslation);
    if (_showTranslation && _translated == null && !_loading) {
      setState(() => _loading = true);
      try {
        final res = await Translation.active.translate(
          widget.msg.text,
          from: 'auto',
          to: Language.byCode(appState.nativeLang).name,
        );
        if (!mounted) return;
        setState(() {
          _translated = res.text;
          _trNote = res.engine;
          _loading = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _translated = widget.msg.translation ?? tr('번역을 불러오지 못했어요', "Couldn't load the translation",
              ja: '翻訳を読み込めませんでした',
              zh: '无法加载翻译',
              tw: '無法載入翻譯');
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.msg;
    final mine = m.mine;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, (1 - v) * 8), child: child),
      ),
      child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!mine) const SizedBox(width: 2),
              Flexible(
                child: GestureDetector(
                onLongPress: widget.onReport,
                child: Container(
                  constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.74),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: mine ? const LinearGradient(colors: AppColors.brandSunset) : null,
                    color: mine ? null : AppColors.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(mine ? 18 : 5),
                      bottomRight: Radius.circular(mine ? 5 : 18),
                    ),
                    border: mine ? null : Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (m.usedLevel != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.auto_awesome_rounded, size: 11, color: Colors.white70),
                              const SizedBox(width: 4),
                              Text(tr('사다리 ${m.usedLevel} 표현 사용', 'Used a ${m.usedLevel} ladder expression',
                                  ja: '表現ラダー ${m.usedLevel} の表現を使用',
                                  zh: '使用了表达阶梯 ${m.usedLevel} 表达',
                                  tw: '使用了表達階梯 ${m.usedLevel} 表達', /*L10N*/ x: {'ar': 'استخدمتَ تعبيرًا من السلّم بمستوى ${m.usedLevel}', 'de': 'Ausdruck der Stufe ${m.usedLevel} von der Leiter verwendet', 'el': 'Χρησιμοποιήθηκε έκφραση ${m.usedLevel} από τη σκάλα', 'es': 'Usaste una expresión ${m.usedLevel} de la escalera', 'fa': 'از یک عبارت نردبان ${m.usedLevel} استفاده شد', 'fil': 'Gumamit ng ${m.usedLevel} na ladder expression', 'fr': 'Expression de l’échelle ${m.usedLevel} utilisée', 'hi': '${m.usedLevel} लैडर एक्सप्रेशन इस्तेमाल किया', 'hu': '${m.usedLevel} szintű létrakifejezést használtál', 'id': 'Memakai ekspresi tangga ${m.usedLevel}', 'it': 'Hai usato un\'espressione ${m.usedLevel} della scala', 'pl': 'Użyto wyrażenia z drabinki na poziomie ${m.usedLevel}', 'pt': 'Usou uma expressão ${m.usedLevel} da escada', 'ru': 'Использовано выражение уровня ${m.usedLevel} из лестницы', 'th': 'ใช้สำนวนบันไดระดับ ${m.usedLevel}', 'tr': '${m.usedLevel} seviyesinde bir merdiven ifadesi kullanıldı', 'vi': 'Đã dùng cách diễn đạt ${m.usedLevel} trong thang', 'kk': 'Баспалдақтағы ${m.usedLevel} тіркесі қолданылды', 'km': 'បានប្រើឃ្លាជណ្ដើរកម្រិត ${m.usedLevel}', 'lo': 'ໃຊ້ສຳນວນຂັ້ນໄດລະດັບ ${m.usedLevel}', 'mn': 'Шатлалын ${m.usedLevel} хэллэг ашигласан', 'ms': 'Menggunakan ungkapan tangga ${m.usedLevel}', 'my': '${m.usedLevel} လှေကားအသုံးအနှုန်း သုံးထားပါတယ်', 'nl': '${m.usedLevel}-uitdrukking van de ladder gebruikt', 'uz': 'Narvonning ${m.usedLevel} iborasi ishlatildi'} /*END*/),
                                  style: const TextStyle(
                                      fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white70)),
                            ],
                          ),
                        ),
                      if (m.audioPath != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: _VoicePlayer(path: m.audioPath!, sec: m.audioSec, onDark: mine),
                        ),
                      Text(textDirection: textDirOf(m.text),
                        m.audioPath != null && m.text.isEmpty
                            ? (m.pending ? tr('받아쓰는 중…', 'Transcribing…',
                                ja: '文字起こし中…',
                                zh: '正在转写…',
                                tw: '語音轉文字中…') : tr('(받아쓰지 못했어요)', "(Couldn't transcribe)",
                                ja: '(文字起こしできませんでした)',
                                zh: '(无法转写)',
                                tw: '(無法轉成文字)'))
                            : m.text,
                        style: TextStyle(
                          fontSize: m.audioPath != null && m.text.isEmpty ? 12.5 : 14,
                          height: 1.4,
                          fontWeight: FontWeight.w500,
                          color: mine
                              ? (m.audioPath != null && m.text.isEmpty ? Colors.white70 : Colors.white)
                              : AppColors.ink,
                        ),
                      ),
                      if (m.audioPath != null && mine && m.translation != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(m.translation!,
                              style: const TextStyle(fontSize: 11.5, height: 1.35, color: Colors.white70)),
                        ),
                    ],
                  ),
                ),
                ),
              ),
            ],
          ),
          // Time + translation toggle for partner messages.
          Padding(
            padding: EdgeInsets.only(top: 4, left: mine ? 0 : 4, right: mine ? 4 : 0),
            child: Row(
              mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
              children: [
                Text(m.time, style: AppType.micro.copyWith(fontSize: 10)),
                if (!mine) ...[
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _toggleTranslation,
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      children: [
                        Icon(_showTranslation ? Icons.translate_rounded : Icons.translate_outlined,
                            size: 12, color: AppColors.teal),
                        const SizedBox(width: 3),
                        Text(_showTranslation ? tr('번역 숨기기', 'Hide translation',
                            ja: '翻訳を隠す',
                            zh: '隐藏翻译',
                            tw: '隱藏翻譯') : tr('번역 보기', 'Show translation',
                            ja: '翻訳を表示',
                            zh: '显示翻译',
                            tw: '顯示翻譯'),
                            style: const TextStyle(
                                fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.teal)),
                      ],
                    ),
                  ),
                  if (widget.onReport != null) ...[
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: widget.onReport,
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Icon(Icons.flag_outlined, size: 13, color: AppColors.inkFaint, semanticLabel: tr('AI 답변 신고', 'Report AI reply',
                            ja: 'AIの返答を報告',
                            zh: '举报AI回复',
                            tw: '檢舉AI回覆')),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          if (mine && m.pron > 0)
            Padding(
              padding: const EdgeInsets.only(top: 3, right: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  PronThumbs(m.pron),
                ],
              ),
            ),
          if (mine && widget.practiceLang != null && m.text.isNotEmpty)
            Builder(builder: (context) {
              // 모국어로 말한 것을 학습 언어로 옮겨 준 문장 — 발음 연습 목록(학습 리포트)에 넣어 따라 말해 보게 한다.
              final lang = widget.practiceLang!;
              final added = pron.items.any((x) => x.lang == lang && x.text == m.text);
              final color = added ? AppColors.inkFaint : AppColors.teal;
              return Padding(
                padding: const EdgeInsets.only(top: 4, right: 2),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: added
                      ? null
                      : () {
                          pron.add(PronItem(lang, m.text, m.translation ?? '', 0, DateTime.now().millisecondsSinceEpoch));
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 2),
                              content: Text(tr('발음 연습에 넣었어요 · 학습 리포트에서 듣고 따라 해 보세요', 'Added to pronunciation practice · listen and repeat in your report',
                                  ja: '発音練習に追加しました · 学習レポートで聞いて練習できます',
                                  zh: '已加入发音练习 · 可在学习报告中跟读',
                                  tw: '已加入發音練習 · 可在學習報告中跟讀'))));
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: added ? AppColors.surfaceAlt : AppColors.tealSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(added ? Icons.check_rounded : Icons.record_voice_over_rounded, size: 13, color: color),
                      const SizedBox(width: 4),
                      Text(
                          added
                              ? tr('발음 연습에 넣음', 'In pronunciation practice', ja: '発音練習に追加済み', zh: '已在发音练习中', tw: '已在發音練習中')
                              : tr('발음 연습에 넣기', 'Add to pronunciation practice', ja: '発音練習に追加', zh: '加入发音练习', tw: '加入發音練習'),
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
                    ]),
                  ),
                ),
              );
            }),
          if (mine && widget.onPickCandidate != null && m.candidates.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('이 문장을 말하신 건가요?', 'Did you mean one of these?',
                      ja: '言いたかったのはこの文ですか？',
                      zh: '你想说的是这句吗？',
                      tw: '你想說的是這句嗎？'),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  for (final c in m.candidates)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => widget.onPickCandidate!(c),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(Icons.radio_button_unchecked_rounded, size: 15, color: AppColors.teal),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                                child: Text(c,
                                    style: const TextStyle(fontSize: 13.5, height: 1.35, fontWeight: FontWeight.w600, color: AppColors.ink))),
                          ],
                        ),
                      ),
                    ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onPickCandidate!(null),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(tr('둘 다 아니에요', 'Neither', ja: 'どちらでもありません', zh: '都不是', tw: '都不是'), style: AppType.micro.copyWith(color: AppColors.inkFaint)),
                    ),
                  ),
                ],
              ),
            ),
          if (!mine)
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOut,
              child: _showTranslation ? _translationCard(context) : const SizedBox(width: double.infinity),
            ),
        ],
      ),
      ),
    );
  }

  Future<void> _copyBoth() async {
    await Clipboard.setData(ClipboardData(text: bilingualClipboard(widget.msg.text, _translated ?? '')));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: const Duration(milliseconds: 1400),
      content: Text(tr('원문과 번역을 복사했어요', 'Original and translation copied',
          ja: '原文と翻訳をコピーしました',
          zh: '已复制原文和翻译',
          tw: '已複製原文和翻譯')),
    ));
  }

  Widget _translationCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
      decoration: BoxDecoration(
        color: AppColors.tealSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: _loading
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 12, height: 12,
                  child: CircularProgressIndicator(strokeWidth: 1.8, color: AppColors.tealDeep),
                ),
                const SizedBox(width: 8),
                Text(tr('번역 중…', 'Translating…', ja: '翻訳中…', zh: '翻译中…', tw: '翻譯中…'), style: const TextStyle(fontSize: 12, color: AppColors.tealDeep, fontWeight: FontWeight.w600)),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_translated ?? '',
                    style: const TextStyle(
                        fontSize: 12.5, height: 1.4, color: AppColors.tealDeep, fontWeight: FontWeight.w500)),
                if (_trNote != null &&
                    (_trNote!.contains('번역') ||
                        _trNote!.contains('翻訳') ||
                        _trNote!.contains('翻译') ||
                        _trNote!.contains('翻譯') ||
                        _trNote!.toLowerCase().contains('translation')))
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(_trNote!, style: AppType.micro.copyWith(fontSize: 10, color: AppColors.inkFaint)),
                  ),
                const SizedBox(height: 5),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: _copyBoth,
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          const Icon(Icons.copy_all_rounded, size: 12, color: AppColors.tealDeep),
                          const SizedBox(width: 3),
                          Text(tr('원문+번역 복사', 'Copy both', ja: '原文＋翻訳をコピー', zh: '复制原文+翻译', tw: '複製原文+翻譯'),
                              style: const TextStyle(
                                  fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.tealDeep)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

/// Animated three-dot "typing…" bubble shown while the AI / partner replies.
/// 음성 메시지 재생 줄(▶ · 진행 막대 · 길이). 파일이 폰에서 지워졌으면 눌러도 아무 일도 없다.
class _VoicePlayer extends StatefulWidget {
  const _VoicePlayer({required this.path, required this.sec, required this.onDark});
  final String path;
  final int sec;
  final bool onDark;

  @override
  State<_VoicePlayer> createState() => _VoicePlayerState();
}

class _VoicePlayerState extends State<_VoicePlayer> {
  final _player = AudioPlayer();
  final _subs = <StreamSubscription<dynamic>>[];
  bool _playing = false;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _subs.add(_player.onPlayerComplete.listen((_) {
      if (mounted) setState(() { _playing = false; _progress = 0; });
    }));
    _subs.add(_player.onPositionChanged.listen((p) {
      if (!mounted || widget.sec <= 0) return;
      setState(() => _progress = (p.inMilliseconds / (widget.sec * 1000)).clamp(0.0, 1.0));
    }));
  }

  Future<void> _toggle() async {
    try {
      if (_playing) {
        await _player.pause();
        if (mounted) setState(() => _playing = false);
        return;
      }
      if (!File(widget.path).existsSync()) return;
      await _player.play(DeviceFileSource(widget.path));
      if (mounted) setState(() => _playing = true);
    } catch (_) {
      if (mounted) setState(() => _playing = false);
    }
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.onDark ? Colors.white : AppColors.ink;
    return GestureDetector(
      onTap: _toggle,
      behavior: HitTestBehavior.opaque,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, color: fg, size: 30),
          const SizedBox(width: 8),
          SizedBox(
            width: 110,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: _progress,
                minHeight: 4,
                backgroundColor: fg.withValues(alpha: 0.28),
                valueColor: AlwaysStoppedAnimation<Color>(fg),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text('${widget.sec ~/ 60}:${(widget.sec % 60).toString().padLeft(2, '0')}',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: fg.withValues(alpha: 0.85))),
        ],
      ),
    );
  }
}

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(18),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(5),
              bottomRight: Radius.circular(18),
            ),
            border: Border.all(color: AppColors.line),
          ),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                final phase = (_c.value + i * 0.22) % 1.0;
                final dy = -3 * (phase < 0.5 ? phase * 2 : (1 - phase) * 2);
                return Padding(
                  padding: EdgeInsets.only(right: i == 2 ? 0 : 5),
                  child: Transform.translate(
                    offset: Offset(0, dy),
                    child: Container(
                      width: 6.5, height: 6.5,
                      decoration: BoxDecoration(
                        color: AppColors.inkFaint.withValues(alpha: 0.4 + 0.6 * (1 - (dy / -3))),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }
}
