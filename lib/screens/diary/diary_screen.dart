import 'package:flutter/material.dart';

import '../../l10n/study_strings.dart';
import '../../services/study_api.dart';
import '../../state/app_state.dart';
import '../../state/progress_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/two_pane.dart';
import '../../widgets/ui_kit.dart';
import '../drill/drill_screen.dart';
import '../paywall/upgrade_sheet.dart';

/// 외국어 일기(2026-12-25): 글감 고르기 → 배우는 언어로 쓰기 → 교정(고친 글·고친 곳과 이유·잘 쓴 문장·한 단계 올린 문장) → 약점 처방 문제.
/// 일기 글은 서버에 저장하지 않는다 — 지난 일기는 이 폰에만(DiaryStore).
class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  final String _lang = appState.targetLang, _level = appState.level;
  final _ctl = TextEditingController();
  List<Map<String, dynamic>> _prompts = [], _past = [];
  Map<String, dynamic>? _picked, _result;
  bool _writing = false, _busy = false, _loading = true;
  int _round = 0;
  int? _quota;
  String? _note, _sent;

  TextDirection get _dir => const {'ar-eg', 'ar-sa', 'fa', 'he', 'ur'}.contains(_lang) ? TextDirection.rtl : TextDirection.ltr;

  @override
  void initState() {
    super.initState();
    _loadPrompts();
    DiaryStore.list(_lang).then((v) {
      if (mounted) setState(() => _past = v);
    });
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _loadPrompts() async {
    setState(() => _loading = true);
    try {
      final day = DateTime.now().toIso8601String().substring(0, 10);
      final d = await StudyApi.diaryPrompts(_lang, _level, seed: '$day:$_round', done: await DiaryStore.donePrompts(_lang));
      if (!mounted) return;
      setState(() {
        _prompts = [for (final x in (d['prompts'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
        _quota = (d['quota'] as num?)?.toInt();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false); // 글감이 없어도 자유롭게 쓸 수 있다
    }
  }

  Future<void> _submit() async {
    final text = _ctl.text.trim();
    if (text.length < 8) {
      setState(() => _note = sl('diary_short'));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _note = null;
    });
    try {
      final r = await StudyApi.diaryCorrect(_lang, _level, text, prompt: _picked == null ? null : '${_picked!['id']}');
      await DiaryStore.add(_lang, text, r, promptId: _picked == null ? null : '${_picked!['id']}', title: _picked == null ? null : '${_picked!['title']}');
      final past = await DiaryStore.list(_lang);
      if (!mounted) return;
      setState(() {
        _result = r;
        _sent = text;
        _past = past;
        _quota = (r['quota'] as num?)?.toInt() ?? _quota;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      final m = '$e';
      final free = m.contains(' 402');
      setState(() {
        _busy = false;
        _note = free
            ? sl('diary_limit_free')
            : m.contains(' 429')
                ? sl('diary_limit_pro')
                : m.contains(' 422')
                    ? sl('diary_wrong_lang')
                    : m.contains('too long')
                        ? sl('diary_long')
                        : m.contains('too short')
                            ? sl('diary_short')
                            : sl('load_fail');
      });
      if (free && !progress.tier.atLeast(Tier.pro)) showUpgradeSheet(context, trigger: sl('diary_limit_free'));
    }
  }

  void _reset() {
    setState(() {
      _result = null;
      _sent = null;
      _picked = null;
      _writing = false;
      _note = null;
      _ctl.clear();
      _round++;
    });
    _loadPrompts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(sl('diary_title')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () {
            if (_result == null && _writing && !_busy) {
              setState(() => _writing = false);
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      body: SafeArea(
        child: _result != null
            ? _resultView(_result!, _sent ?? '')
            : _writing
                ? _writeView()
                : _pickView(),
      ),
    );
  }

  // ---- 1. 글감 고르기 ----
  Widget _pickView() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(sl('diary_local'), style: const TextStyle(fontSize: 12.5, height: 1.45, color: AppColors.inkFaint)),
        if (_quota != null) ...[
          const SizedBox(height: 4),
          Text(slQuota(_quota!), style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
        ],
        const SizedBox(height: 16),
        Text(sl('diary_pick'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
        const SizedBox(height: 10),
        if (_loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
        for (final p in _prompts)
          Tappable(
            onTap: () => setState(() {
              _picked = p;
              _writing = true;
            }),
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${p['title'] ?? ''}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 4),
                Text('${p['prompt'] ?? ''}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.inkSoft)),
              ]),
            ),
          ),
        if (!_loading && _prompts.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () {
                _round++;
                _loadPrompts();
              },
              child: Text(sl('diary_other')),
            ),
          ),
        const SizedBox(height: 6),
        GhostButton(
          label: sl('diary_free'),
          icon: Icons.edit_rounded,
          onTap: () => setState(() {
            _picked = null;
            _writing = true;
          }),
        ),
        if (_past.isNotEmpty) ...[
          const SizedBox(height: 26),
          Text(sl('diary_past'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 10),
          for (final e in _past)
            Tappable(
              onTap: () => setState(() {
                _result = Map<String, dynamic>.from(e['r'] as Map);
                _sent = '${e['text'] ?? ''}';
              }),
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.line)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_date((e['t'] as num?)?.toInt() ?? 0) + (e['title'] != null ? ' · ${e['title']}' : ''),
                      style: const TextStyle(fontSize: 12, color: AppColors.inkFaint)),
                  const SizedBox(height: 3),
                  Directionality(
                    textDirection: _dir,
                    child: SizedBox(
                      width: double.infinity,
                      child: Text('${e['text'] ?? ''}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.ink)),
                    ),
                  ),
                ]),
              ),
            ),
        ],
      ],
    );
  }

  String _date(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}';
  }

  // ---- 2. 쓰기 ----
  Widget _writeView() {
    final p = _picked;
    final asks = [for (final a in (p?['ask'] as List? ?? const [])) '$a'];
    final pats = [for (final a in (p?['patterns'] as List? ?? const [])) Map<String, dynamic>.from(a as Map)];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        if (p != null) ...[
          Text('${p['title'] ?? ''}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
          const SizedBox(height: 6),
          Text('${p['prompt'] ?? ''}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.inkSoft)),
          for (final a in asks)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('· $a', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.inkSoft)),
            ),
          if (pats.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(sl('diary_patterns'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.tealDeep)),
            for (final u in pats.take(2))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('${u['pt'] ?? ''}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.ink)),
              ),
          ],
          const SizedBox(height: 14),
        ],
        TextField(
          controller: _ctl,
          minLines: 7,
          maxLines: 16,
          maxLength: 2000,
          textDirection: _dir,
          enabled: !_busy,
          decoration: InputDecoration(
            hintText: sl('diary_hint'),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.line)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.line)),
          ),
        ),
        if (_note != null)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(_note!, style: const TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.coralDeep)),
          ),
        const SizedBox(height: 8),
        if (_busy)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 10),
              Text(sl('diary_checking'), style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
            ]),
          )
        else
          GradientButton(label: sl('diary_submit'), onTap: _submit),
      ],
    );
  }

  // ---- 3. 교정 결과 ----
  Widget _resultView(Map<String, dynamic> r, String sent) {
    final edits = [for (final e in (r['edits'] as List? ?? const [])) Map<String, dynamic>.from(e as Map)];
    final good = [for (final e in (r['good'] as List? ?? const [])) Map<String, dynamic>.from(e as Map)];
    final up = r['upgrade'] is Map ? Map<String, dynamic>.from(r['upgrade'] as Map) : null;
    final drill = [for (final e in (r['drill'] as List? ?? const [])) Map<String, dynamic>.from(e as Map)];
    final codes = [for (final c in (r['codes'] as List? ?? const [])) '$c'];
    Widget target(String s, {TextStyle? style}) => Directionality(
          textDirection: _dir,
          child: SizedBox(width: double.infinity, child: SelectableText(s, style: style ?? const TextStyle(fontSize: 15.5, height: 1.55, color: AppColors.ink))),
        );
    Widget head(String s) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(s, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink)),
        );
    BoxDecoration box([Color? c]) => BoxDecoration(color: c ?? AppColors.surface, borderRadius: BorderRadius.circular(16), border: c == null ? Border.all(color: AppColors.line) : null);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        if ('${r['summary'] ?? ''}'.isNotEmpty) Text('${r['summary']}', style: const TextStyle(fontSize: 14.5, height: 1.55, color: AppColors.ink)),
        head(sl('diary_fixed')),
        Container(padding: const EdgeInsets.all(14), decoration: box(), child: target('${r['fixed'] ?? sent}')),
        head(edits.isEmpty ? sl('diary_edits') : slEdits(edits.length)),
        if (edits.isEmpty) Text(sl('diary_no_edits'), style: const TextStyle(fontSize: 14, color: AppColors.inkSoft)),
        for (final e in edits)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: box(),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              target('${e['orig'] ?? ''}', style: const TextStyle(fontSize: 14, height: 1.45, color: AppColors.inkFaint, decoration: TextDecoration.lineThrough)),
              const SizedBox(height: 4),
              target('${e['fixed'] ?? ''}', style: const TextStyle(fontSize: 15.5, height: 1.45, fontWeight: FontWeight.w700, color: AppColors.ink)),
              if ('${e['why'] ?? ''}'.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('${e['why']}', style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.inkSoft)),
              ],
            ]),
          ),
        if (good.isNotEmpty) head(sl('diary_good')),
        for (final g in good)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: box(AppColors.tealSoft),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              target('${g['quote'] ?? ''}', style: const TextStyle(fontSize: 15, height: 1.45, fontWeight: FontWeight.w600, color: AppColors.ink)),
              if ('${g['note'] ?? ''}'.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text('${g['note']}', style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.inkSoft)),
              ],
            ]),
          ),
        if (up != null && '${up['better'] ?? ''}'.isNotEmpty) ...[
          head(sl('diary_upgrade')),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: box(AppColors.coralSoft),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              target('${up['orig'] ?? ''}', style: const TextStyle(fontSize: 14, height: 1.45, color: AppColors.inkSoft)),
              const SizedBox(height: 4),
              target('${up['better']}', style: const TextStyle(fontSize: 15.5, height: 1.45, fontWeight: FontWeight.w700, color: AppColors.ink)),
              if ('${up['note'] ?? ''}'.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text('${up['note']}', style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.inkSoft)),
              ],
            ]),
          ),
        ],
        const SizedBox(height: 22),
        if (drill.isNotEmpty || codes.isNotEmpty) ...[
          GradientButton(
            label: sl('drill_card'),
            icon: Icons.fitness_center_rounded,
            onTap: () => openScreen(context, (_) => DrillScreen(lang: _lang, level: _level, codes: codes, items: drill.isEmpty ? null : drill)),
          ),
          const SizedBox(height: 10),
        ],
        GhostButton(label: sl('diary_again'), onTap: _reset),
      ],
    );
  }
}
