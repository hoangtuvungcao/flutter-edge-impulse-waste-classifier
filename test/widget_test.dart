import 'package:flutter_test/flutter_test.dart';
import 'package:waste_classifier/main.dart';

void main() {
  testWidgets('App renders home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const WasteClassifierApp());
    expect(find.text('Phân Loại Rác Thải'), findsOneWidget);
  });
}
