// Basic Flutter widget test for PhishGuard.

import 'package:flutter_test/flutter_test.dart';
import 'package:phish_guard/main.dart';

void main() {
  testWidgets('PhishGuard app sanity test', (WidgetTester tester) async {
    expect(MyApp, isNotNull);
  });
}
