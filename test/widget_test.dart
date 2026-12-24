import 'package:flutter_test/flutter_test.dart';
import 'package:sg_cms/app.dart';

void main() {
  testWidgets('SgCmsApp builds without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const SgCmsApp());
    expect(find.byType(SgCmsApp), findsOneWidget);
  });
}
