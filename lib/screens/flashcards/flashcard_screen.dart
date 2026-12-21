import 'package:flutter/material.dart';

import '../../services/points_service.dart';
import '../points/points_strings.dart';

import '../../l10n/tr.dart';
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
    // 포인트: 오늘 복습할 카드를 다 넘겼다(하루 한 번).
    if (flashcards.due.isEmpty) {
      points.earn('cards', {'n': 1}).then((got) {
        if (got > 0 && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(PT.earned(got)), duration: const Duration(seconds: 2)));
      });
    }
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
        title: Text(tr('플래시카드', 'Flashcards', ja: 'フラッシュカード', zh: '闪卡', tw: '單字卡'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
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
                Text(tr('전체 ${all.length}장', 'All cards · ${all.length}',
                    ja: 'すべてのカード · ${all.length}枚',
                    zh: '全部卡片 · ${all.length} 张',
                    tw: '全部卡片 · ${all.length} 張', /*L10N*/ x: {'ar': 'كل البطاقات · ${all.length}', 'de': 'Alle Karten · ${all.length}', 'el': 'Όλες οι κάρτες · ${all.length}', 'es': 'Todas las tarjetas · ${all.length}', 'fa': 'همهٔ کارت‌ها · ${all.length}', 'fil': 'Lahat ng card · ${all.length}', 'fr': 'Toutes les cartes · ${all.length}', 'hi': 'सभी कार्ड · ${all.length}', 'hu': 'Összes kártya · ${all.length}', 'id': 'Semua kartu · ${all.length}', 'it': 'Tutte le carte · ${all.length}', 'kk': 'Барлық карточка · ${all.length}', 'km': 'កាតទាំងអស់ · ${all.length}', 'lo': 'ບັດທັງໝົດ · ${all.length}', 'mn': 'Бүх карт · ${all.length}', 'ms': 'Semua kad · ${all.length}', 'my': 'ကတ်အားလုံး · ${all.length}', 'nl': 'Alle kaarten · ${all.length}', 'pl': 'Wszystkie fiszki · ${all.length}', 'pt': 'Todos os cartões · ${all.length}', 'ru': 'Все карточки · ${all.length}', 'th': 'การ์ดทั้งหมด · ${all.length}', 'tr': 'Tüm kartlar · ${all.length}', 'uz': 'Barcha kartochkalar · ${all.length}', 'vi': 'Tất cả thẻ · ${all.length}'} /*END*/),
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
              Text(tr('아직 카드가 없어요', 'No cards yet', ja: 'まだカードがありません', zh: '还没有卡片', tw: '還沒有卡片'),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: 6),
              Text(tr('AI 친구와 대화를 마치면 외울 만한 표현이\n자동으로 카드가 돼요.', 'When you finish a chat with an AI friend,\nuseful expressions turn into cards automatically.',
                  ja: 'AIフレンドとの会話を終えると、覚えたい表現が\n自動でカードになります。',
                  zh: '和 AI 朋友聊完后，值得记的表达\n会自动变成卡片。',
                  tw: '和 AI 朋友聊完後，值得記的表達\n會自動變成卡片。'),
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      );

  Widget _stats(int due, int total) => Row(
        children: [
          _stat(tr('오늘 복습', 'Review today', ja: '今日の復習', zh: '今日复习', tw: '今日複習'), '$due', AppColors.coral),
          const SizedBox(width: 10),
          _stat(tr('전체', 'All', ja: 'すべて', zh: '全部', tw: '全部'), '$total', AppColors.teal),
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
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.tealDeep),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                  tr('오늘 복습할 카드를 다 봤어요. 대화를 더 하면 새 카드가 생겨요.',
                      "You're done with today's review. Chat more to get new cards.",
                      ja: '今日の復習はすべて終わりました。もっと会話すると新しいカードができます。',
                      zh: '今天的复习都完成了。多聊聊就会有新卡片。',
                      tw: '今天的複習都完成了。多聊聊就會有新卡片。'),
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.tealDeep)),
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
                Text(_flipped ? tr('뜻 · 용법', 'Meaning · usage', ja: '意味 · 使い方', zh: '释义 · 用法', tw: '釋義 · 用法') : lang,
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
                  Text(tr('탭해서 뒤집기', 'Tap to flip', ja: 'タップでめくる', zh: '点击翻面', tw: '點一下翻面'), style: const TextStyle(fontSize: 11.5, color: Colors.white70)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GhostButton(label: tr('다시', 'Again', ja: 'もう一度', zh: '再来', tw: '再來'), onTap: () => _rate(c, false)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GradientButton(label: tr('알아요', 'Got it', ja: '覚えた', zh: '记住了', tw: '記住了'), onTap: () => _rate(c, true)),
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
              Tag(text: c.isDue ? tr('복습', 'Review', ja: '復習', zh: '复习', tw: '複習') : tr('상자 ${c.box + 1}', 'Box ${c.box + 1}',
                  ja: 'ボックス ${c.box + 1}',
                  zh: '第 ${c.box + 1} 盒',
                  tw: '第 ${c.box + 1} 盒', /*L10N*/ x: {'ar': 'الصندوق ${c.box + 1}', 'de': 'Fach ${c.box + 1}', 'el': 'Κουτί ${c.box + 1}', 'es': 'Caja ${c.box + 1}', 'fa': 'جعبهٔ ${c.box + 1}', 'fil': 'Box ${c.box + 1}', 'fr': 'Boîte ${c.box + 1}', 'hi': 'बॉक्स ${c.box + 1}', 'hu': '${c.box + 1}. doboz', 'id': 'Kotak ${c.box + 1}', 'it': 'Scatola ${c.box + 1}', 'kk': '${c.box + 1}-қорап', 'km': 'ប្រអប់ ${c.box + 1}', 'lo': 'ກ່ອງ ${c.box + 1}', 'mn': 'Хайрцаг ${c.box + 1}', 'ms': 'Kotak ${c.box + 1}', 'my': 'အကွက် ${c.box + 1}', 'nl': 'Vak ${c.box + 1}', 'pl': 'Pudełko ${c.box + 1}', 'pt': 'Caixa ${c.box + 1}', 'ru': 'Коробка ${c.box + 1}', 'th': 'กล่อง ${c.box + 1}', 'tr': 'Kutu ${c.box + 1}', 'uz': '${c.box + 1}-quti', 'vi': 'Hộp ${c.box + 1}'} /*END*/), color: c.isDue ? AppColors.coral : AppColors.teal),
            ],
          ),
        ),
      );
}
