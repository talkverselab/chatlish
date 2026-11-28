import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/models.dart';

/// Loads and serves the **v3 normalized content DB**
/// (`assets/data/ladder_master.jsonl`) — one JSON object per *meaning*, with
/// each language carrying its own `registers` list and a flat `rungs` array
/// ({idx, band, text, reading}), plus per-language `deltas` (enum codes) and a
/// separate `matching` block.
///
/// Since 2026-06-10 the asset is a real subset of the burst master
/// (`grammar_std/_out/ladder_master.jsonl`, 15,351 meanings): every meaning
/// referenced by a bundled test-prep key_expression + a stride sample, cut by
/// `tool/build_ladder_asset.py`. Full-corpus retrieval goes through
/// [LadderService] (`/ladder/match`) instead of the asset.
///
/// This replaced the v2 loader. The v2 build needed per-language register-key
/// tables, level-key branching, composite reading-key strings and core-vs-merged
/// delta hacks (F3–F7 in `_REVIEW3`). v3 normalized all of that away, so this
/// file is now branch-free — see `_REVIEW4_to_data_room.md` for what survived.
class LadderRepository {
  LadderRepository._(this.meanings);

  final List<LadderMeaning> meanings;

  static LadderRepository? _instance;
  static LadderRepository get instance =>
      _instance ?? (throw StateError('LadderRepository.load() not awaited'));

  static Future<LadderRepository> load() async {
    final raw = await rootBundle.loadString('assets/data/ladder_master.jsonl');
    final byId = <int, LadderMeaning>{};
    var duplicateCollisions = 0;
    for (final line in const LineSplitter().convert(raw)) {
      if (line.trim().isEmpty) continue;
      final m = LadderMeaning.fromJson(jsonDecode(line) as Map<String, dynamic>);
      if (byId.containsKey(m.meaningId)) duplicateCollisions++;
      byId[m.meaningId] = m;
    }
    _instance = LadderRepository._(byId.values.toList())
      ..duplicateCollisions = duplicateCollisions;
    return _instance!;
  }

  int duplicateCollisions = 0;

  /// True when the target language exposes more than one register (ko/ja) — now
  /// read straight from the data instead of a hardcoded set (F3 resolved).
  bool supportsRegister(String lang) {
    for (final m in meanings) {
      final l = m.langs[lang];
      if (l != null) return l.registers.length > 1;
    }
    return false;
  }

  /// Prototype "intent match": still a rotation, because retrieval (F2) needs a
  /// vector index the asset doesn't ship yet. v3 added `canonical` (the trigger
  /// text) — see _REVIEW4 for the embedding-index spec that closes this.
  LadderMeaning meaningAt(int i) => meanings[i % meanings.length];
  int get length => meanings.length;

  /// Direct lookup for test-prep key_expression links (every linked id is
  /// guaranteed bundled by `tool/build_ladder_asset.py`).
  LadderMeaning? meaningById(int id) {
    _byId ??= {for (final m in meanings) m.meaningId: m};
    return _byId![id];
  }

  Map<int, LadderMeaning>? _byId;

  LadderSuggestion suggestionFor(
    LadderMeaning m, {
    required String targetLang,
    required String nativeLang,
    required String register, // requested 'casual'|'polite'
    required String userLevel, // 'A1'|'A2'|'B1'|'B2'
  }) {
    final lang = m.langs[targetLang];
    if (lang == null || lang.rungs.isEmpty) {
      return LadderSuggestion(m.glossFor(nativeLang), const []);
    }
    // Fall back to the language's only/first register when the requested one
    // doesn't exist (e.g. 'neutral'-only languages).
    final reg = lang.registers.contains(register) ? register : lang.registers.first;
    final nextIdx = lang.nextRungIndex(userLevel);
    final header = m.speechAct.isEmpty
        ? m.glossFor(nativeLang)
        : '${m.speechAct} · ${m.glossFor(nativeLang)}';

    final out = <LadderRung>[];
    String? lastText;
    for (final r in lang.rungs) {
      final text = r.text[reg] ?? r.text.values.first;
      if (text == lastText) continue; // collapse identical adjacent rungs
      lastText = text;
      out.add(LadderRung(
        r.band,
        text,
        '',
        reading: r.reading?[reg],
        delta: m.deltaCodesInto(targetLang, r.idx),
        isNext: r.idx == nextIdx,
      ));
    }
    return LadderSuggestion(header, out);
  }
}

class LadderMeaning {
  final int meaningId;
  final String gloss; // curated concept label — KO-only in v3 (see F7-residual)
  final String canonical; // KO trigger text for retrieval
  final String speechAct;
  final int freq;
  final double conf; // master ships a 0..1 float (was a low/mid/high string in samples)
  final Map<String, LangLadder> langs;
  final Map<String, List<Delta>> deltas;
  final List<String> matchEmotion;
  final String matchDomain;

  LadderMeaning({
    required this.meaningId,
    required this.gloss,
    required this.canonical,
    required this.speechAct,
    required this.freq,
    required this.conf,
    required this.langs,
    required this.deltas,
    required this.matchEmotion,
    required this.matchDomain,
  });

  factory LadderMeaning.fromJson(Map<String, dynamic> j) {
    final langs = <String, LangLadder>{};
    (j['langs'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      langs[k] = LangLadder.fromJson(v as Map<String, dynamic>);
    });
    final deltas = <String, List<Delta>>{};
    (j['deltas'] as Map<String, dynamic>? ?? {}).forEach((k, v) {
      deltas[k] = (v as List).map((e) => Delta.fromJson(e as Map<String, dynamic>)).toList();
    });
    final matching = (j['matching'] ?? {}) as Map<String, dynamic>;
    return LadderMeaning(
      meaningId: j['meaning_id'] as int,
      gloss: (j['gloss'] ?? '') as String,
      canonical: (j['canonical'] ?? '') as String,
      speechAct: (j['speech_act'] ?? '') as String,
      freq: (j['freq'] ?? 0) as int,
      conf: switch (j['conf']) {
        num n => n.toDouble(),
        'high' => 0.9,
        'mid' => 0.6,
        _ => 0.3,
      },
      langs: langs,
      deltas: deltas,
      matchEmotion: ((matching['emotion'] ?? []) as List).cast<String>(),
      matchDomain: (matching['domain'] ?? '') as String,
    );
  }

  /// Enum delta codes for the step INTO rung [toIdx] (works for any rung count
  /// — F6 resolved: deltas are keyed by real rung-index transitions).
  /// LENGTH is internal-only per the pre-burst enum lock — never surfaced.
  List<String> deltaCodesInto(String lang, int toIdx) {
    for (final d in deltas[lang] ?? const <Delta>[]) {
      if (d.to == toIdx) return d.codes.where((c) => c != 'LENGTH').toList();
    }
    return const [];
  }

  /// Meaning header in the learner's native language.
  /// ⚠️ FINDING (F7-residual): `gloss` is KO-only, so a non-Korean native would
  /// see Korean. We fall back to the native language's lowest rung text.
  String glossFor(String nativeLang) {
    if (nativeLang == 'ko' && gloss.isNotEmpty) return gloss;
    final l = langs[nativeLang];
    if (l != null && l.rungs.isNotEmpty) {
      final r = l.rungs.first;
      return r.text[r.text.keys.first] ?? gloss;
    }
    return gloss;
  }
}

class LangLadder {
  final List<String> registers;
  final List<RungData> rungs;
  LangLadder(this.registers, this.rungs);

  factory LangLadder.fromJson(Map<String, dynamic> j) => LangLadder(
        ((j['registers'] ?? []) as List).cast<String>(),
        ((j['rungs'] ?? []) as List)
            .map((e) => RungData.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  /// Recommended "+1" rung for a user at [userLevel]. Uniform across languages:
  /// just rung-index + 1 (F4 resolved — no CEFR-string bookkeeping).
  int nextRungIndex(String userLevel) {
    var cur = 0;
    for (final r in rungs) {
      if (r.band == userLevel || r.band.split('-').contains(userLevel)) {
        cur = r.idx;
        break;
      }
    }
    final maxIdx = rungs.isEmpty ? 0 : rungs.last.idx;
    return (cur + 1).clamp(0, maxIdx);
  }
}

class RungData {
  final int idx;
  final String band;
  final Map<String, String> text; // register -> text
  final Map<String, String>? reading; // register -> reading (null for Latin scripts)
  RungData(this.idx, this.band, this.text, this.reading);

  factory RungData.fromJson(Map<String, dynamic> j) => RungData(
        j['idx'] as int,
        (j['band'] ?? '') as String,
        ((j['text'] ?? {}) as Map<String, dynamic>).map((k, v) => MapEntry(k, v as String)),
        j['reading'] == null
            ? null
            : (j['reading'] as Map<String, dynamic>).map((k, v) => MapEntry(k, v as String)),
      );
}

class Delta {
  final int from;
  final int to;
  final List<String> codes;
  Delta(this.from, this.to, this.codes);
  factory Delta.fromJson(Map<String, dynamic> j) =>
      Delta(j['from'] as int, j['to'] as int, ((j['codes'] ?? []) as List).cast<String>());
}
