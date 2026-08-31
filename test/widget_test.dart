import 'dart:io';
import 'package:dayflow/models/task.dart';
import 'package:dayflow/screens/about_screen.dart';
import 'package:dayflow/screens/privacy_policy_screen.dart';
import 'package:dayflow/theme/app_theme.dart';
import 'package:dayflow/widgets/completion_ring.dart';
import 'package:dayflow/widgets/empty_state.dart';
import 'package:dayflow/widgets/task_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Verify strictly NO StatefulWidget exists in lib/', () {
    final libDir = Directory('lib');
    final dartFiles = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));

    for (final file in dartFiles) {
      final content = file.readAsStringSync();
      // Ensure no class extends StatefulWidget
      final hasStateful = content.contains('extends StatefulWidget');
      expect(
        hasStateful,
        isFalse,
        reason: 'File ${file.path} contains a StatefulWidget, which violates the architectural constraint!',
      );
    }
  });

  testWidgets('AboutScreen renders with DayFlow branding and privacy notice', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme(),
        home: const AboutScreen(),
      ),
    );

    expect(find.text('DayFlow'), findsOneWidget);
    expect(find.text('Plan your day, see it flow.'), findsOneWidget);
    expect(find.text('100% Offline & Private'), findsOneWidget);
    expect(
      find.text('All your data stays on this device. Nothing is collected or transmitted.'),
      findsOneWidget,
    );
  });

  testWidgets('EmptyState renders icon, title and action', (WidgetTester tester) async {
    bool actionTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyState(
            icon: Icons.checklist_rounded,
            title: 'No Tasks',
            message: 'All tasks completed!',
            actionLabel: 'Add Task',
            onAction: () => actionTapped = true,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('No Tasks'), findsOneWidget);
    expect(find.text('All tasks completed!'), findsOneWidget);
    expect(find.text('Add Task'), findsOneWidget);

    await tester.tap(find.text('Add Task'));
    expect(actionTapped, isTrue);
  });

  testWidgets('CompletionRing renders percentage and fractions', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CompletionRing(
            completed: 3,
            total: 4,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('75%'), findsOneWidget);
    expect(find.text('3 of 4'), findsOneWidget);
  });

  testWidgets('TaskCard displays task title, priority, and toggles', (WidgetTester tester) async {
    bool toggled = false;
    const task = Task(
      id: '1',
      title: 'Review Quarterly Budget',
      priority: Priority.high,
      date: '2026-08-28',
      isCompleted: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme(),
        home: Scaffold(
          body: TaskCard(
            task: task,
            onToggle: (val) => toggled = true,
            onTap: () {},
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('Review Quarterly Budget'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);

    // Tap checkbox (the inner InkWell)
    await tester.tap(find.byType(InkWell).last);
    expect(toggled, isTrue);
  });

  testWidgets('PrivacyPolicyScreen renders all privacy policy sections', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme(),
        home: const PrivacyPolicyScreen(),
      ),
    );

    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Your Privacy is Absolute'), findsOneWidget);
    expect(find.text('1. 100% Offline-First Storage'), findsOneWidget);
    expect(find.text('2. Zero Data Collection & Tracking'), findsOneWidget);
  });
}
