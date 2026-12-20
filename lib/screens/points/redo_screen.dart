import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../l10n/tr.dart';
import '../../services/chatlish_api.dart';
import '../../services/points_service.dart';
import '../../services/pron_service.dart';
import '../../services/report_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';
import 'points_strings.dart';

/// 다시 해 보기(2026-12-20): 리포트가 고쳐 준 문장을 하나씩 — 보고·듣고 → 가리고 → 떠올려 쓰거나 말한다.
/// 다 하면 서버에 적립을 청한다(하루 한 번 20P). 문장 비교는 폰에서 하고 서버가 한 번 더 본다.
class RedoScreen extends StatefulWidget {
  const RedoScreen({super.key, required this.report, required this.lang});
  final ConversationReport report;
  final String lang;

  @override
  State<RedoScreen> createState() => _RedoScreenState();
}

class _RedoScreenState extends State<RedoScreen> {
  late final List<RedoItem> _items = PointsService.redoItems(widget.report);
  final _ctl = TextEditingController();
  final _rec = AudioRecorder();
  final List<(String, String)> _pairs = [];
  int _i = 0;
  bool _hidden = false; // 문장을 가리고 떠올리는 중
  bool? _ok; // 방금 확인한 결과
  bool _recording = false, _busy = false, _finished = false;
  int _earned = 0;
  String? _note;
  Timer? _timer;
  int _sec = 0;

  RedoItem get _it => _items[_i];
  TextDirection get _dir => const {'ar', 'fa', 'he', 'ur'}.contains(widget.lang) ? TextDirection.rtl : TextDirection.ltr;

  @override
  void dispose() {
    _timer?.cancel();
    _ctl.dispose();
    _rec.dispose();
    pron.stop();
    super.dispose();
  }

  void _check([String? said]) {
    final text = (said ?? _ctl.text).trim();
    if (text.isEmpty) return;
    final ok = PointsService.similar(_it.better, text) >= PointsService.passAt;
    FocusScope.of(context).unfocus();
    setState(() {
      _ok = ok;
      _note = null;
      if (said != null) _ctl.text = said;
      if (ok) {
        _pairs.add((_it.better, text));
        _hidden = false;
      }
    });
  }

  Future<void> _next() async {
    if (_i + 1 < _items.length) {
      setState(() {
        _i++;
        _hidden = false;
        _ok = null;
        _note = null;
        _ctl.clear();
      });
      return;
    }
    setState(() => _busy = true);
    final got = await points.finishRedo(widget.report, _pairs);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _finished = true;
      _earned = got;
    });
  }

  Future<void> _mic() async {
    if (_busy) return;
    if (_recording) return _stop();
    try {
      if (!await _rec.hasPermission()) {
        setState(() => _note = PT.micPerm());
        return;
      }
      await pron.stop();
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/redo_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _rec.start(const RecordConfig(encoder: AudioEncoder.aacLc, sampleRate: 16000, numChannels: 1, bitRate: 32000), path: path);
      if (!mounted) return;
      setState(() {
        _recording = true;
        _sec = 0;
        _note = null;
        _ok = null;
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || !_recording) return;
        setState(() => _sec++);
        if (_sec >= 20) _stop();
      });
    } catch (_) {
      if (mounted) setState(() => _note = PT.micFail());
    }
  }

  Future<void> _stop() async {
    if (!_recording) return;
    _timer?.cancel();
    String? path;
    try {
      path = await _rec.stop();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _recording = false;
      _busy = true;
    });
    var heard = '';
    try {
      final bytes = await File(path!).readAsBytes();
      final r = await ChatlishApi.post(
        '/transcribe',
        {'audio': base64Encode(bytes), 'targetLang': widget.lang, 'nativeLang': appState.nativeLang, 'level': appState.level, 'prev': ''},
        timeout: const Duration(seconds: 45),
      );
      final o = ((r['original'] as String?) ?? '').trim();
      final t = ((r['text'] as String?) ?? '').trim();
      heard = o.isNotEmpty && o != t ? '' : t; // 모국어로 말해 서버가 옮겨 준 것은 쓰지 않는다
    } catch (_) {}
    try {
      if (path != null) File(path).deleteSync();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _busy = false);
    if (heard.isEmpty) {
      setState(() => _note = PT.micFail());
    } else {
      _check(heard);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(PT.redo(), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
        actions: [
          if (!_finished)
            Center(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 18),
                child: Text('${_i + 1} / ${_items.length}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _items.isEmpty
            ? const SizedBox.shrink()
            : _finished
                ? _doneView()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (_i + (_ok == true ? 1 : 0)) / _items.length,
                          minHeight: 6,
                          backgroundColor: AppColors.line,
                          valueColor: const AlwaysStoppedAnimation(AppColors.teal),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _fromCard(),
                      const SizedBox(height: 12),
                      _betterCard(),
                      const SizedBox(height: 16),
                      if (!_hidden && _ok != true)
                        GradientButton(key: const ValueKey('redo_hide'), label: PT.hideAndTry(), icon: Icons.visibility_off_outlined, onTap: () => setState(() {
                              _hidden = true;
                              _ok = null;
                              _note = null;
                              _ctl.clear();
                            })),
                      if (_hidden) ..._tryArea(),
                      if (_ok == true) ...[
                        Row(children: [
                          const Icon(Icons.check_circle_rounded, color: AppColors.tealDeep, size: 20),
                          const SizedBox(width: 8),
                          Text(PT.right(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.tealDeep)),
                        ]),
                        const SizedBox(height: 14),
                        GradientButton(
                          key: const ValueKey('redo_next'),
                          label: _i + 1 < _items.length ? PT.next() : PT.finish(),
                          enabled: !_busy,
                          onTap: _busy ? null : _next,
                        ),
                      ],
                    ],
                  ),
      ),
    );
  }

  BoxDecoration get _box => BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line));

  Widget _fromCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: _box,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_it.wanted ? PT.meant() : PT.mine(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.inkFaint)),
          const SizedBox(height: 6),
          Text(_it.from,
              style: TextStyle(fontSize: 15, height: 1.45, color: AppColors.inkSoft, decoration: _it.wanted ? null : TextDecoration.lineThrough)),
          if (_it.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(_it.note, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.ink)),
          ],
        ]),
      );

  Widget _betterCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(PT.better(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.tealDeep))),
            if (!_hidden)
              Tappable(
                onTap: () => pron.speak(_it.better, widget.lang),
                child: const Padding(padding: EdgeInsets.all(4), child: Icon(Icons.volume_up_rounded, size: 22, color: AppColors.tealDeep)),
              ),
          ]),
          const SizedBox(height: 6),
          _hidden
              ? Text('• • • • • •', style: TextStyle(fontSize: 18, letterSpacing: 3, color: AppColors.tealDeep.withValues(alpha: 0.5)))
              : Text(_it.better, textDirection: _dir, style: const TextStyle(fontSize: 18, height: 1.4, fontWeight: FontWeight.w700, color: AppColors.ink)),
        ]),
      );

  List<Widget> _tryArea() => [
        Text(PT.hint(), style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
        const SizedBox(height: 10),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: TextField(
              key: const ValueKey('redo_input'),
              controller: _ctl,
              textDirection: _dir,
              minLines: 1,
              maxLines: 4,
              autocorrect: false,
              enableSuggestions: false,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _check(),
              style: const TextStyle(fontSize: 16, height: 1.4, color: AppColors.ink),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.line)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.line)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Tappable(
            onTap: _mic,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(shape: BoxShape.circle, color: _recording ? AppColors.coral : AppColors.teal),
              child: _busy
                  ? const Padding(padding: EdgeInsets.all(14), child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                  : Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 24),
            ),
          ),
        ]),
        if (_recording) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${_sec}s', style: const TextStyle(fontSize: 12, color: AppColors.coralDeep))),
        if (_ok == false || _note != null) ...[
          const SizedBox(height: 10),
          Text(_note ?? PT.close(), style: const TextStyle(fontSize: 13, height: 1.45, color: AppColors.coralDeep)),
        ],
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: GhostButton(key: const ValueKey('redo_peek'), label: PT.peek(), height: 50, onTap: () => setState(() => _hidden = false))),
          const SizedBox(width: 10),
          Expanded(child: GradientButton(key: const ValueKey('redo_check'), label: PT.check(), height: 50, onTap: _check)),
        ]),
      ];

  Widget _doneView() => Padding(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [AppColors.teal, AppColors.coral], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 46),
          ),
          const SizedBox(height: 22),
          Text(PT.allDone(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 10),
          Text(_earned > 0 ? PT.earned(_earned) : PT.already(),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: _earned > 0 ? 17 : 14, height: 1.45, fontWeight: _earned > 0 ? FontWeight.w800 : FontWeight.w500, color: _earned > 0 ? AppColors.coralDeep : AppColors.inkSoft)),
          if (points.loaded) ...[
            const SizedBox(height: 6),
            Text('${PT.balance()} ${PT.p(points.balance)}', style: const TextStyle(fontSize: 13, color: AppColors.inkSoft)),
          ],
          const SizedBox(height: 28),
          GradientButton(key: const ValueKey('redo_close'), label: tr('확인', 'OK', ja: 'OK', zh: '好的', tw: '好的'), onTap: () => Navigator.pop(context)),
        ]),
      );
}
