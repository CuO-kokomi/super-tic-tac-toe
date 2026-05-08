import 'package:flutter_test/flutter_test.dart';
import 'package:super_tic_tac_toe/app.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const SuperTicTacToeApp());
    expect(find.text('Super 井字棋'), findsOneWidget);
  });
}
