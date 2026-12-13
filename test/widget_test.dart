import 'package:alannah/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('keypad computes 7 + 8 = 15', (tester) async {
    final handle = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(AlannahApp(prefs: prefs, localeTag: 'en_US'));
    await tester.pump();

    expect(find.text('ALANNAH'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('7'));
    await tester.tap(find.bySemanticsLabel('plus'));
    await tester.tap(find.bySemanticsLabel('8'));
    await tester.tap(find.bySemanticsLabel('equals'));
    await tester.pumpAndSettle();
    expect(find.text('15'), findsWidgets);
    handle.dispose();
  });
}
