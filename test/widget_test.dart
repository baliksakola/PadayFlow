import 'package:flutter_test/flutter_test.dart';
import 'package:padayflow/main.dart';

void main() {
  testWidgets('menu bawah berpindah halaman', (tester) async {
    await tester.pumpWidget(const PaDayFlowApp());
    expect(find.text('Beranda'), findsNWidgets(2));

    await tester.tap(find.text('Catatan'));
    await tester.pumpAndSettle();
    expect(find.text('Catatan'), findsNWidgets(2));
  });
}
