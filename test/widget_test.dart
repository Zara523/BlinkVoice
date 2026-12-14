
import 'package:flutter_test/flutter_test.dart';
import 'package:blinkvoice/main.dart';

void main() {
  testWidgets('BlinkVoice app launches successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const BlinkVoiceApp());

    expect(find.byType(BlinkVoiceApp), findsOneWidget);
  });
}
