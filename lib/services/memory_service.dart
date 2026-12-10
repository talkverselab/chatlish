import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/tr.dart';
import '../models/models.dart';
import 'chat_service.dart';
import 'chatlish_api.dart';

/// AI 봇의 "기억"(2026-11-22) — 서버에는 사용자 기록이 없으므로 폰에 둔다.
///  - [key]       : 우선 기억. 칸이 정해져 있어(이름·일/학교·사는 곳·목표·사람·피할 주제) 바뀌면 덮어쓴다. 항상 맨 앞에 보낸다.
///  - [events]    : 큰 사건(이직·이사·시험일·부고…) 최대 3개. 우선 기억의 일부.
///  - [facts]     : 그 밖의 작은 사실(좋아하는 것·습관). 어느 봇과 얘기해도 같이 쓴다.
///  - [summaries] : 방(봇)별 지난 대화 한 줄 요약.
///  - 방별 대화 이력: 방을 다시 열면 이어서 보인다.
/// 매 대화 요청에 facts + 그 방의 summary 를 실어 보내면 Worker 가 시스템 프롬프트에 넣는다.
/// 앱을 지우거나 폰을 바꾸면 사라진다 — 계정이 생기면 같은 구조를 서버(userId+botId)로 옮긴다.
class ChatMemory {
  static const _memKey = 'chat_memory_v1';
  static const _roomPrefix = 'chat_room_v1_';
  static const maxFacts = 8;

  /// 우선 기억 칸 — 서버(게이트웨이 PRIORITY_SLOTS · Worker MEMORY_SLOTS)와 같은 이름·순서.
  static List<(String, String)> get slots => <(String, String)>[
    ('name', tr('이름', 'Name', ja: '名前', zh: '名字', tw: '名字')),
    ('work', tr('일·학교', 'Work or school', ja: '仕事・学校', zh: '工作·学校', tw: '工作·學校')),
    ('home', tr('사는 곳', 'Where you live', ja: '住んでいる所', zh: '住在哪里', tw: '住在哪裡')),
    ('goal', tr('준비 중인 목표', 'Goal you’re working on', ja: '取り組んでいる目標', zh: '正在准备的目标', tw: '正在準備的目標')),
    ('people', tr('가까운 사람·반려동물', 'People and pets close to you', ja: '身近な人・ペット', zh: '亲近的人和宠物', tw: '親近的人和寵物')),
    ('avoid', tr('꺼내지 않을 주제', 'Topics to avoid', ja: '触れない話題', zh: '不想聊的话题', tw: '不想聊的話題')),
  ];
  static const maxStored = 200; // 방별 보관 메시지 상한

  SharedPreferences? _prefs;
  final Map<String, String> key = {};
  final List<String> events = [];
  final List<String> facts = [];
  final Map<String, String> summaries = {};

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs?.getString(_memKey);
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      key
        ..clear()
        ..addAll(((m['key'] as Map?) ?? const {}).map((k, v) => MapEntry('$k', '$v')));
      events
        ..clear()
        ..addAll(((m['events'] as List?) ?? const []).map((e) => '$e'));
      facts
        ..clear()
        ..addAll(((m['facts'] as List?) ?? const []).cast<String>());
      summaries
        ..clear()
        ..addAll(((m['summaries'] as Map?) ?? const {}).map((k, v) => MapEntry('$k', '$v')));
    } catch (_) {
      // 깨졌으면 빈 기억으로.
    }
  }

  void _save() => _prefs?.setString(_memKey, jsonEncode({'key': key, 'events': events, 'facts': facts, 'summaries': summaries}));

  /// 대화 요청에 실을 메모 — 아무것도 없으면 null.
  Map<String, dynamic>? forRoom(String roomKey) {
    final s = summaries[roomKey] ?? '';
    if (isEmpty && s.isEmpty) return null;
    return {
      if (key.isNotEmpty) 'key': key,
      if (events.isNotEmpty) 'events': events,
      if (facts.isNotEmpty) 'facts': facts,
      if (s.isNotEmpty) 'summary': s,
    };
  }

  bool get isEmpty => key.isEmpty && events.isEmpty && facts.isEmpty;

  /// 기억한 항목 수(프로필 표시용).
  int get count => key.length + events.length + facts.length;

  void update(String roomKey, List<String> newFacts, String summary,
      {Map<String, String> newKey = const {}, List<String>? newEvents}) {
    // 우선 기억: 값이 온 칸만 덮어쓴다(서버가 옛 값과 합쳐서 돌려준다). 사건 목록은 서버가 준 것으로 바꾼다.
    newKey.forEach((k, v) {
      if (v.trim().isNotEmpty) key[k] = v.trim();
    });
    if (newEvents != null && newEvents.isNotEmpty) {
      events
        ..clear()
        ..addAll(newEvents.take(3));
    }
    if (newFacts.isNotEmpty) {
      facts
        ..clear()
        ..addAll(newFacts.take(maxFacts));
    }
    if (summary.isNotEmpty) summaries[roomKey] = summary;
    _save();
  }

  // ---- 방별 대화 이력 ---------------------------------------------------------

  RoomHistory? loadRoom(String roomKey) {
    final raw = _prefs?.getString('$_roomPrefix$roomKey');
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      var msgs = [
        for (final e in ((m['messages'] as List?) ?? const []).cast<Map<String, dynamic>>())
          ChatMessage(
            text: (e['t'] as String?) ?? '',
            mine: (e['m'] as bool?) ?? false,
            time: (e['at'] as String?) ?? '',
            translation: e['tr'] as String?,
            usedLevel: e['lv'] as String?,
            fromPersona: (e['p'] as bool?) ?? false,
            audioPath: e['au'] as String?,
            audioSec: (e['as'] as num?)?.toInt() ?? 0,
            pron: (e['pr'] as num?)?.toInt() ?? 0,
            ts: (e['ts'] as num?)?.toInt(),
          ),
      ];
      var cardUpTo = (m['cardUpTo'] as num?)?.toInt() ?? msgs.length;
      var memUpTo = (m['memUpTo'] as num?)?.toInt() ?? 0;
      final drop = msgs.length - maxStored;
      if (drop > 0) {
        msgs = msgs.sublist(drop);
        cardUpTo -= drop;
        memUpTo -= drop;
      }
      return RoomHistory(msgs, cardUpTo.clamp(0, msgs.length), memUpTo.clamp(0, msgs.length));
    } catch (_) {
      return null;
    }
  }

  void saveRoom(String roomKey, List<ChatMessage> messages, {required int cardUpTo, required int memUpTo}) {
    if (roomKey.isEmpty) return;
    _prefs?.setString(
        '$_roomPrefix$roomKey',
        jsonEncode({
          'cardUpTo': cardUpTo,
          'memUpTo': memUpTo,
          'messages': [
            for (final x in messages)
              {
                't': x.text,
                'm': x.mine,
                'at': x.time,
                'ts': x.ts,
                if (x.translation != null) 'tr': x.translation,
                if (x.usedLevel != null) 'lv': x.usedLevel,
                if (x.fromPersona) 'p': true,
                if (x.audioPath != null) 'au': x.audioPath,
                if (x.audioPath != null) 'as': x.audioSec,
                if (x.pron > 0) 'pr': x.pron,
              }
          ],
        }));
  }

  static const keepDays = 30; // 메시지는 보낸 지 30일 뒤 지운다
  static const roomGoneDays = 7; // 방이 비고 7일 뒤 방(매칭)도 지운다

  /// 오래된 대화 정리(2026-12-11 사용자 "대화내용은 한달이 지나면 일단위로 삭제 · 모두 삭제된 뒤 일주일이 지나면 매칭도 사라지는것으로").
  /// 앱을 켤 때 한 번 돈다. 돌려주는 값 = 방까지 사라진 키들(대화 목록에서 뺄 것).
  Future<List<String>> purgeOld() async {
    final p = _prefs;
    final gone = <String>[];
    if (p == null) return gone;
    final now = DateTime.now().millisecondsSinceEpoch;
    final cut = now - keepDays * 86400000;
    for (final k in p.getKeys().where((k) => k.startsWith(_roomPrefix)).toList()) {
      try {
        final m = jsonDecode(p.getString(k) ?? '') as Map<String, dynamic>;
        final msgs = ((m['messages'] as List?) ?? const []).cast<Map<String, dynamic>>();
        var changed = false;
        for (final e in msgs) {
          if (e['ts'] == null) {
            e['ts'] = now; // 시각이 없던 예전 메시지는 오늘부터 센다
            changed = true;
          }
        }
        final keep = [for (final e in msgs) if ((e['ts'] as num).toInt() >= cut) e];
        final drop = msgs.length - keep.length;
        if (drop > 0) {
          for (final e in msgs) {
            final au = e['au'];
            if ((e['ts'] as num).toInt() < cut && au is String) {
              try {
                final f = File(au);
                if (f.existsSync()) f.deleteSync();
              } catch (_) {}
            }
          }
          m['messages'] = keep;
          m['cardUpTo'] = (((m['cardUpTo'] as num?)?.toInt() ?? 0) - drop).clamp(0, keep.length);
          m['memUpTo'] = (((m['memUpTo'] as num?)?.toInt() ?? 0) - drop).clamp(0, keep.length);
          changed = true;
        }
        if (keep.isEmpty) {
          final emptyAt = (m['emptyAt'] as num?)?.toInt();
          if (emptyAt == null) {
            m['emptyAt'] = now;
            changed = true;
          } else if (emptyAt < now - roomGoneDays * 86400000) {
            await p.remove(k);
            final rk = k.substring(_roomPrefix.length);
            summaries.remove(rk);
            gone.add(rk);
            continue;
          }
        }
        if (changed) await p.setString(k, jsonEncode(m));
      } catch (_) {
        // 깨진 방은 건드리지 않는다
      }
    }
    if (gone.isNotEmpty) _save();
    return gone;
  }

  /// 저장된 방의 키 목록('bot:<id>' · 'persona:<id>') — 리포트가 대화를 모을 때 쓴다.
  List<String> roomKeys() => [
        for (final k in (_prefs?.getKeys() ?? const <String>{}))
          if (k.startsWith(_roomPrefix)) k.substring(_roomPrefix.length)
      ];

  /// 채팅 목록 미리보기용 — 그 방의 마지막 메시지(없으면 null).
  String? lastText(String roomKey) {
    final h = loadRoom(roomKey);
    return (h == null || h.messages.isEmpty) ? null : h.messages.last.text;
  }

  /// 기억·대화 이력 전부 삭제(프로필 > 기억 지우기).
  Future<void> clearAll() async {
    key.clear();
    events.clear();
    facts.clear();
    summaries.clear();
    final p = _prefs;
    if (p == null) return;
    for (final k in p.getKeys().where((k) => k.startsWith(_roomPrefix)).toList()) {
      await p.remove(k);
    }
    await p.remove(_memKey);
  }

  /// 이번 대화 턴에서 메모를 새로 뽑아 저장 — Worker `/api/memory`(2060 대화 모델). 실패하면 예외.
  Future<void> extract({
    required String roomKey,
    required List<ChatTurn> turns,
    required String targetLang,
  }) async {
    final json = await ChatlishApi.post(
      '/memory',
      {
        'targetLang': targetLang,
        'key': key,
        'events': events,
        'facts': facts,
        'history': [
          for (final t in turns) {'mine': t.mine, 'text': t.text}
        ],
      },
      timeout: const Duration(seconds: 70),
    );
    update(
      roomKey,
      [for (final f in (json['facts'] as List?) ?? const []) '$f'.trim()].where((f) => f.isNotEmpty).toList(),
      ((json['summary'] as String?) ?? '').trim(),
      newKey: ((json['key'] as Map?) ?? const {}).map((k, v) => MapEntry('$k', '$v')),
      newEvents: [for (final e in (json['events'] as List?) ?? const []) '$e'.trim()].where((e) => e.isNotEmpty).toList(),
    );
  }
}

class RoomHistory {
  RoomHistory(this.messages, this.cardUpTo, this.memUpTo);
  final List<ChatMessage> messages;
  final int cardUpTo;
  final int memUpTo;
}

final chatMemory = ChatMemory();
