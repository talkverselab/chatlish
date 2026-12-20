import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../services/points_service.dart';
import '../points/points_strings.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../l10n/pron_strings.dart';
import '../../services/chatlish_api.dart';
import '../../services/flashcard_service.dart';
import '../../services/pron_service.dart';
import '../../state/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/pron_thumbs.dart';
import '../../widgets/ui_kit.dart';

/// 발음 연습(2026-12-12 사용자 "발음 메뉴도 이제 추가"). 문장을 듣고(폰 내장 음성) 따라 말하면
/// 서버 받아쓰기(/api/transcribe)가 준 발음 점수(엄지 네 단계)와 들린 말을 보여 주고,
/// 문장의 낱말 가운데 들리지 않은 것을 빨갛게 표시한다. 점수는 받아쓰기 확신도 어림값(음소 채점 아님).
/// 문장 = 내 문장(발음 연습 목록·플래시카드) + 연습 문장(그 언어 AI 친구들의 첫인사) + 직접 입력.
class PronScreen extends StatefulWidget {
  const PronScreen({super.key, this.initial});
  final String? initial;

  @override
  State<PronScreen> createState() => _PronScreenState();
}

class _PronScreenState extends State<PronScreen> {
  static const _maxSec = 15;
  static const _testFile = String.fromEnvironment('PRON_TEST_FILE');
  final _rec = AudioRecorder();
  final String _lang = appState.targetLang;
  late final List<String> _mine = _mineList();
  List<String> _starters = const [];
  late String _text = widget.initial ?? (_mine.isNotEmpty ? _mine.first : '');

  bool _recording = false;
  bool _busy = false;
  int _sec = 0;
  Timer? _timer;
  String? _path;
  int _score = 0; // 0 = 아직 없음
  String _heard = '';
  String? _error;

  List<String> _mineList() {
    final out = <String>[];
    for (final p in pron.forLang(_lang)) {
      if (!out.contains(p.text)) out.add(p.text);
    }
    for (final c in flashcards.cards.where((c) => c.lang == _lang)) {
      final t = (c.example.trim().isNotEmpty ? c.example : c.front).trim();
      if (t.isNotEmpty && !out.contains(t)) out.add(t);
    }
    return out.take(40).toList();
  }

  /// 연습 문장 = assets/data/pron_starters.json(언어마다 A1~B2 각 10문장, tools/pron_starters/build.py 가 만든 것).
  /// 학습자 수준 것을 먼저, 그다음 한 단계 아래·위.
  Future<void> _loadStarters() async {
    try {
      final all = jsonDecode(await rootBundle.loadString('assets/data/pron_starters.json')) as Map<String, dynamic>;
      final m = (all[_lang] ?? all[_lang.split('-').first]) as Map<String, dynamic>?;
      if (m == null) return;
      const order = ['A1', 'A2', 'B1', 'B2'];
      final at = order.indexOf(appState.level).clamp(0, 3);
      final out = <String>[];
      for (final k in [at, at - 1, at + 1]) {
        if (k < 0 || k > 3) continue;
        out.addAll([for (final x in (m[order[k]] as List? ?? const [])) '$x']);
      }
      if (!mounted) return;
      setState(() {
        _starters = out;
        if (_text.isEmpty && out.isNotEmpty) _text = out.first;
      });
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _loadStarters();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _rec.dispose();
    super.dispose();
  }

  void _pick(String t) {
    if (_recording || _busy) return;
    setState(() {
      _text = t;
      _score = 0;
      _heard = '';
      _error = null;
    });
  }

  void _next() {
    final all = [..._mine, ..._starters];
    if (all.isEmpty) return;
    final i = all.indexOf(_text);
    _pick(all[(i + 1) % all.length]);
  }

  Future<void> _toggle() async {
    if (_busy || _text.isEmpty) return;
    if (_recording) return _finish();
    if (_testFile.isNotEmpty) {
      // 화면 시험용(시뮬레이터에 마이크가 없다): 녹음 대신 준비된 파일을 보낸다.
      setState(() {
        _recording = true;
        _path = _testFile;
        _error = null;
        _score = 0;
        _heard = '';
      });
      return _finish();
    }
    try {
      if (!await _rec.hasPermission()) {
        setState(() => _error = pl('mic_perm'));
        return;
      }
      await pron.stop();
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/pron_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _rec.start(const RecordConfig(encoder: AudioEncoder.aacLc, sampleRate: 16000, numChannels: 1, bitRate: 32000), path: path);
      if (!mounted) return;
      setState(() {
        _recording = true;
        _sec = 0;
        _path = path;
        _error = null;
        _score = 0;
        _heard = '';
      });
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted || !_recording) return;
        setState(() => _sec++);
        if (_sec >= _maxSec) _finish();
      });
    } catch (_) {
      if (mounted) setState(() => _error = pl('failed'));
    }
  }

  Future<void> _finish() async {
    if (!_recording) return;
    _timer?.cancel();
    String? path;
    try {
      path = _testFile.isNotEmpty ? _testFile : await _rec.stop();
    } catch (_) {}
    path ??= _path;
    if (!mounted) return;
    setState(() {
      _recording = false;
      _busy = true;
    });
    var heard = '';
    var score = 0;
    var wrongLang = false;
    try {
      final bytes = await File(path!).readAsBytes();
      final r = await ChatlishApi.post(
        '/transcribe',
        {'audio': base64Encode(bytes), 'targetLang': _lang, 'nativeLang': appState.nativeLang, 'level': appState.level, 'prev': ''},
        timeout: const Duration(seconds: 45),
      );
      heard = ((r['text'] as String?) ?? '').trim();
      score = (r['pron'] as num?)?.toInt() ?? 0;
      final o = ((r['original'] as String?) ?? '').trim();
      wrongLang = o.isNotEmpty && o != heard; // 모국어로 말해 서버가 옮겨 준 경우
    } catch (_) {}
    try {
      if (path != null && _testFile.isEmpty) File(path).deleteSync();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (wrongLang) {
        _error = pl('wrong_lang');
      } else if (heard.isEmpty || score == 0) {
        _error = pl('failed');
      } else {
        // 문장과 들린 말이 많이 다르면 점수를 낮춘다(다른 문장을 또렷하게 말한 경우).
        final miss = _missing(_text, heard);
        final total = _tokens(_text).length;
        final ratio = total == 0 ? 0.0 : miss.length / total;
        if (ratio > 0.5 && score > 2) score = 2;
        if (ratio > 0.2 && score > 3) score = 3;
        _score = score;
        _heard = heard;
      }
    });
    if (_score > 0) {
      pron.add(PronItem(_lang, _text, heard, _score, DateTime.now().millisecondsSinceEpoch));
      // 포인트: 오늘 엄지 위(4점 이상) 3문장(하루 한 번).
      if (_score >= 4) {
        points.pronGood().then((got) {
          if (got > 0 && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(PT.earned(got)), duration: const Duration(seconds: 2)));
        });
      }
    }
  }

  static final _punct = RegExp(r'''[\s.,!?;:"'“”‘’()\[\]{}…—\-–~·。、，！？；：「」『』（）《》؟،।]+''');

  bool get _spaceless => const {'ja', 'zh', 'zh-tw', 'tw', 'th', 'yue', 'lo', 'km', 'my'}.contains(_lang);

  List<String> _tokens(String s) => _spaceless
      ? s.replaceAll(_punct, '').runes.map(String.fromCharCode).toList()
      : s.toLowerCase().split(_punct).where((w) => w.isNotEmpty).toList();

  /// 문장의 낱말 가운데 들린 말에 (순서대로) 나오지 않은 것의 자리 번호 — 최장 공통 부분열.
  Set<int> _missing(String target, String heard) {
    final a = _tokens(target), b = _tokens(heard);
    final dp = List.generate(a.length + 1, (_) => List.filled(b.length + 1, 0));
    for (var i = a.length - 1; i >= 0; i--) {
      for (var j = b.length - 1; j >= 0; j--) {
        dp[i][j] = a[i] == b[j] ? dp[i + 1][j + 1] + 1 : (dp[i + 1][j] > dp[i][j + 1] ? dp[i + 1][j] : dp[i][j + 1]);
      }
    }
    final miss = <int>{};
    var i = 0, j = 0;
    while (i < a.length) {
      if (j < b.length && a[i] == b[j]) {
        i++;
        j++;
      } else if (j < b.length && dp[i][j + 1] >= dp[i + 1][j]) {
        j++;
      } else {
        miss.add(i++);
      }
    }
    return miss;
  }

  /// 문장을 그리되 들리지 않은 낱말은 빨갛게.
  Widget _sentence() {
    const base = TextStyle(fontSize: 24, height: 1.4, fontWeight: FontWeight.w700, color: AppColors.ink);
    if (_score == 0) return Text(_text, textAlign: TextAlign.center, textDirection: _dir, style: base);
    final miss = _missing(_text, _heard);
    final spans = <TextSpan>[];
    var k = 0;
    if (_spaceless) {
      for (final r in _text.runes) {
        final ch = String.fromCharCode(r);
        if (_punct.hasMatch(ch)) {
          spans.add(TextSpan(text: ch));
        } else {
          spans.add(TextSpan(text: ch, style: miss.contains(k) ? const TextStyle(color: AppColors.coral) : null));
          k++;
        }
      }
    } else {
      for (final m in RegExp(r'\S+|\s+').allMatches(_text)) {
        final w = m.group(0)!;
        if (w.trim().isEmpty || w.toLowerCase().split(_punct).where((x) => x.isNotEmpty).isEmpty) {
          spans.add(TextSpan(text: w));
          continue;
        }
        // 한 덩어리에 낱말이 여럿(don't → don, t)이면 하나라도 빠졌을 때 빨갛게.
        final n = w.toLowerCase().split(_punct).where((x) => x.isNotEmpty).length;
        var red = false;
        for (var q = 0; q < n; q++) {
          if (miss.contains(k + q)) red = true;
        }
        k += n;
        spans.add(TextSpan(text: w, style: red ? const TextStyle(color: AppColors.coral) : null));
      }
    }
    return Text.rich(TextSpan(children: spans, style: base), textAlign: TextAlign.center, textDirection: _dir);
  }

  TextDirection get _dir => const {'ar', 'ar-eg', 'ar-sa', 'fa', 'he', 'ur'}.contains(_lang) ? TextDirection.rtl : TextDirection.ltr;

  Future<void> _typeOwn() async {
    final c = TextEditingController();
    final t = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(pl('own')),
        content: TextField(controller: c, autofocus: true, maxLines: 3, minLines: 1, decoration: InputDecoration(hintText: pl('own_hint'))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(pl('start'))),
        ],
      ),
    );
    if (t != null && t.isNotEmpty) _pick(t);
  }

  @override
  Widget build(BuildContext context) {
    final miss = _score > 0 ? _missing(_text, _heard) : const <int>{};
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        title: Text(pl('title'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
        actions: [
          IconButton(key: const Key('pron_own'), tooltip: pl('own'), onPressed: _typeOwn, icon: const Icon(Icons.edit_rounded, color: AppColors.ink)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(24), boxShadow: AppColors.softShadow),
            child: Column(children: [
              if (_text.isEmpty)
                Text(pl('own_hint'), style: const TextStyle(fontSize: 16, color: AppColors.inkSoft))
              else
                _sentence(),
              const SizedBox(height: 18),
              Tappable(
                key: const Key('pron_listen'),
                onTap: () => pron.speak(_text, _lang),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                  decoration: BoxDecoration(color: AppColors.teal.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.volume_up_rounded, size: 20, color: AppColors.teal),
                    const SizedBox(width: 6),
                    Text(pl('listen'), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.teal)),
                  ]),
                ),
              ),
              const SizedBox(height: 26),
              Tappable(
                key: const Key('pron_mic'),
                onTap: _toggle,
                child: Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: _recording ? AppColors.brandSunset : const [AppColors.teal, AppColors.coral], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    boxShadow: [BoxShadow(color: AppColors.coral.withValues(alpha: _recording ? 0.45 : 0.25), blurRadius: _recording ? 26 : 14)],
                  ),
                  child: _busy
                      ? const Padding(padding: EdgeInsets.all(30), child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
                      : Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded, color: Colors.white, size: 44),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _busy ? pl('checking') : (_recording ? '${pl('tap_stop')} · ${_sec}s' : pl('tap_speak')),
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
              ),
              if (_error != null) ...[
                const SizedBox(height: 14),
                Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppColors.coral, fontWeight: FontWeight.w700)),
              ],
              if (_score > 0) ...[
                const SizedBox(height: 20),
                const Divider(height: 1, color: AppColors.line),
                const SizedBox(height: 16),
                PronThumbs(_score, size: 26),
                const SizedBox(height: 12),
                Text(pl('heard'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.inkFaint)),
                const SizedBox(height: 4),
                Text(_heard, textAlign: TextAlign.center, textDirection: _dir, style: const TextStyle(fontSize: 16, height: 1.4, color: AppColors.inkSoft)),
                const SizedBox(height: 10),
                Text(miss.isEmpty ? pl('all_good') : pl('red_tip'),
                    textAlign: TextAlign.center, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: miss.isEmpty ? AppColors.teal : AppColors.coral)),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: OutlinedButton(onPressed: _toggle, child: Text(pl('retry')))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('pron_next'),
                      style: FilledButton.styleFrom(backgroundColor: AppColors.teal),
                      onPressed: _next,
                      child: Text(pl('next')),
                    ),
                  ),
                ]),
              ],
            ]),
          ),
          if (_mine.isNotEmpty) ..._section(pl('mine'), _mine),
          if (_starters.isNotEmpty) ..._section(pl('starters'), _starters),
        ],
      ),
    );
  }

  List<Widget> _section(String title, List<String> items) => [
        const SizedBox(height: 24),
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
        const SizedBox(height: 8),
        for (final t in items)
          Tappable(
            scale: 0.98,
            onTap: () => _pick(t),
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: t == _text ? AppColors.teal.withValues(alpha: 0.08) : AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: t == _text ? AppColors.teal : AppColors.line, width: 1.2),
              ),
              child: Text(t, textDirection: _dir, style: const TextStyle(fontSize: 15, height: 1.35, color: AppColors.ink)),
            ),
          ),
      ];
}
