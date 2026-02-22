import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:botanika/main.dart';

void main() {
  testWidgets('BotanikaApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const BotanikaApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
