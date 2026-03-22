import 'package:flutter_test/flutter_test.dart';
import 'package:sparrow_mobile/app/app.dart';

void main() {
  testWidgets('renders five primary tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const SparrowMobileApp());
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Goals'), findsWidgets);
    expect(find.text('Insights'), findsWidgets);
    expect(find.text('Ledger'), findsWidgets);
    expect(find.text('More'), findsWidgets);
  });
}
