import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../l10n/tr.dart';

import '../../services/people_service.dart';
import '../../services/translation_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';
import 'person_widgets.dart';

/// 사람끼리의 대화방. AI 가 답하지 않는다. 대화는 서버에 저장된다(신고 확인용, 마지막 메시지 후 90일).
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
    _input.addListener(() {
      if (mounted) setState(() {}); // 글이 있으면 보내기, 없으면 마이크
    });
    _poll();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _poll());
  }

  @override
  void dispose() {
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
      final (list, open, peerRead) = await people.messages(widget.match.id, after);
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
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending || !_open) return;
    setState(() => _sending = true);
    try {
      final m = await people.send(widget.match.id, text);
      if (!mounted) return;
      _input.clear();
      setState(() {
        if (!_msgs.any((x) => x.id == m.id)) _msgs.add(m);
      });
      if (m.text != text) toast(context, '처음 3일 동안은 연락처·링크가 가려져요');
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
          toast(context, tr('마이크 권한이 필요해요', 'Microphone permission is needed', ja: 'マイクの許可が必要です', zh: '需要麦克风权限', tw: '需要麥克風權限'));
        }
        return;
      }
      final dir = Directory('${(await getTemporaryDirectory()).path}/pvoice');
      await dir.create(recursive: true);
      final path = '${dir.path}/rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _rec.start(const RecordConfig(encoder: AudioEncoder.aacLc, sampleRate: 16000, numChannels: 1, bitRate: 32000), path: path);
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
        toast(context, tr('녹음을 시작하지 못했어요', "Couldn't start recording", ja: '録音を開始できませんでした', zh: '无法开始录音', tw: '無法開始錄音'));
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
        toast(context, tr('너무 짧아요 — 1초 이상 말해 주세요', 'Too short — speak for at least a second',
            ja: '短すぎます — 1秒以上話してください', zh: '太短了 — 请说 1 秒以上', tw: '太短了 — 請說 1 秒以上'));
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
        toast(context, tr('말소리를 알아듣지 못해 확인한 뒤 전달돼요', "We couldn't make out the speech, so it will be delivered after a check",
            ja: '音声を聞き取れなかったため、確認後に届きます', zh: '未能识别语音，确认后才会送达', tw: '無法辨識語音，確認後才會送達'));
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
      final r = await Translation.active.translate(m.text, from: from, to: appState.nativeLang);
      if (mounted) setState(() => m.translation = r.text);
    } catch (_) {
      if (mounted) toast(context, '번역하지 못했어요');
    } finally {
      if (mounted) setState(() => _translating.remove(m.id));
    }
  }

  Future<void> _menu(String v) async {
    if (v == 'profile') {
      final r = await showPersonSheet(context, _p, canHello: false);
      if (r == 'gone' && mounted) Navigator.pop(context);
    } else if (v == 'report') {
      // 상대가 보낸 최근 메시지를 증거로 붙인다.
      final ids = _msgs.where((m) => !m.mine).map((m) => m.id).toList();
      final done = await showReportSheet(context, _p,
          matchId: widget.match.id, msgIds: ids.length > 20 ? ids.sublist(ids.length - 20) : ids);
      if (done && mounted) Navigator.pop(context);
    } else if (v == 'block') {
      if (await confirmBlock(context, _p) && mounted) Navigator.pop(context);
    } else if (v == 'leave') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('대화방을 나갈까요?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          content: const Text('방이 닫히고 목록에서 사라집니다.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('나가기')),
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
          child: Row(children: [
            PersonPhoto(person: _p, size: 36),
            const SizedBox(width: 10),
            Flexible(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(_p.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
                  ),
                  if (_p.verified) const Padding(padding: EdgeInsets.only(left: 4), child: VerifiedMark(size: 15)),
                ]),
                LangPair(person: _p, size: 12),
              ]),
            ),
          ]),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: AppColors.ink),
            onSelected: _menu,
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'profile', child: Text('프로필 보기')),
              PopupMenuItem(value: 'report', child: Text('신고')),
              PopupMenuItem(value: 'block', child: Text('차단')),
              PopupMenuItem(value: 'leave', child: Text('대화방 나가기')),
            ],
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.teal))
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  itemCount: _msgs.length + 1,
                  itemBuilder: (context, i) => i == 0 ? _notice() : _bubble(_msgs[i - 1]),
                ),
        ),
        if (!_open)
          Container(
            width: double.infinity,
            color: AppColors.surfaceAlt,
            padding: EdgeInsets.fromLTRB(20, 14, 20, 14 + MediaQuery.of(context).padding.bottom),
            child: const Text('닫힌 대화방이에요', textAlign: TextAlign.center, style: TextStyle(color: AppColors.inkSoft)),
          )
        else
          _composer(),
      ]),
    );
  }

  Widget _notice() => Padding(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
        child: Text(
          '사람과의 대화예요 — AI 가 아닙니다.\n말풍선을 누르면 번역돼요. 대화는 신고 확인을 위해 서버에 90일 동안 보관됩니다.\n돈·개인정보를 요구하면 바로 신고해 주세요.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11.5, height: 1.5, color: AppColors.inkFaint),
        ),
      );

  Widget _bubble(PeopleMsg m) {
    final read = m.mine && m.id <= _peerRead;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: m.mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (m.mine) _meta(m, read),
          Flexible(
            child: GestureDetector(
              onTap: () => _translate(m),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 6),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
                decoration: BoxDecoration(
                  color: m.mine ? AppColors.teal : AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: m.mine ? null : Border.all(color: AppColors.line),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (m.isAudio) PeopleVoicePlayer(id: m.id, sec: m.sec, onDark: m.mine),
                  if (m.held)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(tr('확인한 뒤 전달돼요', 'Delivered after a check', ja: '確認後に届きます', zh: '确认后送达', tw: '確認後送達'),
                          style: const TextStyle(fontSize: 12, color: Colors.white70)),
                    ),
                  if (m.text.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: m.isAudio ? 6 : 0),
                      child: Text(m.text,
                          style: TextStyle(fontSize: m.isAudio ? 13.5 : 15, height: 1.38, color: m.mine ? Colors.white : AppColors.ink)),
                    ),
                  if (_translating.contains(m.id))
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text('번역 중…', style: TextStyle(fontSize: 12, color: m.mine ? Colors.white70 : AppColors.inkFaint)),
                    ),
                  if (m.translation != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(m.translation!,
                          style: TextStyle(fontSize: 13, height: 1.35, color: m.mine ? Colors.white70 : AppColors.inkSoft)),
                    ),
                ]),
              ),
            ),
          ),
          if (!m.mine) _meta(m, false),
        ],
      ),
    );
  }

  Widget _meta(PeopleMsg m, bool read) => Text('${read ? '읽음 ' : ''}${_time(m.at)}',
      style: const TextStyle(fontSize: 10.5, color: AppColors.inkFaint));

  Widget _recordingBar() {
    return Container(
      decoration: BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.line))),
      padding: EdgeInsets.fromLTRB(4, 8, 8, 8 + MediaQuery.of(context).padding.bottom),
      child: Row(children: [
        IconButton(
          onPressed: () => _finishRecording(send: false),
          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.inkSoft),
          tooltip: tr('취소', 'Cancel', ja: 'キャンセル', zh: '取消', tw: '取消'),
        ),
        Expanded(
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(22)),
            child: Row(children: [
              Container(width: 9, height: 9, decoration: const BoxDecoration(color: AppColors.coral, shape: BoxShape.circle)),
              const SizedBox(width: 9),
              Text(
                  tr('녹음 중 ${_mmss(_recSec)}', 'Recording ${_mmss(_recSec)}',
                      ja: '録音中 ${_mmss(_recSec)}', zh: '录音中 ${_mmss(_recSec)}', tw: '錄音中 ${_mmss(_recSec)}'),
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const Spacer(),
              Text(
                  tr('최대 ${_mmss(_maxVoiceSec)}', 'Max ${_mmss(_maxVoiceSec)}',
                      ja: '最大 ${_mmss(_maxVoiceSec)}', zh: '最长 ${_mmss(_maxVoiceSec)}', tw: '最長 ${_mmss(_maxVoiceSec)}'),
                  style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
            ]),
          ),
        ),
        IconButton(
          onPressed: () => _finishRecording(send: true),
          icon: const Icon(Icons.send_rounded, color: AppColors.teal),
        ),
      ]),
    );
  }

  Widget _composer() {
    if (_recording) return _recordingBar();
    final hasText = _input.text.trim().isNotEmpty;
    return Container(
      decoration: BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.line))),
      padding: EdgeInsets.fromLTRB(14, 8, 8, 8 + MediaQuery.of(context).padding.bottom),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: TextField(
            controller: _input,
            minLines: 1,
            maxLines: 5,
            maxLength: 1000,
            textInputAction: TextInputAction.newline,
            decoration: InputDecoration(
              hintText: '메시지 쓰기',
              counterText: '',
              isDense: true,
              filled: true,
              fillColor: AppColors.surfaceAlt,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
            ),
          ),
        ),
        if (_voiceSending)
          const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.teal)),
          )
        else if (hasText)
          IconButton(
            onPressed: _sending ? null : _send,
            icon: Icon(Icons.send_rounded, color: _sending ? AppColors.inkFaint : AppColors.teal),
          )
        else
          IconButton(
            onPressed: _startRecording,
            icon: const Icon(Icons.mic_rounded, color: AppColors.teal),
            tooltip: tr('음성 메시지', 'Voice message', ja: 'ボイスメッセージ', zh: '语音消息', tw: '語音訊息'),
          ),
      ]),
    );
  }
}

/// 음성 메시지 재생 줄(▶ · 진행 막대 · 길이). 폰에 없으면 누를 때 서버에서 받는다.
class PeopleVoicePlayer extends StatefulWidget {
  const PeopleVoicePlayer({super.key, required this.id, required this.sec, required this.onDark});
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
    _subs.add(_player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _playing = false;
          _progress = 0;
        });
      }
    }));
    _subs.add(_player.onPositionChanged.listen((p) {
      if (!mounted || widget.sec <= 0) return;
      setState(() => _progress = (p.inMilliseconds / (widget.sec * 1000)).clamp(0.0, 1.0));
    }));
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
        toast(context, tr('음성을 불러오지 못했어요', "Couldn't load the voice message", ja: '音声を読み込めませんでした', zh: '无法加载语音', tw: '無法載入語音'));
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
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _loading
            ? SizedBox(width: 30, height: 30, child: Padding(padding: const EdgeInsets.all(5), child: CircularProgressIndicator(strokeWidth: 2.2, color: fg)))
            : Icon(_playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, color: fg, size: 30),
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
      ]),
    );
  }
}
