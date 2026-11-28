import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import '../models/models.dart';
import '../state/app_state.dart';

/// AI 봇 한 명 — 친구(MBTI × 나라 128명) 또는 전문 코치·레벨 튜터(12명).
/// 카탈로그는 `tools/build_personas.py` 가 만든 `assets/data/personas.json`.
/// 성격·말투 지시문은 서버(Worker)에만 있고, 앱은 [id] 만 보낸다.
class Bot {
  final String id;
  final bool isCoach;
  final String lang; // 이 봇이 말하는 언어 코드
  final String flag; // LangFlag 코드
  final String countryKo;
  final String mbti;
  final int drive; // 적극성 1 차분 · 2 보통 · 3 적극 (코치는 0)
  final String name;
  final int age;
  final String city;
  final String job;
  final List<String> hobbies;
  final String goal; // 코치: 맞는 온보딩 목표('OPIc'…)
  final String level; // 레벨 튜터: 'A1'…
  final String intro; // 코치 소개(한국어)
  final String opener;

  const Bot({
    required this.id,
    required this.isCoach,
    required this.lang,
    required this.flag,
    required this.countryKo,
    required this.mbti,
    this.drive = 0,
    required this.name,
    required this.age,
    required this.city,
    required this.job,
    required this.hobbies,
    required this.goal,
    required this.level,
    required this.intro,
    required this.opener,
  });

  static Bot fromJson(Map<String, dynamic> m) => Bot(
        id: m['id'] as String,
        isCoach: m['kind'] == 'coach',
        lang: m['lang'] as String,
        flag: m['flag'] as String,
        countryKo: m['countryKo'] as String,
        mbti: (m['mbti'] as String?) ?? '',
        drive: (m['drive'] as num?)?.toInt() ?? 0,
        name: m['name'] as String,
        age: (m['age'] as num).toInt(),
        city: (m['city'] as String?) ?? '',
        job: (m['job'] as String?) ?? '',
        hobbies: ((m['hobbies'] as List?) ?? const []).cast<String>(),
        goal: (m['goal'] as String?) ?? '',
        level: (m['level'] as String?) ?? '',
        intro: (m['intro'] as String?) ?? '',
        opener: m['opener'] as String,
      );

  /// 채팅 목록·방 제목에 쓰는 한 줄 — 항상 AI 임이 드러난다.
  String get driveKo => switch (drive) { 1 => '차분', 2 => '보통', 3 => '적극', _ => '' };

  String get subtitle => isCoach ? 'AI 코치 · $job' : 'AI 친구 · $mbti · $countryKo $city';

  /// 매칭 카드용 프로필. 사진은 사람 얼굴이 아니라 풍경(AI 라서 가짜 얼굴을 쓰지 않는다).
  MatchProfile toProfile() => MatchProfile(
        name: name,
        age: age,
        city: isCoach ? 'AI 코치' : city,
        country: countryKo,
        photos: [Img.city(id)],
        nativeLang: lang,
        fluent: const [],
        learning: [appState.nativeLang],
        level: level,
        bio: isCoach ? '$job\n$intro' : '$mbti${drive > 0 ? ' · $driveKo' : ''} · $job\n${hobbies.join(' · ')}',
        interests: isCoach ? [job] : [mbti, ...hobbies],
        prompts: [PromptCard('첫 인사', opener)],
        online: true,
        botId: id,
      );
}

class BotRepository {
  BotRepository._();
  static final List<Bot> all = [];
  static final Map<String, Bot> _byId = {};

  static Future<void> load() async {
    final raw = await rootBundle.loadString('assets/data/personas.json');
    all
      ..clear()
      ..addAll((jsonDecode(raw) as List).cast<Map<String, dynamic>>().map(Bot.fromJson));
    _byId
      ..clear()
      ..addEntries(all.map((b) => MapEntry(b.id, b)));
  }

  static Bot? byId(String? id) => id == null ? null : _byId[id];

  /// 매칭 덱 — 사용자가 고르지 않는다. 학습 언어를 쓰는 봇만, 이미 매칭된 봇은 빼고:
  /// ① 내 레벨 전담 튜터 ② 내 목표(OPIc·TOEIC…)에 맞는 전문 코치 ③ 친구들(날마다 다른 순서) ④ 나머지 코치.
  static List<Bot> deck() {
    final lang = appState.targetLang;
    final matched = appState.matchedBots.toSet();
    final pool = all.where((b) => b.lang == lang && !matched.contains(b.id)).toList();
    final now = DateTime.now();
    final rnd = Random(now.year * 1000 + now.month * 50 + now.day);
    final friends = pool.where((b) => !b.isCoach).toList()..shuffle(rnd);
    final coaches = pool.where((b) => b.isCoach).toList();
    final first = <Bot>[
      ...coaches.where((b) => b.level.isNotEmpty && b.level == appState.level),
      ...coaches.where((b) => b.goal.isNotEmpty && appState.goals.contains(b.goal)),
    ];
    final rest = coaches.where((b) => !first.contains(b) && b.level.isEmpty).toList()..shuffle(rnd);
    // 친구 3명마다 남은 코치 1명을 끼워 넣는다.
    final out = <Bot>[...first];
    var r = 0;
    for (var i = 0; i < friends.length; i++) {
      out.add(friends[i]);
      if (i % 3 == 2 && r < rest.length) out.add(rest[r++]);
    }
    out.addAll(rest.skip(r));
    return out;
  }
}
