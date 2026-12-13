import 'dart:convert';

import 'package:http/http.dart' as http;

/// Chatlish 앱 API(talkverse.uk Worker 프록시) 공용 클라이언트.
///
/// 외부 LLM 키는 APK 에 굽지 않는다 — 앱은 이 프록시만 부르고 키는 Worker 시크릿에 있다.
///   --dart-define=CHAT_ENDPOINT=https://talkverse.uk/api   (기본값)
///   --dart-define=CHATLISH_APP_KEY=...                      (선택, Worker APP_KEY 와 동일)
class ChatlishApi {
  ChatlishApi._();

  static const endpoint =
      String.fromEnvironment('CHAT_ENDPOINT', defaultValue: 'https://talkverse.uk/api');
  static const appKey = String.fromEnvironment('CHATLISH_APP_KEY');

  /// 익명 기기 계정(AccountService 가 채운다). 있으면 모든 요청에 실어 서버가 구독·한도를 계정별로 본다.
  static String? accountId;
  static String? accountToken;

  /// 나이대·성별(선택 입력, 폰에만 저장). 대화·찾기 요청에 실어 보내면 서버가 계정 번호 없는 묶음별 합계에만 더한다.
  static String segAge = '', segSex = '';
  static Map<String, dynamic> _withSeg(String path, Map<String, dynamic> body) =>
      (segAge.isEmpty && segSex.isEmpty) || !(path.startsWith('/chat') || path == '/event')
          ? body
          : {...body, 'seg': {'age': segAge, 'sex': segSex}};

  static Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body0, {
    Duration timeout = const Duration(seconds: 40),
  }) async {
    final body = _withSeg(path, body0);
    final res = await http
        .post(
          Uri.parse('$endpoint$path'),
          headers: {
            'Content-Type': 'application/json',
            if (appKey.isNotEmpty) 'X-App-Key': appKey,
            if (accountId != null && accountToken != null) ...{
              'X-Account': accountId!,
              'X-Token': accountToken!,
            },
          },
          body: jsonEncode(body),
        )
        .timeout(timeout);
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw http.ClientException('chatlish $path ${res.statusCode}: ${json['error'] ?? res.body}');
    }
    return json;
  }

  /// 횟수만 세는 사건(구독 화면 열기·관심 표시). 실패해도 조용히 넘어간다.
  static void logEvent(String kind, [Map<String, dynamic> extra = const {}]) {
    if (accountId == null) return;
    post('/event', {...extra, 'kind': kind, 'tz': DateTime.now().timeZoneOffset.inMinutes}, timeout: const Duration(seconds: 10))
        .then((_) {}, onError: (_) {});
  }

  /// 스트리밍 요청(SSE): 서버가 보내는 사건을 하나씩 내준다({d: 조각} … {done: true, reply}).
  /// 첫 사건이 [firstTimeout] 안에 안 오거나 서버가 스트림을 못 주면 던진다 — 부르는 쪽이 일반 요청으로 다시 청한다.
  static Stream<Map<String, dynamic>> postStream(String path, Map<String, dynamic> body,
      {Duration firstTimeout = const Duration(seconds: 20)}) async* {
    final client = http.Client();
    try {
      final req = http.Request('POST', Uri.parse('$endpoint$path'))
        ..headers.addAll({
          'Content-Type': 'application/json',
          'Accept': 'text/event-stream',
          if (appKey.isNotEmpty) 'X-App-Key': appKey,
          if (accountId != null && accountToken != null) ...{'X-Account': accountId!, 'X-Token': accountToken!},
        })
        ..body = jsonEncode(_withSeg(path, body));
      final res = await client.send(req).timeout(firstTimeout);
      if (res.statusCode != 200 || !(res.headers['content-type'] ?? '').contains('event-stream')) {
        throw http.ClientException('chatlish $path ${res.statusCode}: no stream');
      }
      await for (final line
          in res.stream.transform(utf8.decoder).transform(const LineSplitter()).timeout(const Duration(seconds: 30))) {
        if (!line.startsWith('data:')) continue;
        final m = jsonDecode(line.substring(5).trim());
        if (m is Map<String, dynamic>) yield m;
      }
    } finally {
      client.close();
    }
  }
}
