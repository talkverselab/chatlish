import 'package:flutter/material.dart';

import '../../l10n/tr.dart';
import '../../models/models.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';

/// Compact, *living* in-chat expression ladder — now fed by the real v2 content
/// DB ([LadderRepository]) instead of hand-written mock rungs.
///
/// Sits subtly just above the composer. Shows the top few rungs of one meaning
/// in the learner's target language; the recommended "+1" rung is highlighted,
/// a reading line appears under non-Latin scripts, and delta tags explain why
/// the next rung is a step up. A 반말/존대 toggle appears for ko·ja targets.
class SuggestionPanel extends StatefulWidget {
  const SuggestionPanel({
    super.key,
    required this.open,
    required this.suggestion,
    required this.myTarget,
    required this.onUse,
    required this.onClose,
    required this.onCycle,
    this.registerSupported = false,
    this.register = 'casual',
    this.onToggleRegister,
    this.isLocked,
  });

  final bool open;
  final LadderSuggestion suggestion;
  final String myTarget;
  final bool registerSupported;
  final String register; // 'casual' | 'polite'
  final VoidCallback? onToggleRegister;
  final ValueChanged<LadderRung> onUse;
  final VoidCallback onClose;
  final VoidCallback onCycle;

  /// 티어 게이트 (메모 09 Trigger 4) — true인 룽은 자물쇠로 표시된다.
  /// 탭은 그대로 [onUse]로 전달돼 호출부가 업그레이드 시트를 연다.
  final bool Function(LadderRung)? isLocked;

  @override
  State<SuggestionPanel> createState() => _SuggestionPanelState();
}

class _SuggestionPanelState extends State<SuggestionPanel> with TickerProviderStateMixin {
  late final AnimationController _open = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
    reverseDuration: const Duration(milliseconds: 240),
  );
  late final AnimationController _rows = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void initState() {
    super.initState();
    if (widget.open) {
      _open.forward(from: 0);
      _rows.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant SuggestionPanel old) {
    super.didUpdateWidget(old);
    if (widget.open && !old.open) {
      _open.forward(from: 0);
      _rows.forward(from: 0);
    } else if (!widget.open && old.open) {
      _open.reverse();
    } else if (widget.open &&
        (widget.suggestion.intent != old.suggestion.intent ||
            widget.register != old.register)) {
      // Content (or register) changed while visible → re-stagger the rows.
      _rows.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _open,
      builder: (context, _) {
        if (_open.isDismissed && !widget.open) return const SizedBox.shrink();
        final t = CurvedAnimation(parent: _open, curve: Curves.easeOutCubic).value;
        return ClipRect(
          child: Align(
            heightFactor: t.clamp(0.0, 1.0),
            alignment: Alignment.bottomCenter,
            child: Opacity(opacity: (t * 1.6).clamp(0.0, 1.0), child: _strip(context)),
          ),
        );
      },
    );
  }

  /// Show the top (most aspirational) rungs — at most 3 so the strip stays slim.
  List<LadderRung> get _visibleRungs {
    final r = widget.suggestion.rungs;
    return r.length > 3 ? r.sublist(r.length - 3) : r;
  }

  Widget _strip(BuildContext context) {
    final rungs = _visibleRungs;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, size: 18, color: AppColors.teal),
              const SizedBox(width: 6),
              Text(tr('추천 문장', 'Suggested replies', ja: 'おすすめの文', zh: '推荐句子', tw: '推薦句子',
                      /*L10N*/ x: {'ar': 'جمل مقترحة', 'de': 'Satzvorschläge', 'el': 'Προτεινόμενες προτάσεις', 'es': 'Frases sugeridas', 'fa': 'جمله‌های پیشنهادی', 'fil': 'Mga mungkahing pangungusap', 'fr': 'Phrases suggérées', 'hi': 'सुझाए गए वाक्य', 'hu': 'Javasolt mondatok', 'id': 'Kalimat saran', 'it': 'Frasi suggerite', 'pl': 'Proponowane zdania', 'pt': 'Frases sugeridas', 'ru': 'Предлагаемые фразы', 'th': 'ประโยคแนะนำ', 'tr': 'Önerilen cümleler', 'vi': 'Câu gợi ý', 'kk': 'Ұсынылған сөйлемдер', 'km': 'ប្រយោគណែនាំ', 'lo': 'ປະໂຫຍກແນະນຳ', 'mn': 'Санал болгосон хариулт', 'ms': 'Ayat cadangan', 'my': 'အကြံပြု ဝါကျများ', 'nl': 'Zinsuggesties', 'uz': 'Tavsiya etilgan javoblar'} /*END*/),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.teal, letterSpacing: 0.1)),
              const SizedBox(width: 6),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SizeTransition(sizeFactor: anim, axis: Axis.horizontal, axisAlignment: -1, child: child),
                  ),
                  child: Text(widget.suggestion.intent,
                      key: ValueKey(widget.suggestion.intent),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: AppColors.inkFaint)),
                ),
              ),
              if (widget.registerSupported && widget.onToggleRegister != null) _registerToggle(),
              _tiny(Icons.refresh_rounded, widget.onCycle),
              _tiny(Icons.keyboard_arrow_down_rounded, widget.onClose),
            ],
          ),
          const SizedBox(height: 2),
          for (var i = 0; i < rungs.length; i++) _row(rungs[i], i),
        ],
      ),
    );
  }

  Widget _registerToggle() {
    final polite = widget.register == 'polite';
    return GestureDetector(
      onTap: widget.onToggleRegister,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(right: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.tealSoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(polite ? Icons.workspace_premium_outlined : Icons.tag_faces_outlined,
                size: 14, color: AppColors.tealDeep),
            const SizedBox(width: 3),
            Text(polite ? tr('존대', 'Polite', ja: '丁寧語', zh: '敬语', tw: '敬語') : tr('반말', 'Casual', ja: 'タメ口', zh: '随意', tw: '隨意'),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.tealDeep)),
          ],
        ),
      ),
    );
  }

  Widget _tiny(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(padding: const EdgeInsets.all(5), child: Icon(icon, size: 22, color: AppColors.inkFaint)),
      );

  Widget _row(LadderRung rung, int index) {
    final start = (index * 0.18).clamp(0.0, 0.6);
    final anim = CurvedAnimation(parent: _rows, curve: Interval(start, (start + 0.55).clamp(0.0, 1.0), curve: Curves.easeOutCubic));
    final next = rung.isNext;
    final locked = widget.isLocked?.call(rung) ?? false;
    return AnimatedBuilder(
      animation: anim,
      builder: (context, child) => Opacity(
        opacity: anim.value.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset((1 - anim.value) * 22, (1 - anim.value) * 6), child: child),
      ),
      child: Tappable(
        scale: 0.98,
        onTap: () => widget.onUse(rung),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: next ? AppColors.tealSoft : AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
              border: next ? Border.all(color: AppColors.teal.withValues(alpha: 0.5), width: 1.2) : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(color: rung.color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
                      child: Text(rung.level, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: rung.color)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 240),
                        layoutBuilder: (cur, prev) => Stack(
                            alignment: AlignmentDirectional.centerStart,
                            children: [...prev, if (cur != null) cur]),
                        child: Text(rung.text,
                            key: ValueKey(rung.text),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 17,
                                height: 1.3,
                                fontWeight: FontWeight.w600,
                                color: locked ? AppColors.inkFaint : AppColors.ink,
                                letterSpacing: -0.1)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (locked) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppColors.purpleSoft,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: const Text('chatlish+',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.purple)),
                      ),
                      const SizedBox(width: 5),
                    ],
                    Icon(
                        locked
                            ? Icons.lock_rounded
                            : (next ? Icons.arrow_upward_rounded : Icons.north_east_rounded),
                        size: 20,
                        color: locked
                            ? AppColors.purple
                            : (next ? AppColors.teal : AppColors.inkFaint)),
                  ],
                ),
                // Reading aid (furigana / pinyin / RTGS / romaja) for non-Latin scripts.
                if (rung.reading != null && rung.reading!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 44, top: 3),
                    child: Text(rung.reading!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, height: 1.2, color: AppColors.inkFaint, fontStyle: FontStyle.italic)),
                  ),
                // Delta tags — *why* this rung is a step up (shown on the +1 rung).
                if (next && rung.delta.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 44, top: 5),
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 3,
                      children: [for (final d in rung.delta) _deltaChip(deltaLabel(d))],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _deltaChip(String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
        decoration: BoxDecoration(
          color: AppColors.teal.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(5),
        ),
        child: Text(label,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.tealDeep)),
      );

  @override
  void dispose() {
    _open.dispose();
    _rows.dispose();
    super.dispose();
  }
}
