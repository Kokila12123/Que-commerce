import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:take_my_trash/main.dart';
import 'package:take_my_trash/utils/theme_controller.dart';
import 'package:take_my_trash/pages/role_selection_page.dart';

void main() {
  testWidgets('Toggling theme preserves navigation stack', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const TakeMyTrashApp());
    await tester.pumpAndSettle();

    expect(find.byType(RoleSelectionPage), findsOneWidget);

    final context = tester.element(find.byType(RoleSelectionPage));
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const Scaffold(body: Text('Test Detail Page')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Test Detail Page'), findsOneWidget);
    expect(find.byType(RoleSelectionPage), findsNothing);

    ThemeController.instance.toggleTheme(false);
    await tester.pumpAndSettle();

    expect(find.text('Test Detail Page'), findsOneWidget);
    expect(find.byType(RoleSelectionPage), findsNothing);
  });
}
