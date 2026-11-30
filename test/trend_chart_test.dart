import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamrokotha/features/analytics/presentation/analytics_widgets.dart';
import 'package:hamrokotha/shared/models/analytics_model.dart';

/// Guards the P0-9 TrendChart empty-points fix: an empty trend must render
/// an explanatory state instead of crashing on `points.first/last`.
void main() {
  testWidgets('empty trend renders an explanatory state', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: TrendChart(points: [])),
      ),
    );
    expect(find.textContaining('No activity yet'), findsOneWidget);
  });

  testWidgets('populated trend renders bars with range labels', (tester) async {
    final points = [
      TrendPoint(day: DateTime(2026, 10, 20), views: 4, inquiries: 1),
      TrendPoint(day: DateTime(2026, 10, 21), views: 10, inquiries: 3),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TrendChart(points: points)),
      ),
    );
    expect(find.text('Views'), findsOneWidget);
    expect(find.text('Inquiries'), findsOneWidget);
    expect(find.text('20/10'), findsOneWidget);
    expect(find.text('21/10'), findsOneWidget);
  });
}
