import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chat_service.dart';
import 'chatlish_api.dart';

/// 대화에서 뽑힌 암기 카드 한 장. 라이트너 상자(box 0~4)로 간격 복습.
class Flashcard {
  Flashcard({
    required this.id,
    required this.front,
    required this.back,
    required this.note,
    required this.example,
    required this.lang,
    required this.createdAt,
    this.box = 0,
    DateTime? due,
    this.source = '',
  }) : due = due ?? createdAt;

  final String id;
  final String front; // 학습 언어 표현
  final String back; // 모국어 뜻
  final String note; // 용법 한 줄
  final String example; // 예문
  final String lang; // 학습 언어 코드
  final DateTime createdAt;
  int box;
  DateTime due;
  final String source; // 어느 대화에서 (페르소나 이름)

  bool get isDue => !due.isAfter(DateTime.now());

  Map<String, dynamic> toJson() => {
        'id': id,
        'front': front,
        'back': back,
        'note': note,
        'example': example,
        'lang': lang,
        'created': createdAt.toIso8601String(),
        'box': box,
        'due': due.toIso8601String(),
        'source': source,
      };

  static Flashcard fromJson(Map<String, dynamic> m) => Flashcard(
        id: m['id'] as String,
        front: m['front'] as String,
        back: m['back'] as String,
        note: (m['note'] as String?) ?? '',
        example: (m['example'] as String?) ?? '',
        lang: (m['lang'] as String?) ?? 'en',
        createdAt: DateTime.tryParse((m['created'] as String?) ?? '') ?? DateTime.now(),
        box: (m['box'] as num?)?.toInt() ?? 0,
        due: DateTime.tryParse((m['due'] as String?) ?? ''),
        source: (m['source'] as String?) ?? '',
      );
}

/// 플래시카드 저장소 + 복습 상태. SharedPreferences 영속(로그인·서버 없음).
class FlashcardState extends ChangeNotifier {
  static const _prefsKey = 'flashcards_v1';
  static const _intervals = [0, 1, 3, 7, 14]; // box → 다음 복습까지 일수
  SharedPreferences? _prefs;

  final List<Flashcard> cards = [];

  /// 마지막 자동 추출로 새로 들어온 카드 수 — 챗 목록 배너용. 확인하면 0.
  int newSinceSeen = 0;

  List<Flashcard> get due => cards.where((c) => c.isDue).toList()
    ..sort((a, b) => a.due.compareTo(b.due));

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_prefsKey);
    if (raw == null) return;
    try {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      cards
        ..clear()
        ..addAll(list.map(Flashcard.fromJson));
      notifyListeners();
    } catch (_) {
      // 포맷이 깨졌으면 빈 덱으로.
    }
  }

  void _save() {
    _prefs?.setString(_prefsKey, jsonEncode(cards.map((c) => c.toJson()).toList()));
  }

  /// 중복(앞면 같음, 대소문자 무시)은 건너뛴다. 반환 = 실제로 추가된 수.
  int addAll(Iterable<Flashcard> incoming) {
    final seen = cards.map((c) => c.front.trim().toLowerCase()).toSet();
    var added = 0;
    for (final c in incoming) {
      final k = c.front.trim().toLowerCase();
      if (k.isEmpty || seen.contains(k)) continue;
      seen.add(k);
      cards.insert(0, c);
      added++;
    }
    if (added > 0) {
      newSinceSeen += added;
      _save();
      notifyListeners();
    }
    return added;
  }

  /// 복습 판정 — 알아요: 상자 +1(최대 4), 다시: 상자 0 으로.
  void rate(Flashcard c, {required bool ok}) {
    c.box = ok ? (c.box + 1).clamp(0, _intervals.length - 1) : 0;
    c.due = DateTime.now().add(Duration(days: _intervals[c.box]));
    if (ok && c.box == 0) c.due = DateTime.now().add(const Duration(days: 1));
    _save();
    notifyListeners();
  }

  void remove(Flashcard c) {
    cards.remove(c);
    _save();
    notifyListeners();
  }

  void markSeen() {
    if (newSinceSeen == 0) return;
    newSinceSeen = 0;
    notifyListeners();
  }
}

final flashcards = FlashcardState();

/// 세션 끝 1회 추출 — Worker `/api/flashcards` 가 Claude 로 뽑아 JSON 으로 돌려준다.
class FlashcardExtractor {
  FlashcardExtractor._();

  /// [history] 전체를 보내고 카드를 저장. 반환 = 새로 추가된 수(실패·0 이면 0).
  static Future<int> extract({
    required List<ChatTurn> history,
    required String targetLang,
    required String nativeLang,
    required String level,
    required String source,
  }) async {
    if (history.where((t) => t.mine).length < 2) return 0;
    final json = await ChatlishApi.post(
      '/flashcards',
      {
        'targetLang': targetLang,
        'nativeLang': nativeLang,
        'level': level,
        'max': 6,
        'history': [
          for (final t in history) {'mine': t.mine, 'text': t.text}
        ],
      },
      timeout: const Duration(seconds: 60),
    );
    final now = DateTime.now();
    final list = ((json['cards'] as List?) ?? const []).cast<Map<String, dynamic>>();
    return flashcards.addAll([
      for (var i = 0; i < list.length; i++)
        Flashcard(
          id: '${now.millisecondsSinceEpoch}_$i',
          front: (list[i]['front'] as String?) ?? '',
          back: (list[i]['back'] as String?) ?? '',
          note: (list[i]['note'] as String?) ?? '',
          example: (list[i]['example'] as String?) ?? '',
          lang: targetLang,
          createdAt: now,
          source: source,
        ),
    ]);
  }
}
