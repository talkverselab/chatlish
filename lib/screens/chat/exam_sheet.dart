import 'package:flutter/material.dart';

import '../../data/testprep_repository.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';

/// What the user picked inside the sheet — either "jump the ladder to this
/// meaning" (linked key expression) or "put this expression in my composer".
class ExamSheetResult {
  final int? meaningId;
  final String? insertText;
  const ExamSheetResult.ladder(int this.meaningId) : insertText = null;
  const ExamSheetResult.insert(String this.insertText) : meaningId = null;
}

/// 모범답안 비교 시트 — 시험모드에서 답변을 보낸 뒤 올라오는 바텀시트.
///
/// 레벨(밴드) 탭으로 모델답안을 오가고, TOEIC은 답안 설계(structure)·만능
/// 템플릿, OPIc은 "왜 이 레벨인가"(rationale 5축)를 함께 보여준다.
/// key_expressions 중 사다리에 링크된 것(meaning_id)은 탭하면 챗방 사다리로
/// 점프, 미링크는 입력창에 채워 바로 써보게 한다.
class ExamSheet extends StatefulWidget {
  const ExamSheet({
    super.key,
    required this.item,
    required this.answers,
    required this.templates,
    required this.targetLang,
    required this.nativeLang,
    required this.userLevel,
  });

  final ExamItem item;
  final List<ExamAnswer> answers;
  final List<ExamTemplate> templates;
  final String targetLang;
  final String nativeLang;
  final String userLevel; // A1/A2/B1/B2

  @override
  State<ExamSheet> createState() => _ExamSheetState();
}

class _ExamSheetState extends State<ExamSheet> {
  late String _band = _recommendedBand();
  bool _showNative = false;
  bool _showWhy = false;

  bool get _isToeic => widget.item.exam == 'TOEIC_S';

  /// Ladder philosophy: open on the band one step above the user (N+1).
  String _recommendedBand() {
    final bands = widget.answers.map((a) => a.targetBand).toSet();
    final want = _isToeic
        ? switch (widget.userLevel) { 'A1' || 'A2' => '중급', _ => '고급' }
        : switch (widget.userLevel) {
            'A1' => '초급',
            'A2' => '중급',
            'B1' => '고급',
            _ => '고급',
          };
    if (bands.contains(want)) return want;
    return widget.answers.isEmpty ? '중급' : widget.answers.first.targetBand;
  }

  ExamAnswer? get _answer {
    for (final a in widget.answers) {
      if (a.targetBand == _band) return a;
    }
    return widget.answers.isEmpty ? null : widget.answers.first;
  }

  @override
  Widget build(BuildContext context) {
    final a = _answer;
    return Container(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.82),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.line,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              // 하단 28 + 아이폰 홈 인디케이터 safe area (갤럭시는 0).
              padding: EdgeInsets.fromLTRB(
                  20, 14, 20, 28 + MediaQuery.of(context).padding.bottom),
              children: [
                _header(),
                const SizedBox(height: 14),
                _bandTabs(),
                if (a != null) ...[
                  const SizedBox(height: 14),
                  _answerCard(a),
                  if (a.keyExpressions.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _sectionTitle('핵심 표현', sub: '초록 칩은 표현 사다리로 이어져요'),
                    const SizedBox(height: 8),
                    _expressionWrap(a.keyExpressions),
                  ],
                  if (_isToeic && widget.templates.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    _sectionTitle('만능 템플릿', sub: '막힐 때 그대로 가져다 쓰는 뼈대'),
                    const SizedBox(height: 8),
                    for (final t in widget.templates.take(3)) _templateRow(t),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Tag(
              text: _isToeic ? 'TOEIC S · ${widget.item.part}' : 'OPIc',
              color: AppColors.coral,
              filled: true,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.item.topicKo.isNotEmpty ? widget.item.topicKo : widget.item.topic,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          widget.item.promptIn(widget.targetLang),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, height: 1.45, color: AppColors.inkSoft),
        ),
      ],
    );
  }

  Widget _bandTabs() {
    return Row(
      children: [
        for (final a in widget.answers) ...[
          Expanded(
            child: Tappable(
              onTap: () => setState(() {
                _band = a.targetBand;
                _showNative = false;
                _showWhy = false;
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 9),
                margin: EdgeInsets.only(right: a == widget.answers.last ? 0 : 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _band == a.targetBand ? AppColors.teal : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      a.targetBand,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: _band == a.targetBand ? Colors.white : AppColors.inkSoft,
                      ),
                    ),
                    Text(
                      [a.bandActfl, a.bandCefr].where((s) => s.isNotEmpty).join(' · '),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: _band == a.targetBand
                            ? Colors.white70
                            : AppColors.inkFaint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _answerCard(ExamAnswer a) {
    final native = a.text[widget.nativeLang];
    final hasNative = native != null && native.isNotEmpty && widget.nativeLang != widget.targetLang;
    final why = _isToeic ? a.structure : a.rationale;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            a.textIn(widget.targetLang),
            style: const TextStyle(
                fontSize: 13.5, height: 1.55, fontWeight: FontWeight.w500, color: AppColors.ink),
          ),
          if (_showNative && hasNative) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.tealSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                native,
                style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.tealDeep),
              ),
            ),
          ],
          if (_showWhy && why.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final e in why.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 76,
                      child: Text(
                        _whyLabel(e.key),
                        style: const TextStyle(
                            fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.inkFaint),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        e.value,
                        style: const TextStyle(fontSize: 11, height: 1.45, color: AppColors.inkSoft),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              if (hasNative)
                _miniToggle(
                  _showNative ? '번역 숨기기' : '번역 보기',
                  Icons.translate_rounded,
                  () => setState(() => _showNative = !_showNative),
                ),
              if (hasNative && why.isNotEmpty) const SizedBox(width: 12),
              if (why.isNotEmpty)
                _miniToggle(
                  _showWhy
                      ? '접기'
                      : (_isToeic ? '답안 설계 보기' : '왜 이 레벨인가'),
                  Icons.account_tree_outlined,
                  () => setState(() => _showWhy = !_showWhy),
                ),
              const Spacer(),
              if (a.verified)
                const Row(
                  children: [
                    Icon(Icons.verified_rounded, size: 12, color: AppColors.teal),
                    SizedBox(width: 3),
                    Text('검수됨',
                        style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.teal)),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  String _whyLabel(String key) => switch (key) {
        'position' => '입장',
        'reason1' => '이유 1',
        'reason2' => '이유 2',
        'example' => '예시',
        'conclusion' => '결론',
        'text_type' => '텍스트 유형',
        'functions' => '언어 기능',
        'context' => '맥락',
        'accuracy' => '정확성',
        'discourse' => '담화',
        _ => key,
      };

  Widget _miniToggle(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Icon(icon, size: 12, color: AppColors.teal),
          const SizedBox(width: 3),
          Text(label,
              style: const TextStyle(
                  fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.teal)),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, {String? sub}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(title,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.ink)),
        if (sub != null) ...[
          const SizedBox(width: 8),
          Expanded(
            child: Text(sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, color: AppColors.inkFaint)),
          ),
        ],
      ],
    );
  }

  Widget _expressionWrap(List<ExamKeyExpression> exprs) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in exprs)
          Tappable(
            onTap: () => Navigator.of(context).pop(
              e.linked
                  ? ExamSheetResult.ladder(e.meaningId!)
                  : ExamSheetResult.insert(e.en),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: e.linked ? AppColors.tealSoft : AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: e.linked ? AppColors.teal.withValues(alpha: 0.45) : AppColors.line,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (e.linked) ...[
                    const Icon(Icons.stairs_rounded, size: 12, color: AppColors.tealDeep),
                    const SizedBox(width: 4),
                  ],
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 230),
                    child: Text(
                      e.en,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: e.linked ? AppColors.tealDeep : AppColors.inkSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _templateRow(ExamTemplate t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.name,
                style: const TextStyle(
                    fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
            const SizedBox(height: 3),
            Text(t.pattern,
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.ink)),
          ],
        ),
      ),
    );
  }
}
