import 'package:court_mate/src/app/court_mate_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the operations dashboard at the root route', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: CourtMateApp()));
    await tester.pumpAndSettle();

    expect(find.text('Court Mate'), findsOneWidget);
    expect(find.text('Queue'), findsOneWidget);
    expect(find.text('Next Match'), findsOneWidget);
    expect(find.text('Active Courts'), findsOneWidget);
    expect(find.text('Rest'), findsOneWidget);
    expect(find.text('Court 1'), findsOneWidget);
    expect(find.text('Auto fill'), findsOneWidget);
    expect(find.text('Priority queue by tier'), findsOneWidget);
    expect(find.text('Game entries'), findsOneWidget);
    expect(find.text('0/0 games | New'), findsNothing);
    expect(find.text('0 games'), findsNothing);
    expect(find.text('M | 1 Tier | Queue'), findsNothing);
  });
}
