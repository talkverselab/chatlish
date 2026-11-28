import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/ladder_repository.dart';

/// Result of a retrieval: which meaning the user's draft maps to, and how
/// confident we are. [meaningId] is null when nothing clears the threshold
/// (out-of-cluster → no ladder shown, draft logged for offline clustering).
class LadderMatch {
  final int? meaningId;
  final double score;
  final String engine;
  const LadderMatch(this.meaningId, this.score, this.engine);

  bool get hit => meaningId != null;
}

/// Swappable **retrieval** backend — the F2 piece from the data-room reviews.
///
/// The chat only ever calls this interface to turn a free draft into a
/// `meaning_id`, so we can move from the prototype rotation → a hosted
/// `/ladder/match` (bge-m3 embed + cosine over `meaning_vectors.f32`) →
/// on-device matching, without touching any UI. Mirrors [Translation.active].
abstract class LadderService {
  String get engineLabel;

  /// Map a target-language [draft] to a meaning. [targetLang] lets the backend
  /// pick the right rung set; the embedder itself is multilingual (bge-m3).
  Future<LadderMatch> match(String draft, {required String targetLang});
}

/// Global selector — flip via `--dart-define=LADDER_BACKEND=mock|http|local`.
///
/// Tiers, matching the retrieval spec in `_REVIEW4_to_data_room.md`:
///  1) [MockLadderService]  — prototype rotation, zero infra (default)
///  2) [HttpLadderService]  — POST /ladder/match (server bge-m3 + ANN)
///  3) [LocalLadderService] — on-device centroids + embedder (post-launch)
class Ladder {
  Ladder._();

  static LadderService active = _resolveFromEnv();

  /// Below this top-1 cosine the draft is treated as out-of-cluster.
  /// Default = the burst manifest's calibrated τ (0.866, bge-m3 mean-pool);
  /// override with `--dart-define=LADDER_TAU=0.8` if the server recalibrates.
  static final double threshold = double.tryParse(
          const String.fromEnvironment('LADDER_TAU', defaultValue: '')) ??
      0.866;

  static LadderService _resolveFromEnv() {
    const backend = String.fromEnvironment('LADDER_BACKEND', defaultValue: 'mock');
    switch (backend) {
      case 'http':
        return HttpLadderService();
      case 'local':
        return LocalLadderService();
      default:
        return MockLadderService();
    }
  }
}

/// Prototype backend. No embedding index ships in the sample asset, so we can't
/// truly match a draft → meaning yet (review F2). Instead we rotate through the
/// loaded meanings, advancing on each call so the ladder still visibly changes
/// per turn. Returns a stable id so the panel can build a real suggestion.
class MockLadderService implements LadderService {
  int _cursor = 0;

  @override
  String get engineLabel => 'mock';

  @override
  Future<LadderMatch> match(String draft, {required String targetLang}) async {
    await Future<void>.delayed(const Duration(milliseconds: 120)); // feel of work
    final repo = LadderRepository.instance;
    if (repo.length == 0) return const LadderMatch(null, 0, 'mock');
    final m = repo.meaningAt(_cursor++);
    return LadderMatch(m.meaningId, 1.0, engineLabel);
  }
}

/// Live retrieval against the serving endpoint described in _REVIEW4:
/// the server embeds [draft] with bge-m3 and returns the nearest meaning by
/// cosine over `meaning_vectors.f32`. Set with
/// `--dart-define=LADDER_ENDPOINT=https://.../ladder/match`.
class HttpLadderService implements LadderService {
  HttpLadderService({String? endpoint})
      : endpoint = endpoint ??
            const String.fromEnvironment('LADDER_ENDPOINT',
                defaultValue: 'http://localhost:8000/ladder/match');

  final String endpoint;

  @override
  String get engineLabel => '/ladder/match';

  @override
  Future<LadderMatch> match(String draft, {required String targetLang}) async {
    final res = await http.post(
      Uri.parse(endpoint),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'draft': draft, 'target_lang': targetLang}),
    );
    if (res.statusCode != 200) {
      throw http.ClientException('ladder ${res.statusCode}: ${res.body}');
    }
    final json = jsonDecode(res.body) as Map<String, dynamic>;
    final score = (json['score'] as num?)?.toDouble() ?? 0;
    final id = json['meaning_id'] as int?;
    // Server may already gate; enforce the threshold client-side too.
    return LadderMatch(score >= Ladder.threshold ? id : null, score, engineLabel);
  }
}

/// On-device retrieval (post-launch / offline). Ships the centroids
/// (`meaning_vectors.f32`) and a quantized embedder so matching works with no
/// network. Stubbed until the burst produces the vectors — wire the embedder +
/// cosine here without changing any caller.
class LocalLadderService implements LadderService {
  @override
  String get engineLabel => 'on-device';

  @override
  Future<LadderMatch> match(String draft, {required String targetLang}) async {
    throw UnimplementedError(
        'LocalLadderService needs meaning_vectors.f32 + an on-device bge-m3 embedder');
  }
}
