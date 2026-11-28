import 'package:flutter/material.dart';

import '../../models/models.dart';
import '../../services/flashcard_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/ui_kit.dart';

/// 플래시카드 — 대화에서 자동으로 뽑힌 표현을 뒤집어 보며 복습한다.
/// 위: 오늘 복습(라이트너 due) 카드 한 장씩 / 아래: 전체 목록.
class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen> {
  bool _flipped = false;

  @override
  void initState() {
    super.initState();
    flashcards.addListener(_onChange);
    flashcards.markSeen();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    flashcards.removeListener(_onChange);
    super.dispose();
  }

  void _rate(Flashcard c, bool ok) {
    flashcards.rate(c, ok: ok);
    setState(() => _flipped = false);
  }

  @override
  Widget build(BuildContext context) {
    final due = flashcards.due;
    final all = flashcards.cards;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        titleSpacing: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('플래시카드',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.line),
        ),
      ),
      body: all.isEmpty
          ? _empty()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              children: [
                _stats(due.length, all.length),
                const SizedBox(height: 12),
                if (due.isEmpty) _doneCard() else _reviewCard(due.first),
                const SizedBox(height: 22),
                Text('전체 ${all.length}장',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.inkSoft)),
                const SizedBox(height: 8),
                for (final c in all) _row(c),
              ],
            ),
    );
  }

  Widget _empty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.style_rounded, size: 44, color: AppColors.inkFaint),
              const SizedBox(height: 14),
              const Text('아직 카드가 없어요',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: 6),
              Text('AI 친구와 대화를 마치면 외울 만한 표현이\n자동으로 카드가 돼요.',
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      );

  Widget _stats(int due, int total) => Row(
        children: [
          _stat('오늘 복습', '$due', AppColors.coral),
          const SizedBox(width: 10),
          _stat('전체', '$total', AppColors.teal),
        ],
      );

  Widget _stat(String label, String value, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
              const SizedBox(height: 2),
              Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color)),
            ],
          ),
        ),
      );

  Widget _doneCard() => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(16)),
        child: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppColors.tealDeep),
            SizedBox(width: 10),
            Expanded(
              child: Text('오늘 복습할 카드를 다 봤어요. 대화를 더 하면 새 카드가 생겨요.',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.tealDeep)),
            ),
          ],
        ),
      );

  Widget _reviewCard(Flashcard c) {
    final lang = Language.byCode(c.lang).native;
    return Column(
      children: [
        Tappable(
          scale: 0.985,
          onTap: () => setState(() => _flipped = !_flipped),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 190),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: _flipped ? null : const LinearGradient(colors: AppColors.brandSunset),
              color: _flipped ? AppColors.surface : null,
              borderRadius: BorderRadius.circular(20),
              border: _flipped ? Border.all(color: AppColors.line) : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_flipped ? '뜻 · 용법' : lang,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _flipped ? AppColors.inkSoft : Colors.white70)),
                const SizedBox(height: 10),
                Text(_flipped ? c.back : c.front,
                    style: TextStyle(
                        fontSize: _flipped ? 18 : 22,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                        color: _flipped ? AppColors.ink : Colors.white)),
                if (_flipped && c.note.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(c.note, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.inkSoft)),
                ],
                if (_flipped && c.example.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(c.example,
                      style: const TextStyle(
                          fontSize: 13.5, height: 1.4, fontStyle: FontStyle.italic, color: AppColors.tealDeep)),
                ],
                if (!_flipped) ...[
                  const SizedBox(height: 16),
                  const Text('탭해서 뒤집기', style: TextStyle(fontSize: 11.5, color: Colors.white70)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GhostButton(label: '다시', onTap: () => _rate(c, false)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GradientButton(label: '알아요', onTap: () => _rate(c, true)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _row(Flashcard c) => Dismissible(
        key: ValueKey(c.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => flashcards.remove(c),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 18),
          decoration: BoxDecoration(color: AppColors.danger, borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
        ),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.front,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text(c.back, style: const TextStyle(fontSize: 12.5, color: AppColors.inkSoft)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Tag(text: c.isDue ? '복습' : '상자 ${c.box + 1}', color: c.isDue ? AppColors.coral : AppColors.teal),
            ],
          ),
        ),
      );
}
