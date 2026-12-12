import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rupa_saku_clay/main.dart';

void main() {
  testWidgets('Smoke test beranda Rupa Saku Clay', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: RupaSakuApp()));
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}