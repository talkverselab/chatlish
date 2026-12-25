import 'package:flutter/material.dart';

import '../../l10n/study_strings.dart';
import '../../services/study_api.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';

/// 약점 처방 문제(2026-12-25): 리포트·일기가 짚은 약점 코드로 서버가 코치 단원에서 골라 준 문제를 하나씩.
/// 문제 → (내 답 써 보기) → 정답·이유 보기 → 알았어요 / 다시 볼래요. 채점은 스스로 한다(자유 답 문제가 섞여 있어서).
class DrillScreen extends StatefulWidget {
  const DrillScreen({super.key, required this.lang, required this.level, required this.codes, this.items, this.title});
  final String lang, level;
  final List<String> codes;

  /// 이미 받은 문제(일기 교정 결과에 딸려 온 것)가 있으면 서버에 다시 묻지 않는다.
  final List<Map<String, dynamic>>? items;
  final String? title;

  @override
  State<DrillScreen> createState() => _DrillScreenState();
}

class _DrillScreenState extends State<DrillScreen> {
  List<Map<String, dynamic>>? _items;
  final _ctl = TextEditingController();
  bool _failed = false, _shown = false;
  int _i = 0, _known = 0, _round = 0;

  TextDirection get _dir => const {'ar-eg', 'ar-sa', 'fa', 'he', 'ur'}.contains(widget.lang) ? TextDirection.rtl : TextDirection.ltr;

  @override
  void initState() {
    super.initState();
    if (widget.items != null && widget.items!.isNotEmpty) {
      _items = widget.items;
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _failed = false;
      _items = null;
    });
    try {
      final day = DateTime.now().toIso8601String().substring(0, 10);
      final got = await StudyApi.drill(widget.lang, widget.level, widget.codes, seed: '$day:$_round');
      if (!mounted) return;
      setState(() {
        _items = got;
        _i = 0;
        _known = 0;
        _shown = false;
        _ctl.clear();
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _next(bool known) {
    setState(() {
      if (known) _known++;
      _i++;
      _shown = false;
      _ctl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(widget.title ?? sl('drill_title')),
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18), onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(child: _body()),
    );
  }

  Widget _body() {
    if (_failed) return _message(sl('load_fail'), sl('retry'), _load);
    final items = _items;
    if (items == null) return const Center(child: CircularProgressIndicator());
    if (items.isEmpty) return _message(sl('drill_empty'), sl('close'), () => Navigator.pop(context));
    if (_i >= items.length) return _done(items.length);
    final x = items[_i];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Row(children: [
          for (var k = 0; k < items.length; k++)
            Expanded(
              child: Container(
                height: 5,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(color: k < _i ? AppColors.teal : k == _i ? AppColors.coral : AppColors.line, borderRadius: BorderRadius.circular(3)),
              ),
            ),
        ]),
        const SizedBox(height: 18),
        Text('${x['pt'] ?? ''}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.inkFaint)),
        const SizedBox(height: 10),
        Directionality(
          textDirection: _dir,
          child: Text('${x['q'] ?? ''}', style: const TextStyle(fontSize: 18, height: 1.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
        ),
        const SizedBox(height: 16),
        if (!_shown) ...[
          TextField(
            controller: _ctl,
            minLines: 1,
            maxLines: 4,
            textDirection: _dir,
            autocorrect: false,
            decoration: InputDecoration(
              hintText: sl('your_answer'),
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.line)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColors.line)),
            ),
          ),
          const SizedBox(height: 14),
          GradientButton(
            label: sl('show_answer'),
            onTap: () {
              FocusScope.of(context).unfocus();
              setState(() => _shown = true);
            },
          ),
        ] else ...[
          if (_ctl.text.trim().isNotEmpty) ...[
            Directionality(
              textDirection: _dir,
              child: Text(_ctl.text.trim(), style: const TextStyle(fontSize: 15, height: 1.45, color: AppColors.inkSoft)),
            ),
            const SizedBox(height: 12),
          ],
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(sl('answer'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.tealDeep)),
              const SizedBox(height: 4),
              Directionality(
                textDirection: _dir,
                child: SelectableText('${x['a'] ?? ''}', style: const TextStyle(fontSize: 17, height: 1.5, fontWeight: FontWeight.w700, color: AppColors.ink)),
              ),
              if ('${x['why'] ?? ''}'.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('${x['why']}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppColors.inkSoft)),
              ],
            ]),
          ),
          if ('${x['tip'] ?? ''}'.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('${x['tip']}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 13, height: 1.5, color: AppColors.inkFaint)),
          ],
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: GhostButton(label: sl('again'), onTap: () => _next(false))),
            const SizedBox(width: 10),
            Expanded(child: GradientButton(label: sl('got_it'), onTap: () => _next(true))),
          ]),
        ],
      ],
    );
  }

  Widget _done(int n) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.check_circle_rounded, size: 56, color: AppColors.teal),
        const SizedBox(height: 14),
        Text(sl('drill_done'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink)),
        const SizedBox(height: 6),
        Text(slScore(n, _known), style: const TextStyle(fontSize: 15, color: AppColors.inkSoft)),
        const SizedBox(height: 24),
        if (widget.codes.isNotEmpty) ...[
          GradientButton(
            label: sl('more'),
            onTap: () {
              _round++;
              _load();
            },
          ),
          const SizedBox(height: 10),
        ],
        GhostButton(label: sl('close'), onTap: () => Navigator.pop(context)),
      ]),
    );
  }

  Widget _message(String text, String button, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, height: 1.5, color: AppColors.inkSoft)),
        const SizedBox(height: 18),
        GhostButton(label: button, onTap: onTap),
      ]),
    );
  }
}
