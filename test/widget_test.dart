import 'package:flutter_test/flutter_test.dart';
import 'package:untitled/main.dart';

void main() {
  testWidgets('Parindey Partner app renders smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ParindeyPartnerApp());

    // Verify that the title is rendered
    expect(find.text('Parindey Partner'), findsOneWidget);
  });
}
