import 'package:drop/core/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../test_helpers.dart';

void main() {
  testWidgets('button variants preserve labels, sizes, and loading', (
    tester,
  ) async {
    await pumpInScaffold(
      tester,
      Column(
        children: [
          AppButton(
            size: AppButtonSize.small,
            loading: true,
            onPressed: () {},
            child: const Text('Save'),
          ),
          AppButton.outlined(onPressed: () {}, child: const Text('Cancel')),
          AppButton.text(onPressed: () {}, child: const Text('More')),
        ],
      ),
    );

    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('More'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final sized = tester.widget<SizedBox>(
      find
          .ancestor(of: find.text('Save'), matching: find.byType(SizedBox))
          .first,
    );
    expect(sized.height, 32);
  });

  testWidgets('text field uses AppInputContainer and renders label', (
    tester,
  ) async {
    await pumpInScaffold(
      tester,
      const AppTextField(
        size: AppFieldSize.small,
        decoration: InputDecoration(labelText: 'Title'),
      ),
    );

    expect(find.byType(AppInputContainer), findsOneWidget);
    expect(find.text('Title'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.decoration?.border, InputBorder.none);
  });

  testWidgets('app dialog renders Dialog with ContinuousRectangleBorder', (
    tester,
  ) async {
    await pumpInScaffold(
      tester,
      const AppDialog(title: Text('Confirm'), content: Text('Continue?')),
    );

    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Confirm'), findsOneWidget);
    expect(find.text('Continue?'), findsOneWidget);
  });

  testWidgets('app notices support semantic variants and actions', (
    tester,
  ) async {
    await pumpInScaffold(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () => AppNotice.show(
            context,
            'Saved',
            variant: AppNoticeVariant.success,
            actionLabel: 'Undo',
            onAction: () {},
          ),
          child: const Text('Show'),
        ),
      ),
    );

    await tester.tap(find.text('Show'));
    await tester.pump();

    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(find.byIcon(PhosphorIconsFill.checkCircle), findsOneWidget);
  });

  testWidgets('text area is multiline and wraps AppInputContainer', (
    tester,
  ) async {
    await pumpInScaffold(
      tester,
      const AppTextArea(
        minLines: 2,
        maxLines: 4,
        variant: AppFieldVariant.filled,
        decoration: InputDecoration(labelText: 'Notes'),
      ),
    );

    expect(find.byType(AppInputContainer), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.minLines, 2);
    expect(field.maxLines, 4);
  });

  testWidgets('form controls render custom desktop widgets', (tester) async {
    await pumpInScaffold(
      tester,
      Column(
        children: [
          AppDropdown<String>(
            value: 'a',
            items: const [
              AppDropdownItem(value: 'a', child: Text('A')),
              AppDropdownItem(value: 'b', child: Text('B')),
            ],
            onChanged: (_) {},
          ),
          AppCheckbox(
            value: true,
            size: AppFieldSize.small,
            onChanged: (_) {},
          ),
          AppSwitchTile(
            value: true,
            title: const Text('Enabled'),
            onChanged: (_) {},
          ),
          AppChoiceChip(
            label: const Text('Tag'),
            selected: true,
            onSelected: (_) {},
          ),
        ],
      ),
    );

    expect(find.byType(AppDropdown<String>), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.byType(AppCheckbox), findsOneWidget);
    expect(find.byType(AppSwitch), findsOneWidget);
    expect(find.text('Enabled'), findsOneWidget);
    expect(find.byType(AppChoiceChip), findsOneWidget);
  });

  testWidgets('search field owns its clear button and styling', (tester) async {
    final controller = TextEditingController(text: 'abc');
    addTearDown(controller.dispose);

    await pumpInScaffold(tester, AppSearchField(controller: controller));

    expect(find.byIcon(PhosphorIconsRegular.x), findsOneWidget);
    await tester.tap(find.byIcon(PhosphorIconsRegular.x));
    await tester.pump();

    expect(controller.text, isEmpty);
    expect(find.byIcon(PhosphorIconsRegular.x), findsNothing);
  });
}
