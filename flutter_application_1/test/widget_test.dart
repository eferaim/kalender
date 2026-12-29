// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('format helpers', () {
    expect(two(7), '07');
    expect(jam(DateTime(2026, 1, 2, 8, 5)), '08.05');
  });

  test('events tolerate malformed data', () {
    final ev = Ev({
      'title': 123,
      'start': 'not-a-date',
      'end': 'not-a-date',
      'cal': 'blue',
      'done': ['x', 7],
    });

    expect(ev.title, '(Tanpa judul)');
    expect(ev.color, red);
    expect(ev.done, ['x']);
  });

  test('weekly recurrence stays on the same weekday', () {
    final ev = Ev({
      'title': 'Mingguan',
      'start': DateTime(2026, 1, 5).toIso8601String(),
      'end': DateTime(2026, 1, 5).toIso8601String(),
      'repeat': 2,
    });

    expect(ev.on(DateTime(2026, 1, 12)), isTrue);
    expect(ev.on(DateTime(2026, 1, 13)), isFalse);
  });

  testWidgets('app builds and shows calendar navigation', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(ValueListenableBuilder<ThemeMode>(
      valueListenable: themeMode,
      builder: (context, mode, child) => MaterialApp(
        themeMode: mode,
        theme: theme(Brightness.light),
        darkTheme: theme(Brightness.dark),
        home: const Home(),
      ),
    ));
    await tester.pump();

    expect(find.text('Hari Ini'), findsOneWidget);
    expect(find.text('Kalender'), findsOneWidget);
  });
}