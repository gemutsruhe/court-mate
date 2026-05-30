import 'package:court_mate/src/app/court_mate_app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the home screen at the root route', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CourtMateApp()));
    await tester.pumpAndSettle();

    expect(find.text('Court Mate'), findsOneWidget);
    expect(find.text('Ready for your next match'), findsOneWidget);
    expect(find.textContaining('feature-first structure'), findsOneWidget);
  });
}
