import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 발음 연습 목록(2026-11-28) — 음성 메시지의 발음 점수가 낮았을 때 "이 문장을 말하신 건가요?"에서
/// 학습자가 고른 문장을 폰에 모아 두고, 학습 리포트에서 다시 듣고 연습하게 한다. 폰에만 저장.
class PronItem {
  final String lang; // 학습 언어 코드
  final String text; // 학습자가 말하려던 문장(고른 것)
  final String heard; // 서버가 받아쓴 글
  final int score; // 1~5
  final int at;
  const PronItem(this.lang, this.text, this.heard, this.score, this.at);

  Map<String, dynamic> toJson() => {'l': lang, 't': text, 'h': heard, 's': score, 'at': at};
  static PronItem fromJson(Map<String, dynamic> m) => PronItem('${m['l'] ?? ''}', '${m['t'] ?? ''}', '${m['h'] ?? ''}',
      (m['s'] as num?)?.toInt() ?? 0, (m['at'] as num?)?.toInt() ?? 0);
}

class PronService extends ChangeNotifier {
  static const _key = 'pron_list_v1';
  static const _max = 60;
  SharedPreferences? _prefs;
  final List<PronItem> items = [];
  final FlutterTts _tts = FlutterTts();

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_key);
    if (raw == null) return;
    try {
      items
        ..clear()
        ..addAll((jsonDecode(raw) as List).cast<Map<String, dynamic>>().map(PronItem.fromJson));
    } catch (_) {}
  }

  List<PronItem> forLang(String lang) => [for (final x in items) if (x.lang == lang) x];

  void add(PronItem it) {
    items.removeWhere((x) => x.lang == it.lang && x.text == it.text);
    items.insert(0, it);
    if (items.length > _max) items.removeRange(_max, items.length);
    _save();
  }

  void remove(PronItem it) {
    items.remove(it);
    _save();
  }

  void _save() {
    _prefs?.setString(_key, jsonEncode([for (final x in items) x.toJson()]));
    notifyListeners();
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  /// 폰에 들어 있는 음성(TTS)으로 읽어 준다. 그 언어 음성이 폰에 없으면 false.
  Future<bool> speak(String text, String lang) async {
    try {
      await _tts.stop();
      final loc = _locale[lang] ?? lang;
      final ok = await _tts.isLanguageAvailable(loc);
      if (ok != true && ok != 1) return false;
      await _tts.setLanguage(loc);
      await _tts.setSpeechRate(0.45);
      await _tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  static const _locale = {
    'en': 'en-US', 'ko': 'ko-KR', 'ja': 'ja-JP', 'zh': 'zh-CN', 'zh-tw': 'zh-TW', 'es': 'es-ES', 'es-mx': 'es-MX',
    'fr': 'fr-FR', 'fr-fr': 'fr-FR', 'de': 'de-DE', 'it': 'it-IT', 'pt': 'pt-PT', 'pt-br': 'pt-BR', 'ru': 'ru-RU',
    'vi': 'vi-VN', 'th': 'th-TH', 'id': 'id-ID', 'tr': 'tr-TR', 'ar': 'ar-SA', 'ar-eg': 'ar-EG', 'hi': 'hi-IN',
    'nl': 'nl-NL', 'sv': 'sv-SE', 'pl': 'pl-PL', 'cs': 'cs-CZ', 'el': 'el-GR', 'he': 'he-IL', 'ro': 'ro-RO',
    'bg': 'bg-BG', 'hr': 'hr-HR', 'fil': 'fil-PH', 'fa': 'fa-IR', 'ur': 'ur-PK',
  };
}

final pron = PronService();
