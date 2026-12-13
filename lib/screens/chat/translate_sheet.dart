import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/tr.dart';
import '../../models/models.dart';
import '../../services/translation_service.dart';
import '../../theme/app_colors.dart';

/// 원문+번역을 함께 복사할 때의 형식 — 원문 줄, 번역 줄.
String bilingualClipboard(String original, String translated) => '$original\n$translated';

/// 챗방 번역 도구 — 입력창의 번역 버튼으로 여는 바텀시트.
///
/// 모국어 ⇄ 학습 언어를 번역하고, 원문·번역·둘 다를 각각 복사할 수 있다.
/// "입력창에 넣기"를 누르면 번역문이 챗 입력창으로 들어간다 (반환값).
class TranslateSheet extends StatefulWidget {
  const TranslateSheet({
    super.key,
    required this.nativeLang,
    required this.targetLang,
    this.initialText = '',
  });

  final String nativeLang;
  final String targetLang;
  final String initialText;

  @override
  State<TranslateSheet> createState() => _TranslateSheetState();
}

class _TranslateSheetState extends State<TranslateSheet> {
  late final _src = TextEditingController(text: widget.initialText);
  late String _from = widget.nativeLang;
  late String _to = widget.targetLang;

  bool _loading = false;
  String? _original; // 번역에 실제로 들어간 원문 (이후 입력이 바뀌어도 쌍 유지)
  String? _translated;
  String? _error;

  @override
  void initState() {
    super.initState();
    _src.addListener(() => setState(() {}));
    if (widget.initialText.trim().isNotEmpty) _translate();
  }

  void _swap() => setState(() {
        final from = _from;
        _from = _to;
        _to = from;
        // 번역문을 새 원문으로 — 되돌려 번역해 보기 편하게.
        if (_translated != null) _src.text = _translated!;
        _original = _translated = _error = null;
      });

  Future<void> _translate() async {
    final text = _src.text.trim();
    if (text.isEmpty || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await Translation.active.translate(
        text,
        from: Language.byCode(_from).name,
        to: Language.byCode(_to).name,
      );
      if (!mounted) return;
      setState(() {
        _original = text;
        _translated = res.text;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = tr('번역 서버에 연결하지 못했어요. 잠시 후 다시 시도해 주세요.', "Couldn't reach the translation server. Please try again in a moment.",
          ja: '翻訳サーバーに接続できませんでした。しばらくしてからもう一度お試しください。',
          zh: '无法连接翻译服务器，请稍后再试。',
          tw: '無法連線翻譯伺服器，請稍後再試。'));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _copy(String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: const Duration(milliseconds: 1400),
      content: Text(message),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.82),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 12),
                _header(),
                const SizedBox(height: 12),
                _sourceField(),
                const SizedBox(height: 10),
                _translateButton(),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: const TextStyle(fontSize: 12.5, color: AppColors.danger)),
                ],
                if (_translated != null) ...[
                  const SizedBox(height: 14),
                  _resultCard(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    Widget chip(String code) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(16)),
          child: Text(Language.byCode(code).native,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink)),
        );
    return Row(
      children: [
        const Icon(Icons.translate_rounded, size: 18, color: AppColors.teal),
        const SizedBox(width: 6),
        Text(tr('번역', 'Translate', ja: '翻訳', zh: '翻译', tw: '翻譯'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.ink)),
        const Spacer(),
        chip(_from),
        IconButton(
          onPressed: _swap,
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.swap_horiz_rounded, color: AppColors.inkSoft),
          tooltip: tr('방향 바꾸기', 'Swap direction', ja: '方向を切り替え', zh: '切换方向', tw: '切換方向'),
        ),
        chip(_to),
      ],
    );
  }

  Widget _sourceField() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(14)),
        child: TextField(
          controller: _src,
          autofocus: widget.initialText.trim().isEmpty,
          minLines: 2,
          maxLines: 6,
          style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.ink),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: tr('${Language.byCode(_from).native}로 입력하세요', 'Type in ${Language.byCode(_from).native}',
                ja: '${Language.byCode(_from).native}で入力してください',
                zh: '请用${Language.byCode(_from).native}输入',
                tw: '請用${Language.byCode(_from).native}輸入', /*L10N*/ x: {'ar': 'اكتب بـ ${Language.byCode(_from).native}', 'de': 'Auf ${Language.byCode(_from).native} eingeben', 'el': 'Γράψε σε: ${Language.byCode(_from).native}', 'es': 'Escribe en ${Language.byCode(_from).native}', 'fa': 'به ${Language.byCode(_from).native} بنویسید', 'fil': 'Mag-type sa ${Language.byCode(_from).native}', 'fr': 'Écris en ${Language.byCode(_from).native}', 'hi': '${Language.byCode(_from).native} में लिखें', 'hu': 'Írj ezen a nyelven: ${Language.byCode(_from).native}', 'id': 'Ketik dalam ${Language.byCode(_from).native}', 'it': 'Scrivi in ${Language.byCode(_from).native}', 'pl': 'Pisz w języku: ${Language.byCode(_from).native}', 'pt': 'Digite em ${Language.byCode(_from).native}', 'ru': 'Введи текст: ${Language.byCode(_from).native}', 'th': 'พิมพ์เป็น${Language.byCode(_from).native}', 'tr': '${Language.byCode(_from).native} dilinde yaz', 'vi': 'Nhập bằng ${Language.byCode(_from).native}', 'kk': 'Мына тілде жазыңыз: ${Language.byCode(_from).native}', 'km': 'សរសេរជា ${Language.byCode(_from).native}', 'lo': 'ພິມເປັນ ${Language.byCode(_from).native}', 'mn': '${Language.byCode(_from).native} хэлээр бичнэ үү', 'ms': 'Taip dalam ${Language.byCode(_from).native}', 'my': '${Language.byCode(_from).native} နဲ့ ရိုက်ပါ', 'nl': 'Typ hier (${Language.byCode(_from).native})', 'uz': '${Language.byCode(_from).native} tilida yozing'} /*END*/),
            hintStyle: const TextStyle(fontSize: 14, color: AppColors.inkFaint),
          ),
        ),
      );

  Widget _translateButton() {
    final enabled = _src.text.trim().isNotEmpty && !_loading;
    return SizedBox(
      height: 44,
      child: FilledButton(
        onPressed: enabled ? _translate : null,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.teal,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        child: _loading
            ? const SizedBox(
                width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text(tr('번역하기', 'Translate', ja: '翻訳する', zh: '翻译', tw: '翻譯'), style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _resultCard() {
    final original = _original!;
    final translated = _translated!;
    Widget line(String label, String text) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.tealDeep.withValues(alpha: 0.7))),
            const SizedBox(height: 3),
            SelectableText(text,
                style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.ink, fontWeight: FontWeight.w500)),
          ],
        );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          line('${tr('원문', 'Original', ja: '原文', zh: '原文', tw: '原文')} · ${Language.byCode(_from).native}', original),
          const SizedBox(height: 10),
          line('${tr('번역', 'Translation', ja: '翻訳', zh: '翻译', tw: '翻譯')} · ${Language.byCode(_to).native}', translated),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _action(Icons.copy_rounded, tr('원문 복사', 'Copy original', ja: '原文をコピー', zh: '复制原文', tw: '複製原文'), () => _copy(original, tr('원문을 복사했어요', 'Original copied',
                  ja: '原文をコピーしました',
                  zh: '已复制原文',
                  tw: '已複製原文'))),
              _action(Icons.copy_rounded, tr('번역 복사', 'Copy translation',
                  ja: '翻訳をコピー',
                  zh: '复制翻译',
                  tw: '複製翻譯'), () => _copy(translated, tr('번역을 복사했어요', 'Translation copied',
                  ja: '翻訳をコピーしました',
                  zh: '已复制翻译',
                  tw: '已複製翻譯'))),
              _action(Icons.copy_all_rounded, tr('둘 다 복사', 'Copy both', ja: '両方コピー', zh: '全部复制', tw: '全部複製'),
                  () => _copy(bilingualClipboard(original, translated), tr('원문과 번역을 복사했어요', 'Both copied',
                      ja: '原文と翻訳をコピーしました',
                      zh: '已复制原文和翻译',
                      tw: '已複製原文和翻譯')),
                  strong: true),
              _action(Icons.subdirectory_arrow_left_rounded, tr('입력창에 넣기', 'Use in chat',
                  ja: '入力欄に入れる',
                  zh: '填入输入框',
                  tw: '填入輸入框'),
                  () => Navigator.pop(context, translated)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _action(IconData icon, String label, VoidCallback onTap, {bool strong = false}) => ActionChip(
        onPressed: onTap,
        avatar: Icon(icon, size: 15, color: strong ? Colors.white : AppColors.tealDeep),
        label: Text(label),
        labelStyle: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w700, color: strong ? Colors.white : AppColors.tealDeep),
        backgroundColor: strong ? AppColors.tealDeep : AppColors.surface,
        side: BorderSide(color: strong ? AppColors.tealDeep : AppColors.teal.withValues(alpha: 0.4)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      );

  @override
  void dispose() {
    _src.dispose();
    super.dispose();
  }
}
