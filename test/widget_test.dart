import 'package:flutter_test/flutter_test.dart';
import 'package:uvida/main.dart';

void main() {
  testWidgets('UVIDA abre bien', (WidgetTester tester) async {
    await tester.pumpWidget(const UvidaApp());
    expect(find.text('UVIDA'), findsWidgets);
  });
}