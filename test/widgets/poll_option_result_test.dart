import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_polls/simple_polls.dart';
import 'package:simple_polls/widgets/poll_expressive.dart';
import 'package:simple_polls/widgets/poll_option_result.dart';
import 'package:simple_polls/widgets/poll_progress_bar.dart';

Widget _result({
  required StyleVariant variant,
  String label = 'Option A',
  double? percentage = 0.5,
  bool isSelected = false,
  bool isLeading = false,
  PollLocale locale = PollLocale.en,
  TextDirection textDirection = TextDirection.ltr,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Directionality(
        textDirection: textDirection,
        child: PollOptionResult(
          label: label,
          percentage: percentage,
          isSelected: isSelected,
          isLeading: isLeading,
          style: PollStyle(variant: variant),
          locale: locale,
        ),
      ),
    ),
  );
}

Finder _badge(RoundedPolygon shape) => find.byWidgetPredicate(
  (widget) => widget is PollShapeBadge && widget.shape == shape,
);

void main() {
  for (final variant in StyleVariant.values) {
    testWidgets('renders label and computed percentage (${variant.name})', (
      tester,
    ) async {
      await tester.pumpWidget(_result(variant: variant, isSelected: true));
      await tester.pumpAndSettle();

      expect(find.text('Option A'), findsOneWidget);
      expect(find.text('50.0%'), findsOneWidget);
    });

    testWidgets('wraps long labels instead of truncating them '
        '(${variant.name})', (tester) async {
      final label = 'A very long option label ' * 10;
      await tester.pumpWidget(_result(variant: variant, label: label));
      await tester.pumpAndSettle();

      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(
        tester.getSize(find.text(label)).height,
        greaterThan(paragraph.preferredLineHeight * 2),
      );
      if (variant == StyleVariant.material3) {
        expect(
          tester.getSize(find.byType(PollProgressBar)).height,
          greaterThan(tester.getSize(find.text(label)).height),
          reason: 'the bar stretches behind every wrapped line',
        );
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('leaves out the bar and number when the share is unknown '
        '(${variant.name})', (tester) async {
      await tester.pumpWidget(
        _result(variant: variant, percentage: null, isSelected: true),
      );
      expect(find.text('Option A'), findsOneWidget);
      expect(find.byType(PollProgressBar), findsNothing);
      expect(find.textContaining('%'), findsNothing);
    });

    testWidgets('formats the percentage for the locale (${variant.name})', (
      tester,
    ) async {
      await tester.pumpWidget(
        _result(variant: variant, percentage: 1 / 3, locale: PollLocale.de),
      );
      expect(find.text('33,3\u00A0%'), findsOneWidget);
    });

    testWidgets('screen readers get the whole result as one item '
        '(${variant.name})', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_result(variant: variant, isSelected: true));
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel('Option A\nSelected\n50.0%'),
        findsOneWidget,
      );
      semantics.dispose();
    });
  }

  testWidgets('material3 shows a check icon only when selected', (
    tester,
  ) async {
    await tester.pumpWidget(_result(variant: StyleVariant.material3));
    expect(find.byIcon(Icons.check_circle), findsNothing);

    await tester.pumpWidget(
      _result(variant: StyleVariant.material3, isSelected: true),
    );
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('material3 mirrors its padding in right-to-left layouts', (
    tester,
  ) async {
    Future<List<double>> insets(TextDirection direction) async {
      await tester.pumpWidget(
        _result(
          variant: StyleVariant.material3,
          isSelected: true,
          textDirection: direction,
        ),
      );
      final bar = tester.getRect(find.byType(PollProgressBar));
      final label = tester.getRect(find.text('Option A'));
      final check = tester.getRect(find.byIcon(Icons.check_circle));
      return direction == TextDirection.ltr
          ? [label.left - bar.left, check.left - label.right]
          : [bar.right - label.right, label.left - check.right];
    }

    for (final direction in TextDirection.values) {
      expect(await insets(direction), everyElement(moreOrLessEquals(10)));
    }
  });

  testWidgets('material3 check follows the theme', (tester) async {
    await tester.pumpWidget(
      _result(variant: StyleVariant.material3, isSelected: true),
    );
    final check = find.byIcon(Icons.check_circle);
    expect(
      tester.widget<Icon>(check).color,
      Theme.of(tester.element(check)).colorScheme.primary,
    );
  });

  testWidgets('expressive shows shape badges for selected and leading', (
    tester,
  ) async {
    await tester.pumpWidget(_result(variant: StyleVariant.material3Expressive));
    expect(_badge(PollOptionResult.selectedBadgeShape), findsNothing);
    expect(_badge(PollOptionResult.leadingBadgeShape), findsNothing);

    await tester.pumpWidget(
      _result(
        variant: StyleVariant.material3Expressive,
        isSelected: true,
        isLeading: true,
      ),
    );
    expect(_badge(PollOptionResult.selectedBadgeShape), findsOneWidget);
    expect(_badge(PollOptionResult.leadingBadgeShape), findsOneWidget);
  });
}
