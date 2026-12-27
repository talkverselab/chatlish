import 'package:flutter/material.dart';

import '../../services/account_service.dart';
import '../../services/people_service.dart';
import '../../theme/app_colors.dart';
import 'exchange_strings.dart';
import 'person_widgets.dart';

/// 채팅 탭 맨 위의 대화 요청함(2026-12-27) — 받은 인사(첫 문장 포함)에 그 자리에서 답하면 방이 열린다.
/// 그 아래에 내가 보내고 답을 기다리는 인사를 접어 둔다. 받은 인사는 누구에게나 보인다(전에는 chatlish+).
class HelloRequests extends StatefulWidget {
  const HelloRequests({super.key});

  @override
  State<HelloRequests> createState() => _HelloRequestsState();
}

class _HelloRequestsState extends State<HelloRequests> {
  List<Person> _in = const [], _out = const [];
  int _seenCount = -1;
  bool _busy = false, _showSent = false;

  @override
  void initState() {
    super.initState();
    people.addListener(_onPeople);
    _load();
  }

  @override
  void dispose() {
    people.removeListener(_onPeople);
    super.dispose();
  }

  // 받은 인사 수(서버가 방 목록과 함께 준다)가 바뀌면 다시 읽는다.
  void _onPeople() {
    if (people.likesMe != _seenCount) _load();
  }

  Future<void> _load() async {
    if (_busy || !account.peopleEnabled || !people.hasProfile) return;
    _busy = true;
    _seenCount = people.likesMe;
    try {
      final r = await people.likesMeList();
      final sent = await people.sentHellos().catchError((_) => const <Person>[]); // 옛 서버에는 이 경로가 없다
      if (mounted) {
        setState(() {
          _in = r.$2 ?? const [];
          _out = sent;
        });
      }
      _seenCount = people.likesMe;
    } on PeopleError {
      // 목록을 못 읽어도 채팅 탭은 그대로 보인다.
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_in.isEmpty && _out.isEmpty) return const SizedBox.shrink();
    return Container(
      key: const ValueKey('hello_requests'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 6),
      decoration: BoxDecoration(color: AppColors.tealSoft, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_in.isNotEmpty) ...[
          Row(children: [
            const Icon(Icons.waving_hand_rounded, size: 16, color: AppColors.tealDeep),
            const SizedBox(width: 6),
            Text(EX.requests(_in.length), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(width: 8),
            Flexible(child: Text(EX.requestsSub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.inkSoft))),
          ]),
          for (final p in _in) PersonRow(person: p, onChanged: _load),
        ],
        if (_out.isNotEmpty)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _showSent = !_showSent),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Text('${EX.sentTitle} ${_out.length}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.inkSoft)),
                Icon(_showSent ? Icons.expand_less_rounded : Icons.expand_more_rounded, size: 18, color: AppColors.inkSoft),
              ]),
            ),
          ),
        if (_showSent)
          for (final p in _out) PersonRow(person: p, onChanged: _load),
      ]),
    );
  }
}
