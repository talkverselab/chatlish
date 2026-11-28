import 'package:flutter_test/flutter_test.dart';

import 'package:talkverse/main.dart';

void main() {
  testWidgets('App boots to the welcome screen', (WidgetTester tester) async {
    await tester.pumpWidget(const TalkverseApp());
    expect(find.text('시작하기'), findsOneWidget);
  });
}
