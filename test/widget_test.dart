






import 'package:flutter_test/flutter_test.dart';

import 'package:first_project/main.dart';

void main() {
  testWidgets('BagiRasa app smoke test', (WidgetTester tester) async {
    
    await tester.pumpWidget(const BagiRasaApp());
    await tester.pump();

    
    expect(find.text('Beranda'), findsWidgets);
  });
}

