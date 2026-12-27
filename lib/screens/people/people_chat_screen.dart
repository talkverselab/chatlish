import '../../data/persona_tags.dart';
import '../../models/models.dart';
import '../../services/flashcard_service.dart';
import '../../widgets/two_pane.dart';
import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../l10n/tr.dart';

import '../../services/people_service.dart';
import '../../services/translation_service.dart';
import '../../services/chatlish_api.dart';
import '../../state/progress_state.dart';
import 'exchange_strings.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';
import 'person_widgets.dart';

/// 사람끼리의 대화방. AI 가 답하지 않는다. 대화는 서버에 저장된다(신고 확인용, 마지막 메시지 후 30일).
/// 실시간 연결이 아니라 3초마다 새 메시지를 묻는다.
class PeopleChatScreen extends StatefulWidget {
  const PeopleChatScreen({super.key, required this.match});
  final PeopleMatch match;

  @override
  State<PeopleChatScreen> createState() => _PeopleChatScreenState();
}

class _PeopleChatScreenState extends State<PeopleChatScreen> {
  final _msgs = <PeopleMsg>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Timer? _timer;
  bool _open = true, _sending = false, _loading = true, _polling = false;
  int _peerRead = 0;
  final _translating = <int>{};
  // 음성 메시지: 누르면 녹음, 보내면 서버가 받아쓴 글로 거른 뒤 올린다(최대 30초).
  static const _maxVoiceSec = 30;
  final _rec = AudioRecorder();
  Timer? _recTimer;
  bool _recording = false, _voiceSending = false;
  int _recSec = 0;
  String? _recPath;

  Person get _p => widget.match.person;

  @override
  void initState() {
    super.initState();
    // 목록의 열린 방 표시 — 그리는 도중에 값을 바꾸면 디버그에서 오류가 나므로 프레임 뒤에.
    final id = widget.match.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) openRoomId.value = id;
    });
    _input.addListener(() {
      if (mounted) setState(() {}); // 글이 있으면 보내기, 없으면 마이크
    });
    _poll();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _poll());
  }

  @override
  void dispose() {
    final id = widget.match.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (openRoomId.value == id) openRoomId.value = null;
    });
    _timer?.cancel();
    _recTimer?.cancel();
    _rec.dispose();
    _input.dispose();
    _scroll.dispose();
    people.refreshMatches();
    super.dispose();
  }

  Future<void> _poll() async {
    if (_polling) return;
    _polling = true;
    try {
      final after = _msgs.isEmpty ? 0 : _msgs.last.id;
      final (list, open, peerRead) = await people.messages(
        widget.match.id,
        after,
      );
      if (!mounted) return;
      final have = _msgs.map((m) => m.id).toSet();
      final fresh = list.where((m) => !have.contains(m.id)).toList();
      setState(() {
        _msgs.addAll(fresh);
        _open = open;
        _peerRead = peerRead;
        _loading = false;
      });
      if (fresh.isNotEmpty) _toBottom();
    } on PeopleError catch (e) {
      if (mounted && e.status == 404) setState(() => _open = false);
      if (mounted) setState(() => _loading = false);
    } finally {
      _polling = false;
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send({String? override}) async {
    final text = (override ?? _input.text).trim();
    if (text.isEmpty || _sending || !_open) return;
    setState(() => _sending = true);
    try {
      final m = await people.send(widget.match.id, text);
      if (!mounted) return;
      if (override == null) _input.clear();
      setState(() {
        if (!_msgs.any((x) => x.id == m.id)) _msgs.add(m);
      });
      if (m.text != text && override == null)
        toast(
          context,
          tr(
            '처음 3일 동안은 연락처·링크가 가려져요',
            'Contact details and links are hidden for the first 3 days',
            ja: '最初の3日間は、連絡先・リンクが伏せられます',
            zh: '最初 3 天内，联系方式和链接会被隐藏',
            tw: '最初 3 天內，聯絡方式和連結會被隱藏',
          ),
        );
      _toBottom();
    } on PeopleError catch (e) {
      if (!mounted) return;
      if (e.limit == 'closed') setState(() => _open = false);
      toast(context, e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _startRecording() async {
    if (_recording || _voiceSending || !_open) return;
    try {
      if (!await _rec.hasPermission()) {
        if (mounted) {
          toast(
            context,
            tr(
              '마이크 권한이 필요해요',
              'Microphone permission is needed',
              ja: 'マイクの許可が必要です',
              zh: '需要麦克风权限',
              tw: '需要麥克風權限',
            ),
          );
        }
        return;
      }
      final dir = Directory('${(await getTemporaryDirectory()).path}/pvoice');
      await dir.create(recursive: true);
      final path =
          '${dir.path}/rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _rec.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 16000,
          numChannels: 1,
          bitRate: 32000,
        ),
        path: path,
      );
      if (!mounted) return;
      FocusScope.of(context).unfocus();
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
      if (mounted) {
        toast(
          context,
          tr(
            '녹음을 시작하지 못했어요',
            "Couldn't start recording",
            ja: '録音を開始できませんでした',
            zh: '无法开始录音',
            tw: '無法開始錄音',
          ),
        );
      }
    }
  }

  Future<void> _finishRecording({required bool send}) async {
    if (!_recording) return;
    _recTimer?.cancel();
    final sec = _recSec;
    String? path;
    try {
      path = await _rec.stop();
    } catch (_) {}
    path ??= _recPath;
    if (!mounted) return;
    setState(() => _recording = false);
    if (path == null) return;
    void drop() {
      try {
        File(path!).deleteSync();
      } catch (_) {}
    }

    if (!send || sec < 1) {
      drop();
      if (send) {
        toast(
          context,
          tr(
            '너무 짧아요 — 1초 이상 말해 주세요',
            'Too short — speak for at least a second',
            ja: '短すぎます — 1秒以上話してください',
            zh: '太短了 — 请说 1 秒以上',
            tw: '太短了 — 請說 1 秒以上',
          ),
        );
      }
      return;
    }
    setState(() => _voiceSending = true);
    try {
      final m = await people.sendVoice(widget.match.id, path, sec);
      if (!mounted) return;
      setState(() {
        if (!_msgs.any((x) => x.id == m.id)) _msgs.add(m);
      });
      if (m.held) {
        toast(
          context,
          tr(
            '말소리를 알아듣지 못해 확인한 뒤 전달돼요',
            "We couldn't make out the speech, so it will be delivered after a check",
            ja: '音声を聞き取れなかったため、確認後に届きます',
            zh: '未能识别语音，确认后才会送达',
            tw: '無法辨識語音，確認後才會送達',
          ),
        );
      }
      _toBottom();
    } on PeopleError catch (e) {
      drop();
      if (!mounted) return;
      if (e.limit == 'closed') setState(() => _open = false);
      toast(context, e.message);
    } finally {
      if (mounted) setState(() => _voiceSending = false);
    }
  }

  String _mmss(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  /// 말풍선을 누르면 내 모국어로 번역(AI 방의 번역과 같은 서버 경로).
  Future<void> _translate(PeopleMsg m) async {
    if (m.text.isEmpty) return; // 받아쓴 글이 없는 음성
    if (m.translation != null) {
      setState(() => m.translation = null);
      return;
    }
    if (_translating.contains(m.id)) return;
    setState(() => _translating.add(m.id));
    try {
      final from = m.mine ? appState.targetLang : _p.native;
      final r = await Translation.active.translate(
        m.text,
        from: from,
        to: appState.nativeLang,
      );
      if (mounted) setState(() => m.translation = r.text);
    } catch (_) {
      if (mounted)
        toast(
          context,
          tr(
            '번역하지 못했어요',
            "Couldn't translate",
            ja: '翻訳できませんでした',
            zh: '无法翻译',
            tw: '無法翻譯',
          ),
        );
    } finally {
      if (mounted) setState(() => _translating.remove(m.id));
    }
  }

  // ---- 교정(서로 고쳐 주기, 2026-12-20) ------------------------------------------
  // 서버 형식을 바꾸지 않고 보통 글 메시지로 보낸다: "✏️ 원래 문장\n✅ 고친 문장". 예전 빌드에서도 그대로 읽힌다.
  static const _fixA = '✏️ ', _fixB = '\n✅ ';
  static (String, String)? _asFix(String t) {
    if (!t.startsWith(_fixA)) return null;
    // 서버가 줄바꿈을 빈칸으로 바꾸므로 ✅ 표시만으로 나눈다.
    final i = t.lastIndexOf('✅');
    if (i < 0) return null;
    return (t.substring(_fixA.length, i).trim(), t.substring(i + 1).trim());
  }

  Future<void> _fix(PeopleMsg m) async {
    final src = (_asFix(m.text)?.$2 ?? m.text).trim();
    if (src.isEmpty) return;
    final c = TextEditingController(text: src);
    final out = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          16 +
              MediaQuery.of(ctx).viewInsets.bottom +
              MediaQuery.of(ctx).padding.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                EX.fixTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                EX.fixSub,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                src,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.inkFaint,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const ValueKey('fix_input'),
                controller: c,
                autofocus: true,
                minLines: 1,
                maxLines: 5,
                maxLength: 480,
                decoration: InputDecoration(
                  counterText: '',
                  filled: true,
                  fillColor: AppColors.tealSoft,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GradientButton(
                key: const ValueKey('fix_send'),
                label: EX.fixSend,
                height: 48,
                onTap: () => Navigator.pop(ctx, c.text.trim()),
              ),
            ],
          ),
        ),
      ),
    );
    if (out == null || !mounted) return;
    if (out.isEmpty || out == src) {
      toast(context, EX.fixSame);
      return;
    }
    await _send(override: '$_fixA$src$_fixB$out');
  }

  Future<void> _bubbleMenu(PeopleMsg m) async {
    if (m.text.isEmpty) return;
    final v = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            if (!m.mine && _open)
              ListTile(
                key: const ValueKey('menu_fix'),
                leading: const Icon(
                  Icons.edit_note_rounded,
                  color: AppColors.tealDeep,
                ),
                title: Text(
                  EX.menuFix,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () => Navigator.pop(ctx, 'fix'),
              ),
            ListTile(
              leading: const Icon(
                Icons.translate_rounded,
                color: AppColors.inkSoft,
              ),
              title: Text(EX.toolTranslate),
              onTap: () => Navigator.pop(ctx, 'tr'),
            ),
            ListTile(
              leading: const Icon(Icons.copy_rounded, color: AppColors.inkSoft),
              title: Text(EX.menuCopy),
              onTap: () => Navigator.pop(ctx, 'copy'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || v == null) return;
    if (v == 'fix') return _fix(m);
    if (v == 'tr') return _translate(m);
    await Clipboard.setData(ClipboardData(text: _asFix(m.text)?.$2 ?? m.text));
  }

  // ---- ✦ AI 추천(사람 방) -----------------------------------------------------
  // 상대의 글이 들어가므로 서버는 이 요청을 보관하지 않는다(room: 'people').
  Future<void> _aiHelp() async {
    final target = appState.targetLangs.contains(_p.native)
        ? _p.native
        : appState.targetLang;
    final recent = _msgs.where((m) => m.text.isNotEmpty).toList();
    final hist = recent.length > 8 ? recent.sublist(recent.length - 8) : recent;
    final fut = ChatlishApi.post('/suggest', {
      'targetLang': target,
      'nativeLang': appState.nativeLang,
      'level': appState.level,
      'draft': _input.text.trim(),
      'history': [
        for (final m in hist)
          {'mine': m.mine, 'text': _asFix(m.text)?.$2 ?? m.text},
      ],
      'room': 'people',
    }, timeout: const Duration(seconds: 60));
    final pick = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                EX.aiTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                EX.aiSub,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: 12),
              FutureBuilder<Map<String, dynamic>>(
                future: fut,
                builder: (ctx, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.teal,
                        ),
                      ),
                    );
                  }
                  final rungs = [
                    for (final r
                        in ((snap.data?['rungs'] as List?) ?? const []))
                      if (r is Map && '${r['text'] ?? ''}'.trim().isNotEmpty)
                        ('${r['band'] ?? 'B1'}', '${r['text']}'.trim()),
                  ];
                  if (rungs.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        EX.aiFail,
                        style: const TextStyle(color: AppColors.inkSoft),
                      ),
                    );
                  }
                  return Column(
                    children: [
                      for (final r in rungs)
                        () {
                          final locked = progress.rungLocked(r.$1);
                          return Tappable(
                            onTap: locked
                                ? null
                                : () => Navigator.pop(ctx, r.$2),
                            child: Container(
                              key: ValueKey('ai_rung_${r.$1}'),
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                12,
                                14,
                                12,
                              ),
                              decoration: BoxDecoration(
                                color: locked
                                    ? AppColors.surfaceAlt
                                    : AppColors.tealSoft,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Tag(
                                    text: r.$1,
                                    color: locked
                                        ? AppColors.inkFaint
                                        : AppColors.tealDeep,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      locked ? EX.aiLocked : r.$2,
                                      style: TextStyle(
                                        fontSize: 15.5,
                                        height: 1.35,
                                        fontWeight: FontWeight.w600,
                                        color: locked
                                            ? AppColors.inkFaint
                                            : AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }(),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
    fut.ignore();
    if (pick != null && mounted) {
      _input.text = pick;
      _input.selection = TextSelection.collapsed(offset: pick.length);
    }
  }

  Widget _toolbar() {
    Widget chip(
      IconData? icon,
      String label,
      VoidCallback onTap, {
      bool strong = false,
      Key? key,
    }) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Tappable(
        onTap: onTap,
        child: Container(
          key: key,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: strong ? AppColors.tealSoft : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: strong ? AppColors.teal : AppColors.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 15,
                  color: strong ? AppColors.tealDeep : AppColors.inkSoft,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: strong ? AppColors.tealDeep : AppColors.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    PeopleMsg? lastPeer;
    for (final m in _msgs.reversed) {
      if (!m.mine && m.text.isNotEmpty) {
        lastPeer = m;
        break;
      }
    }
    return Container(
      color: AppColors.bg,
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            chip(
              null,
              EX.toolAi,
              _aiHelp,
              strong: true,
              key: const ValueKey('tool_ai'),
            ),
            chip(
              Icons.edit_note_rounded,
              EX.toolFix,
              () => lastPeer == null
                  ? toast(context, EX.hintFix)
                  : _fix(lastPeer),
              key: const ValueKey('tool_fix'),
            ),
            chip(
              Icons.translate_rounded,
              EX.toolTranslate,
              () => lastPeer == null
                  ? toast(context, EX.hintTranslate)
                  : _translate(lastPeer),
              key: const ValueKey('tool_tr'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _menu(String v) async {
    if (v == 'profile') {
      final r = await showPersonSheet(context, _p, canHello: false);
      if (r == 'gone' && mounted) Navigator.pop(context);
    } else if (v == 'report') {
      // 상대가 보낸 최근 메시지를 증거로 붙인다.
      final ids = _msgs.where((m) => !m.mine).map((m) => m.id).toList();
      final done = await showReportSheet(
        context,
        _p,
        matchId: widget.match.id,
        msgIds: ids.length > 20 ? ids.sublist(ids.length - 20) : ids,
      );
      if (done && mounted) Navigator.pop(context);
    } else if (v == 'block') {
      if (await confirmBlock(context, _p) && mounted) Navigator.pop(context);
    } else if (v == 'leave') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(
            tr(
              '대화방을 나갈까요?',
              'Leave this chat?',
              ja: 'このチャットから退出しますか？',
              zh: '要离开这个聊天吗？',
              tw: '要離開這個聊天嗎？',
            ),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          content: Text(
            tr(
              '방이 닫히고 목록에서 사라집니다.',
              'The chat closes and disappears from your list.',
              ja: 'チャットが閉じ、リストから消えます。',
              zh: '聊天将关闭并从列表中消失。',
              tw: '聊天將關閉並從列表中消失。',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(tr('취소', 'Cancel', ja: 'キャンセル', zh: '取消', tw: '取消')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(tr('나가기', 'Leave', ja: '退出', zh: '离开', tw: '離開')),
            ),
          ],
        ),
      );
      if (ok == true) {
        try {
          await people.leave(widget.match.id);
          if (mounted) Navigator.pop(context);
        } on PeopleError catch (e) {
          if (mounted) toast(context, e.message);
        }
      }
    }
  }

  String _time(int at) {
    final d = DateTime.fromMillisecondsSinceEpoch(at);
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        title: Tappable(
          onTap: () => _menu('profile'),
          child: Row(
            children: [
              PersonPhoto(person: _p, size: 36),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            _p.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        if (_p.verified)
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: VerifiedMark(size: 15),
                          ),
                      ],
                    ),
                    LangPair(person: _p, size: 12),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.ink),
            onSelected: _menu,
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'profile',
                child: Text(
                  tr(
                    '프로필 보기',
                    'View profile',
                    ja: 'プロフィールを見る',
                    zh: '查看个人资料',
                    tw: '查看個人檔案',
                  ),
                ),
              ),
              PopupMenuItem(
                value: 'report',
                child: Text(tr('신고', 'Report', ja: '通報', zh: '举报', tw: '檢舉')),
              ),
              PopupMenuItem(
                value: 'block',
                child: Text(tr('차단', 'Block', ja: 'ブロック', zh: '屏蔽', tw: '封鎖')),
              ),
              PopupMenuItem(
                value: 'leave',
                child: Text(
                  tr(
                    '대화방 나가기',
                    'Leave chat',
                    ja: 'チャットから退出',
                    zh: '离开聊天',
                    tw: '離開聊天',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: AppColors.teal,
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    itemCount: _msgs.length + 1,
                    itemBuilder: (context, i) =>
                        i == 0 ? _notice() : _bubble(_msgs[i - 1]),
                  ),
          ),
          if (_open && _showQuestions) _questionCards(),
          if (!_open)
            Container(
              width: double.infinity,
              color: AppColors.surfaceAlt,
              padding: EdgeInsets.fromLTRB(
                20,
                14,
                20,
                14 + MediaQuery.of(context).padding.bottom,
              ),
              child: Text(
                tr(
                  '닫힌 대화방이에요',
                  'This chat is closed',
                  ja: 'このチャットは閉じられています',
                  zh: '此聊天已关闭',
                  tw: '此聊天已關閉',
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.inkSoft),
              ),
            )
          else ...[
            if (!_recording) _toolbar(),
            _composer(),
          ],
        ],
      ),
    );
  }

  // ---- 첫 질문 카드(2026-12-27): 방이 막 열렸을 때 무슨 말을 할지 몰라 멈추는 것을 줄인다. 서버 없이 폰에서 만든다 ----
  String? _askBusy;

  /// 겹치는 관심사 → 상대 관심사 → 기본 질문 순으로 세 장.
  List<String> get _questions {
    final me = people.me;
    final mine = me?.interests ?? const <String>[];
    final shared = _p.interests.where(mine.contains).toList();
    final out = <String>[
      for (final t in shared.take(2)) EX.askShared(PersonaTags.label(t)),
      for (final t in _p.interests.where((t) => !shared.contains(t)).take(1))
        EX.askTheir(PersonaTags.label(t)),
      if (_p.city.isNotEmpty) EX.askCity(_p.city.split('|').last),
      EX.askWhy(Language.byCode(me?.native ?? appState.nativeLang).native),
      EX.askHow,
      EX.askDay,
    ];
    return out.take(3).toList();
  }

  /// 방이 열린 직후(주고받은 글이 6개 미만)에만 보인다.
  bool get _showQuestions =>
      !_loading && _msgs.length < 6 && _input.text.isEmpty;

  Future<void> _useQuestion(String q) async {
    if (_askBusy != null) return;
    setState(() => _askBusy = q);
    var text = q;
    try {
      // 화면 언어로 쓴 질문을 상대의 언어(내가 배우는 언어)로 옮겨 입력칸에 넣는다 — 보내기 전에 고칠 수 있다.
      if (uiLang != _p.native)
        text = (await Translation.active.translate(
          q,
          from: uiLang,
          to: _p.native,
        )).text;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _askBusy = null;
      _input.text = text;
      _input.selection = TextSelection.collapsed(offset: text.length);
    });
  }

  Widget _questionCards() => Padding(
    padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          EX.askTitle,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: AppColors.inkSoft,
          ),
        ),
        Text(
          EX.askSub,
          style: const TextStyle(fontSize: 11, color: AppColors.inkFaint),
        ),
        const SizedBox(height: 6),
        for (final (i, q) in _questions.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Tappable(
              key: ValueKey('ask_$i'),
              scale: 0.99,
              onTap: () => _useQuestion(q),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(
                  _askBusy == q ? '…' : q,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  /// 받은 교정을 복습 카드에 담는다 — 앞면 = 고친 문장, 예문 칸에 내가 쓴 원래 문장.
  void _saveFix(PeopleMsg m) {
    final f = _asFix(m.text);
    if (f == null) return;
    final now = DateTime.now();
    final n = flashcards.addAll([
      Flashcard(
        id: 'fix_${now.millisecondsSinceEpoch}',
        front: f.$2,
        back: m.translation ?? '',
        note: EX.fixLabel,
        example: f.$1,
        lang: appState.targetLang,
        createdAt: now,
        source: _p.name,
      ),
    ]);
    toast(context, n > 0 ? EX.fixSaved : EX.fixSavedAlready);
  }

  Widget _notice() => Padding(
    padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
    child: Text(
      tr(
        '사람과의 대화예요 — AI 가 아닙니다.\n말풍선을 누르면 번역돼요. 대화는 신고 확인을 위해 서버에 30일 동안 보관됩니다.\n돈·개인정보를 요구하면 바로 신고해 주세요.',
        'This is a chat with a real person — not an AI.\nTap a bubble to translate it. Chats are kept on our server for 30 days so reports can be reviewed.\nIf someone asks for money or personal information, report them right away.',
        ja: '人との会話です — AIではありません。\n吹き出しをタップすると翻訳されます。会話は通報内容の確認のため、サーバーに30日間保管されます。\nお金や個人情報を求められたら、すぐに通報してください。',
        zh: '这是与真人的聊天 — 不是 AI。\n点按气泡即可翻译。为核实举报，聊天记录会在服务器上保存 30 天。\n如果对方索要钱财或个人信息，请立即举报。',
        tw: '這是與真人的聊天 — 不是 AI。\n點一下對話泡泡即可翻譯。為查證檢舉，聊天紀錄會在伺服器上保存 30 天。\n如果對方索要金錢或個人資訊，請立即檢舉。',
      ),
      textAlign: TextAlign.center,
      style: const TextStyle(
        fontSize: 11.5,
        height: 1.5,
        color: AppColors.inkFaint,
      ),
    ),
  );

  Widget _bubble(PeopleMsg m) {
    final read = m.mine && m.id <= _peerRead;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: m.mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (m.mine) _meta(m, read),
          Flexible(
            child: GestureDetector(
              onTap: () => _translate(m),
              onLongPress: () => _bubbleMenu(m),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 9,
                ),
                constraints: BoxConstraints(
                  maxWidth: (MediaQuery.of(context).size.width * 0.72).clamp(
                    0.0,
                    520.0,
                  ),
                ), // 태블릿 가로에서 한 줄이 너무 길어지지 않게
                decoration: BoxDecoration(
                  color: m.mine ? AppColors.teal : AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: m.mine ? null : Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (m.isAudio)
                      PeopleVoicePlayer(id: m.id, sec: m.sec, onDark: m.mine),
                    if (m.held)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          tr(
                            '확인한 뒤 전달돼요',
                            'Delivered after a check',
                            ja: '確認後に届きます',
                            zh: '确认后送达',
                            tw: '確認後送達',
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    if (_asFix(m.text) != null) ...[
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_note_rounded,
                            size: 15,
                            color: m.mine ? Colors.white70 : AppColors.tealDeep,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            EX.fixLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: m.mine
                                  ? Colors.white70
                                  : AppColors.tealDeep,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _asFix(m.text)!.$1,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.35,
                          decoration: TextDecoration.lineThrough,
                          color: m.mine ? Colors.white70 : AppColors.inkFaint,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _asFix(m.text)!.$2,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.38,
                          fontWeight: FontWeight.w700,
                          color: m.mine ? Colors.white : AppColors.tealDeep,
                        ),
                      ),
                      if (!m.mine)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: GestureDetector(
                            key: ValueKey('fix_save_${m.id}'),
                            onTap: () => _saveFix(m),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.style_outlined,
                                  size: 14,
                                  color: AppColors.tealDeep,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  EX.fixSave,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.tealDeep,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ] else if (m.text.isNotEmpty)
                      Padding(
                        padding: EdgeInsets.only(top: m.isAudio ? 6 : 0),
                        child: Text(
                          m.text,
                          style: TextStyle(
                            fontSize: m.isAudio ? 13.5 : 15,
                            height: 1.38,
                            color: m.mine ? Colors.white : AppColors.ink,
                          ),
                        ),
                      ),
                    if (_translating.contains(m.id))
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          tr(
                            '번역 중…',
                            'Translating…',
                            ja: '翻訳中…',
                            zh: '翻译中…',
                            tw: '翻譯中…',
                          ),
                          style: TextStyle(
                            fontSize: 12,
                            color: m.mine ? Colors.white70 : AppColors.inkFaint,
                          ),
                        ),
                      ),
                    if (m.translation != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          m.translation!,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            color: m.mine ? Colors.white70 : AppColors.inkSoft,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (!m.mine) _meta(m, false),
        ],
      ),
    );
  }

  Widget _meta(PeopleMsg m, bool read) => Text(
    '${read ? '${tr('읽음', 'Read', ja: '既読', zh: '已读', tw: '已讀')} ' : ''}${_time(m.at)}',
    style: const TextStyle(fontSize: 10.5, color: AppColors.inkFaint),
  );

  Widget _recordingBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: EdgeInsets.fromLTRB(
        4,
        8,
        8,
        8 + MediaQuery.of(context).padding.bottom,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _finishRecording(send: false),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.inkSoft,
            ),
            tooltip: tr('취소', 'Cancel', ja: 'キャンセル', zh: '取消', tw: '取消'),
          ),
          Expanded(
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: AppColors.coral,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Text(
                    tr(
                      '녹음 중 ${_mmss(_recSec)}',
                      'Recording ${_mmss(_recSec)}',
                      ja: '録音中 ${_mmss(_recSec)}',
                      zh: '录音中 ${_mmss(_recSec)}',
                      tw: '錄音中 ${_mmss(_recSec)}',
                      /*L10N*/ x: {
                        'ar': 'جارٍ التسجيل ${_mmss(_recSec)}',
                        'de': 'Aufnahme ${_mmss(_recSec)}',
                        'el': 'Ηχογράφηση ${_mmss(_recSec)}',
                        'es': 'Grabando ${_mmss(_recSec)}',
                        'fa': 'در حال ضبط ${_mmss(_recSec)}',
                        'fil': 'Nagre-record ${_mmss(_recSec)}',
                        'fr': 'Enregistrement ${_mmss(_recSec)}',
                        'hi': 'रिकॉर्डिंग ${_mmss(_recSec)}',
                        'hu': 'Felvétel: ${_mmss(_recSec)}',
                        'id': 'Merekam ${_mmss(_recSec)}',
                        'it': 'Registrazione ${_mmss(_recSec)}',
                        'kk': 'Жазылып жатыр ${_mmss(_recSec)}',
                        'km': 'កំពុងថត ${_mmss(_recSec)}',
                        'lo': 'ກຳລັງອັດສຽງ ${_mmss(_recSec)}',
                        'mn': 'Бичиж байна ${_mmss(_recSec)}',
                        'ms': 'Merakam ${_mmss(_recSec)}',
                        'my': 'အသံသွင်းနေပါတယ် ${_mmss(_recSec)}',
                        'nl': 'Opname ${_mmss(_recSec)}',
                        'pl': 'Nagrywanie ${_mmss(_recSec)}',
                        'pt': 'Gravando ${_mmss(_recSec)}',
                        'ru': 'Запись ${_mmss(_recSec)}',
                        'th': 'กำลังบันทึก ${_mmss(_recSec)}',
                        'tr': 'Kaydediliyor ${_mmss(_recSec)}',
                        'uz': 'Yozilmoqda ${_mmss(_recSec)}',
                        'vi': 'Đang ghi âm ${_mmss(_recSec)}',
                      } /*END*/,
                    ),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    tr(
                      '최대 ${_mmss(_maxVoiceSec)}',
                      'Max ${_mmss(_maxVoiceSec)}',
                      ja: '最大 ${_mmss(_maxVoiceSec)}',
                      zh: '最长 ${_mmss(_maxVoiceSec)}',
                      tw: '最長 ${_mmss(_maxVoiceSec)}',
                      /*L10N*/ x: {
                        'ar': 'الحد الأقصى ${_mmss(_maxVoiceSec)}',
                        'de': 'Max. ${_mmss(_maxVoiceSec)}',
                        'el': 'Μέγ. ${_mmss(_maxVoiceSec)}',
                        'es': 'Máx. ${_mmss(_maxVoiceSec)}',
                        'fa': 'حداکثر ${_mmss(_maxVoiceSec)}',
                        'fil': 'Max ${_mmss(_maxVoiceSec)}',
                        'fr': 'Max ${_mmss(_maxVoiceSec)}',
                        'hi': 'अधिकतम ${_mmss(_maxVoiceSec)}',
                        'hu': 'Max. ${_mmss(_maxVoiceSec)}',
                        'id': 'Maks. ${_mmss(_maxVoiceSec)}',
                        'it': 'Max ${_mmss(_maxVoiceSec)}',
                        'kk': 'Ең көбі ${_mmss(_maxVoiceSec)}',
                        'km': 'អតិបរមា ${_mmss(_maxVoiceSec)}',
                        'lo': 'ສູງສຸດ ${_mmss(_maxVoiceSec)}',
                        'mn': 'Дээд тал нь ${_mmss(_maxVoiceSec)}',
                        'ms': 'Maks. ${_mmss(_maxVoiceSec)}',
                        'my': 'အများဆုံး ${_mmss(_maxVoiceSec)}',
                        'nl': 'Max. ${_mmss(_maxVoiceSec)}',
                        'pl': 'Maks. ${_mmss(_maxVoiceSec)}',
                        'pt': 'Máx. ${_mmss(_maxVoiceSec)}',
                        'ru': 'Макс. ${_mmss(_maxVoiceSec)}',
                        'th': 'สูงสุด ${_mmss(_maxVoiceSec)}',
                        'tr': 'En fazla ${_mmss(_maxVoiceSec)}',
                        'uz': 'Koʻpi bilan ${_mmss(_maxVoiceSec)}',
                        'vi': 'Tối đa ${_mmss(_maxVoiceSec)}',
                      } /*END*/,
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.inkFaint,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: () => _finishRecording(send: true),
            icon: const Icon(Icons.send_rounded, color: AppColors.teal),
          ),
        ],
      ),
    );
  }

  Widget _composer() {
    if (_recording) return _recordingBar();
    final hasText = _input.text.trim().isNotEmpty;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: EdgeInsets.fromLTRB(
        14,
        8,
        8,
        8 + MediaQuery.of(context).padding.bottom,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Focus(
              // 키보드를 단 태블릿·접는 폰: Enter = 보내기, Shift+Enter = 줄바꿈(한글·일본어 조합 중에는 건드리지 않는다). 화면 키보드의 줄바꿈은 그대로.
              onKeyEvent: (node, e) {
                if (e is KeyDownEvent &&
                    (e.logicalKey == LogicalKeyboardKey.enter ||
                        e.logicalKey == LogicalKeyboardKey.numpadEnter) &&
                    !HardwareKeyboard.instance.isShiftPressed &&
                    !_input.value.composing.isValid) {
                  _send();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 5,
                maxLength: 1000,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: tr(
                    '메시지 쓰기',
                    'Write a message',
                    ja: 'メッセージを入力',
                    zh: '输入消息',
                    tw: '輸入訊息',
                  ),
                  counterText: '',
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.surfaceAlt,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          if (_voiceSending)
            const Padding(
              padding: EdgeInsets.all(12),
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: AppColors.teal,
                ),
              ),
            )
          else if (hasText)
            IconButton(
              onPressed: _sending ? null : _send,
              icon: Icon(
                Icons.send_rounded,
                color: _sending ? AppColors.inkFaint : AppColors.teal,
              ),
            )
          else
            IconButton(
              onPressed: _startRecording,
              icon: const Icon(Icons.mic_rounded, color: AppColors.teal),
              tooltip: tr(
                '음성 메시지',
                'Voice message',
                ja: 'ボイスメッセージ',
                zh: '语音消息',
                tw: '語音訊息',
              ),
            ),
        ],
      ),
    );
  }
}

/// 음성 메시지 재생 줄(▶ · 진행 막대 · 길이). 폰에 없으면 누를 때 서버에서 받는다.
class PeopleVoicePlayer extends StatefulWidget {
  const PeopleVoicePlayer({
    super.key,
    required this.id,
    required this.sec,
    required this.onDark,
  });
  final int id, sec;
  final bool onDark;

  @override
  State<PeopleVoicePlayer> createState() => _PeopleVoicePlayerState();
}

class _PeopleVoicePlayerState extends State<PeopleVoicePlayer> {
  final _player = AudioPlayer();
  final _subs = <StreamSubscription<dynamic>>[];
  bool _playing = false, _loading = false;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _subs.add(
      _player.onPlayerComplete.listen((_) {
        if (mounted) {
          setState(() {
            _playing = false;
            _progress = 0;
          });
        }
      }),
    );
    _subs.add(
      _player.onPositionChanged.listen((p) {
        if (!mounted || widget.sec <= 0) return;
        setState(
          () => _progress = (p.inMilliseconds / (widget.sec * 1000)).clamp(
            0.0,
            1.0,
          ),
        );
      }),
    );
  }

  Future<void> _toggle() async {
    if (_loading) return;
    try {
      if (_playing) {
        await _player.pause();
        if (mounted) setState(() => _playing = false);
        return;
      }
      setState(() => _loading = true);
      final path = await people.voiceFile(widget.id);
      if (!mounted) return;
      setState(() => _loading = false);
      if (path == null) {
        toast(
          context,
          tr(
            '음성을 불러오지 못했어요',
            "Couldn't load the voice message",
            ja: '音声を読み込めませんでした',
            zh: '无法加载语音',
            tw: '無法載入語音',
          ),
        );
        return;
      }
      await _player.play(DeviceFileSource(path));
      if (mounted) setState(() => _playing = true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _playing = false;
          _loading = false;
        });
      }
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
          _loading
              ? SizedBox(
                  width: 30,
                  height: 30,
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: fg,
                    ),
                  ),
                )
              : Icon(
                  _playing
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_fill_rounded,
                  color: fg,
                  size: 30,
                ),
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
          Text(
            '${widget.sec ~/ 60}:${(widget.sec % 60).toString().padLeft(2, '0')}',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
