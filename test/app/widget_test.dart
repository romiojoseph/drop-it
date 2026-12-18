import 'package:drop/app/app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('DropApp builds without crashing', (WidgetTester tester) async {
    // A builder override keeps the smoke test hermetic: it never constructs
    // HomeScreen and therefore never touches the Roaming AppData database.
    await tester.pumpWidget(const DropApp(homeBuilder: _placeholder));
    expect(find.byType(DropApp), findsOneWidget);
    expect(find.byKey(const Key('widget-test-home')), findsOneWidget);
  });
}

Widget _placeholder(BuildContext context) => const KeyedSubtree(
      key: Key('widget-test-home'),
      child: SizedBox(),
    );
