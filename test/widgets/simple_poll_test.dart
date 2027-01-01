import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_polls/simple_polls.dart';
import 'package:simple_polls/widgets/poll_expressive.dart';
import 'package:simple_polls/widgets/poll_option_button.dart';
import 'package:simple_polls/widgets/poll_option_result.dart';
import 'package:simple_polls/widgets/poll_progress_bar.dart';

/// A tiny host-app stand-in that owns [Poll]/[PollVote] state the way a real
/// app would, since [SimplePoll] is a fully controlled widget.
class _PollHarness extends StatefulWidget {
  const _PollHarness({
    super.key,
    required this.initialPoll,
    this.initialVote,
    this.style = const PollStyle(),
    this.onSubmit,
  });

  final Poll<int> initialPoll;
  final PollVote<int>? initialVote;
  final PollStyle style;

  /// Awaited before the vote is applied, like a network call.
  final Future<void> Function()? onSubmit;

  @override
  State<_PollHarness> createState() => _PollHarnessState();
}

class _PollHarnessState extends State<_PollHarness> {
  late Poll<int> poll = widget.initialPoll;
  late PollVote<int>? vote = widget.initialVote;
  List<int>? lastSubmittedIds;

  @override
  Widget build(BuildContext context) {
    return SimplePoll<int>(
      poll: poll,
      vote: vote,
      style: widget.style,
      onVoteChanged: (newVote) async {
        await widget.onSubmit?.call();
        setState(() {
          poll = poll.withVoteApplied(previousVote: vote, newVote: newVote);
          vote = newVote;
          lastSubmittedIds = newVote?.selectedOptionIds.toList();
        });
      },
    );
  }
}

Widget _app(Widget child, {bool disableAnimations = false}) {
  return MaterialApp(
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(disableAnimations: disableAnimations),
      child: app!,
    ),
    home: Scaffold(body: child),
  );
}

final _optionButtons = find.byType(PollOptionButton);
final _voteButton = find.widgetWithText(ElevatedButton, 'Vote');

Finder _badges(RoundedPolygon shape) => find.byWidgetPredicate(
  (widget) => widget is PollShapeBadge && widget.shape == shape,
);

void main() {
  for (final variant in StyleVariant.values) {
    group(variant.name, () {
      final style = PollStyle(variant: variant);

      testWidgets('shows option buttons before voting, results after', (
        tester,
      ) async {
        final key = GlobalKey<_PollHarnessState>();
        final poll = Poll<int>(
          title: 'Question?',
          endsAt: DateTime.now().toUtc().add(const Duration(days: 1)),
          options: const [
            PollOption(id: 1, label: 'Option A'),
            PollOption(id: 2, label: 'Option B'),
          ],
        );

        await tester.pumpWidget(
          _app(_PollHarness(key: key, initialPoll: poll, style: style)),
        );

        expect(_optionButtons, findsNWidgets(2));

        await tester.tap(find.text('Option A'));
        await tester.pumpAndSettle();

        expect(_optionButtons, findsNothing);
        expect(key.currentState!.vote, const PollVote({1}));
        expect(key.currentState!.poll.totalVotes, 1);
      });

      testWidgets('does not crash and stays votable when endsAt is omitted', (
        tester,
      ) async {
        final key = GlobalKey<_PollHarnessState>();
        const poll = Poll<int>(
          title: 'Question?',
          options: [PollOption(id: 1, label: 'Option A')],
        );

        await tester.pumpWidget(
          _app(_PollHarness(key: key, initialPoll: poll, style: style)),
        );

        expect(_optionButtons, findsOneWidget);

        await tester.tap(find.text('Option A'));
        await tester.pumpAndSettle();

        expect(key.currentState!.vote, isNotNull);
      });

      testWidgets('multi-select poll toggles options and submits on Vote', (
        tester,
      ) async {
        final key = GlobalKey<_PollHarnessState>();
        final poll = Poll<int>(
          title: 'Question?',
          endsAt: DateTime.now().toUtc().add(const Duration(days: 1)),
          allowsMultipleAnswers: true,
          options: const [
            PollOption(id: 1, label: 'Option A'),
            PollOption(id: 2, label: 'Option B'),
          ],
        );

        await tester.pumpWidget(
          _app(_PollHarness(key: key, initialPoll: poll, style: style)),
        );

        // Vote button is disabled until an option is toggled.
        expect(tester.widget<ElevatedButton>(_voteButton).enabled, isFalse);

        await tester.tap(find.text('Option A'));
        await tester.tap(find.text('Option B'));
        await tester.pump();

        expect(key.currentState!.vote, isNull);
        expect(tester.widget<ElevatedButton>(_voteButton).enabled, isTrue);

        await tester.tap(find.text('Vote'));
        await tester.pumpAndSettle();

        expect(key.currentState!.vote, const PollVote({1, 2}));
        expect(key.currentState!.poll.totalVotes, 2);
        expect(key.currentState!.lastSubmittedIds, containsAll([1, 2]));
      });

      testWidgets(
        'undoing a multi-select vote keeps the previous choices toggled',
        (tester) async {
          final key = GlobalKey<_PollHarnessState>();
          final poll = Poll<int>(
            title: 'Question?',
            endsAt: DateTime.now().toUtc().add(const Duration(days: 1)),
            allowsMultipleAnswers: true,
            isEditable: true,
            options: const [
              PollOption(id: 1, label: 'Option A'),
              PollOption(id: 2, label: 'Option B'),
            ],
          );

          await tester.pumpWidget(
            _app(_PollHarness(key: key, initialPoll: poll, style: style)),
          );

          await tester.tap(find.text('Option A'));
          await tester.tap(find.text('Option B'));
          await tester.pump();
          await tester.tap(find.text('Vote'));
          await tester.pumpAndSettle();

          expect(_optionButtons, findsNothing);

          await tester.tap(find.text('undo'));
          await tester.pumpAndSettle();

          expect(key.currentState!.vote, isNull);
          expect(key.currentState!.poll.totalVotes, 0);

          // Both options should still be pre-selected instead of resetting empty.
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is PollOptionButton && widget.isSelected == true,
            ),
            findsNWidgets(2),
          );
          expect(tester.widget<ElevatedButton>(_voteButton).enabled, isTrue);

          await tester.tap(find.text('Vote'));
          await tester.pumpAndSettle();

          expect(key.currentState!.vote, const PollVote({1, 2}));
        },
      );

      testWidgets('fits a narrow screen at 200% text size', (tester) async {
        final poll = Poll<int>(
          title: 'Which of these long option labels do you like best?',
          endsAt: DateTime.now().toUtc().add(const Duration(days: 1)),
          isEditable: true,
          options: const [
            PollOption(
              id: 1,
              label: 'A fairly long first option',
              voteCount: 3,
            ),
            PollOption(id: 2, label: 'Second', voteCount: 3),
          ],
        );

        for (final vote in [
          null,
          const PollVote<int>({1}),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, app) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(2)),
                child: app!,
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Center(
                    child: SizedBox(
                      width: 320,
                      child: _PollHarness(
                        key: UniqueKey(),
                        initialPoll: poll,
                        initialVote: vote,
                        style: style,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    });
  }

  group('material3Expressive', () {
    testWidgets('result rows are as tall as the option buttons', (
      tester,
    ) async {
      final poll = Poll<int>(
        title: 'Question?',
        endsAt: DateTime.now().toUtc().add(const Duration(days: 1)),
        options: const [
          PollOption(id: 1, label: 'Option A', voteCount: 1),
          PollOption(id: 2, label: 'Option B'),
        ],
      );

      await tester.pumpWidget(_app(_PollHarness(initialPoll: poll)));
      final buttonHeight = tester.getSize(_optionButtons.first).height;

      await tester.tap(find.text('Option A'));
      await tester.pumpAndSettle();

      for (final row in tester.widgetList(find.byType(PollOptionResult))) {
        expect(
          tester.getSize(find.byWidget(row)).height,
          moreOrLessEquals(buttonHeight, epsilon: 0.5),
        );
      }
    });
    testWidgets('badges the user\'s pick and every leading option', (
      tester,
    ) async {
      final poll = Poll<int>(
        title: 'Question?',
        endsAt: DateTime.now().toUtc().add(const Duration(days: 1)),
        options: const [
          PollOption(id: 1, label: 'Option A', voteCount: 4),
          PollOption(id: 2, label: 'Option B', voteCount: 2),
          PollOption(id: 3, label: 'Option C', voteCount: 4),
        ],
      );

      await tester.pumpWidget(
        _app(_PollHarness(initialPoll: poll, initialVote: const PollVote({2}))),
      );
      await tester.pumpAndSettle();

      expect(_badges(PollOptionResult.leadingBadgeShape), findsNWidgets(2));
      expect(_badges(PollOptionResult.selectedBadgeShape), findsOneWidget);
    });

    testWidgets('shows no leading badge when nobody has voted', (tester) async {
      final poll = Poll<int>(
        title: 'Question?',
        endsAt: DateTime.now().toUtc().subtract(const Duration(days: 1)),
        options: const [
          PollOption(id: 1, label: 'Option A'),
          PollOption(id: 2, label: 'Option B'),
        ],
      );

      await tester.pumpWidget(_app(_PollHarness(initialPoll: poll)));
      await tester.pumpAndSettle();

      expect(find.byType(PollOptionResult), findsNWidgets(2));
      expect(_badges(PollOptionResult.leadingBadgeShape), findsNothing);
    });

    for (final disableAnimations in [false, true]) {
      testWidgets('shows a shape loader while the vote submits '
          '(disableAnimations: $disableAnimations)', (tester) async {
        final submit = Completer<void>();
        final poll = Poll<int>(
          title: 'Question?',
          endsAt: DateTime.now().toUtc().add(const Duration(days: 1)),
          options: const [
            PollOption(id: 1, label: 'Option A'),
            PollOption(id: 2, label: 'Option B'),
          ],
        );

        await tester.pumpWidget(
          _app(
            _PollHarness(initialPoll: poll, onSubmit: () => submit.future),
            disableAnimations: disableAnimations,
          ),
        );

        await tester.tap(find.text('Option A'));
        await tester.pump();

        expect(find.byType(PollShapeLoader), findsOneWidget);

        // The loader holds its first shape only when animations are off.
        await tester.pump(const Duration(seconds: 1));
        final loaderBox = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byType(PollShapeLoader),
            matching: find.byType(DecoratedBox),
          ),
        );
        final shape = (loaderBox.decoration as ShapeDecoration).shape;
        expect(
          shape is MaterialShapeBorder &&
              shape.shape == PollShapeLoader.shapes.first,
          disableAnimations,
        );
        submit.complete();
        await tester.pumpAndSettle();

        expect(find.byType(PollShapeLoader), findsNothing);
        expect(find.byType(PollOptionResult), findsNWidgets(2));
      });
    }
  });

  group('switching polls', () {
    Poll<int> poll({
      Object? id,
      String title = 'Question?',
      String label = 'Yes',
      bool multiple = true,
    }) => Poll<int>(
      id: id,
      title: title,
      allowsMultipleAnswers: multiple,
      options: [
        PollOption(id: 0, label: label),
        const PollOption(id: 1, label: 'No'),
      ],
    );

    Widget build(Poll<int> poll, PollVoteChanged<int> onVoteChanged) => _app(
      SimplePoll<int>(poll: poll, vote: null, onVoteChanged: onVoteChanged),
    );

    final cases = <(String, Poll<int>, Poll<int>, bool)>[
      ('another id drops picks', poll(id: 'a'), poll(id: 'b'), false),
      (
        'the same id keeps picks when the text changes',
        poll(id: 'a'),
        poll(id: 'a', title: 'Edited?', label: 'Yep'),
        true,
      ),
      ('no id, another title drops picks', poll(), poll(title: 'B?'), false),
      ('no id, other labels drop picks', poll(), poll(label: 'Cat'), false),
      ('no id, an equal poll keeps picks', poll(), poll(), true),
    ];
    for (final (name, first, second, keepsPicks) in cases) {
      testWidgets(name, (tester) async {
        await tester.pumpWidget(build(first, (_) {}));
        await tester.tap(_optionButtons.first);
        await tester.pumpAndSettle();

        await tester.pumpWidget(build(second, (_) {}));
        await tester.pumpAndSettle();

        final option = tester.widget<PollOptionButton>(_optionButtons.first);
        expect(option.isSelected, keepsPicks);
      });
    }

    testWidgets('a vote still submitting does not affect the next poll', (
      tester,
    ) async {
      final submits = [Completer<void>(), Completer<void>()];
      var calls = 0;
      Future<void> onVoteChanged(PollVote<int>? _) => submits[calls++].future;

      await tester.pumpWidget(
        build(poll(id: 'a', multiple: false), onVoteChanged),
      );
      await tester.tap(_optionButtons.first);
      await tester.pump();

      await tester.pumpWidget(
        build(poll(id: 'b', multiple: false), onVoteChanged),
      );
      expect(find.byType(PollShapeLoader), findsNothing);
      await tester.tap(_optionButtons.first);
      await tester.pump();
      expect(calls, 2);

      submits[0].complete();
      await tester.pump();
      expect(find.byType(PollShapeLoader), findsOneWidget);

      submits[1].complete();
      await tester.pumpAndSettle();
      expect(find.byType(PollShapeLoader), findsNothing);
    });
  });

  group('while submitting', () {
    Poll<int> poll({bool multiple = false}) => Poll<int>(
      title: 'Question?',
      allowsMultipleAnswers: multiple,
      isEditable: true,
      options: const [
        PollOption(id: 1, label: 'Option A', voteCount: 1),
        PollOption(id: 2, label: 'Option B'),
      ],
    );

    List<bool> enabledOptions(WidgetTester tester) => [
      for (final button in tester.widgetList<PollOptionButton>(_optionButtons))
        button.onPressed != null,
    ];

    for (final variant in StyleVariant.values) {
      final style = PollStyle(variant: variant);

      testWidgets('only the tapped option stays enabled, until the vote fails '
          '(${variant.name})', (tester) async {
        final submit = Completer<void>();
        await tester.pumpWidget(
          _app(
            SimplePoll<int>(
              poll: poll(),
              vote: null,
              style: style,
              onVoteChanged: (_) => submit.future,
              onVoteError: (_, _) {},
            ),
          ),
        );
        await tester.tap(find.text('Option B'));
        await tester.pump();
        expect(enabledOptions(tester), [false, true]);

        submit.completeError(StateError('offline'));
        await tester.pumpAndSettle();
        expect(enabledOptions(tester), [true, true]);
      });

      testWidgets('multi-select options are disabled (${variant.name})', (
        tester,
      ) async {
        final submit = Completer<void>();
        await tester.pumpWidget(
          _app(
            _PollHarness(
              initialPoll: poll(multiple: true),
              style: style,
              onSubmit: () => submit.future,
            ),
          ),
        );
        await tester.tap(find.text('Option A'));
        await tester.pumpAndSettle();
        await tester.tap(_voteButton);
        await tester.pump();
        expect(enabledOptions(tester), [false, false]);

        submit.complete();
        await tester.pumpAndSettle();
      });

      testWidgets('undo is disabled (${variant.name})', (tester) async {
        final submit = Completer<void>();
        await tester.pumpWidget(
          _app(
            _PollHarness(
              initialPoll: poll(),
              initialVote: const PollVote({1}),
              style: style,
              onSubmit: () => submit.future,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final undo = find.bySubtype<TextButton>();
        await tester.tap(undo);
        await tester.pump();
        expect(tester.widget<TextButton>(undo).enabled, isFalse);

        submit.complete();
        await tester.pumpAndSettle();
      });
    }
  });

  group('results', () {
    Poll<int> poll(
      List<int?> counts, {
      int? voterCount,
      bool isClosed = false,
    }) => Poll<int>(
      title: 'Question?',
      voterCount: voterCount,
      isClosed: isClosed,
      endsAt: DateTime.now().add(const Duration(days: 1)),
      allowsMultipleAnswers: true,
      options: [
        for (final (id, count) in counts.indexed)
          PollOption(id: id, label: 'Option $id', voteCount: count),
      ],
    );

    Widget build(Poll<int> poll, {bool showResults = false}) => _app(
      SimplePoll<int>(
        poll: poll,
        vote: null,
        showResults: showResults,
        onVoteChanged: (_) {},
      ),
    );

    testWidgets('divides by voters when known', (tester) async {
      await tester.pumpWidget(
        build(poll([10, 5], voterCount: 10), showResults: true),
      );
      await tester.pumpAndSettle();
      expect(find.text('100.0%'), findsOneWidget);
      expect(find.text('50.0%'), findsOneWidget);
    });

    testWidgets('never exceed 100% with an outdated voter count', (
      tester,
    ) async {
      await tester.pumpWidget(
        build(poll([10, 5], voterCount: 8), showResults: true),
      );
      await tester.pumpAndSettle();
      expect(find.text('100.0%'), findsOneWidget);
    });

    testWidgets('show no numbers or leader with an unknown count', (
      tester,
    ) async {
      await tester.pumpWidget(build(poll([10, null]), showResults: true));
      await tester.pumpAndSettle();
      expect(find.byType(PollOptionResult), findsNWidgets(2));
      expect(find.textContaining('%'), findsNothing);
      expect(_badges(PollOptionResult.leadingBadgeShape), findsNothing);
    });

    testWidgets('showResults shows them without a pick, and can go back', (
      tester,
    ) async {
      await tester.pumpWidget(build(poll([1, 1]), showResults: true));
      await tester.pumpAndSettle();
      expect(find.byType(PollOptionResult), findsNWidgets(2));
      expect(_voteButton, findsNothing);
      expect(_badges(PollOptionResult.selectedBadgeShape), findsNothing);

      await tester.pumpWidget(build(poll([1, 1])));
      await tester.pumpAndSettle();
      expect(_optionButtons, findsNWidgets(2));
    });

    testWidgets('appear when the host closes the poll', (tester) async {
      await tester.pumpWidget(build(poll([1, 1])));
      expect(_optionButtons, findsNWidgets(2));

      await tester.pumpWidget(build(poll([1, 1], isClosed: true)));
      await tester.pumpAndSettle();
      expect(find.byType(PollOptionResult), findsNWidgets(2));
      expect(find.text('Polling Ended'), findsOneWidget);
    });
  });

  group('result bars', () {
    Poll<int> poll({Object id = 'a', int first = 1}) => Poll<int>(
      id: id,
      title: 'Question?',
      options: [
        PollOption(id: 0, label: 'Option A', voteCount: first),
        const PollOption(id: 1, label: 'Option B', voteCount: 1),
      ],
    );

    Widget build(Poll<int> poll, {PollVote<int>? vote}) =>
        _app(SimplePoll<int>(poll: poll, vote: vote, onVoteChanged: (_) {}));

    double barWidth(WidgetTester tester) =>
        tester.getSize(find.byKey(PollProgressBar.activeKey).first).width;

    testWidgets('stay still when a voted poll appears', (tester) async {
      await tester.pumpWidget(build(poll(), vote: const PollVote({0})));
      final initial = barWidth(tester);
      expect(initial, greaterThan(0));

      await tester.pumpAndSettle();
      expect(barWidth(tester), initial);
    });

    testWidgets('grow after a vote, and follow later counts', (tester) async {
      await tester.pumpWidget(build(poll()));
      await tester.pumpWidget(build(poll(), vote: const PollVote({0})));
      expect(barWidth(tester), 0);
      await tester.pumpAndSettle();
      final settled = barWidth(tester);

      await tester.pumpWidget(build(poll(first: 9), vote: const PollVote({0})));
      expect(barWidth(tester), settled);
      await tester.pumpAndSettle();
      expect(barWidth(tester), greaterThan(settled));
    });

    testWidgets('do not animate from another poll', (tester) async {
      await tester.pumpWidget(build(poll()));
      await tester.pumpWidget(build(poll(), vote: const PollVote({0})));
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        build(poll(id: 'b', first: 9), vote: const PollVote({0})),
      );
      final initial = barWidth(tester);
      await tester.pumpAndSettle();
      expect(barWidth(tester), initial);
    });
  });

  for (final variant in StyleVariant.values) {
    testWidgets('buttonShadows: false flattens every button, even pressed '
        '(${variant.name})', (tester) async {
      await tester.pumpWidget(
        _app(
          SimplePoll<int>(
            poll: const Poll(
              allowsMultipleAnswers: true,
              options: [PollOption(id: 1, label: 'Option A')],
            ),
            vote: null,
            initialSelection: const {1},
            style: PollStyle(variant: variant, buttonShadows: false),
            onVoteChanged: (_) {},
          ),
        ),
      );
      for (final button in [_optionButtons, _voteButton]) {
        final gesture = await tester.press(button);
        await tester.pumpAndSettle();
        final material = find.descendant(
          of: button,
          matching: find.byType(Material),
        );
        expect(tester.widget<Material>(material.first).elevation, 0);
        await gesture.cancel();
        await tester.pumpAndSettle();
      }
    });

    testWidgets('an empty title takes no space (${variant.name})', (
      tester,
    ) async {
      final style = PollStyle(variant: variant, padding: EdgeInsets.zero);
      Widget build({WidgetBuilder? titleBuilder}) => _app(
        SimplePoll<int>(
          poll: const Poll(options: [PollOption(id: 1, label: 'Option A')]),
          vote: null,
          style: style,
          titleBuilder: titleBuilder,
          onVoteChanged: (_) {},
        ),
      );
      double optionTop() =>
          tester.getTopLeft(_optionButtons).dy -
          tester.getTopLeft(find.byType(SimplePoll<int>)).dy;

      await tester.pumpWidget(build());
      // The Material 3 card has a 1 pixel border.
      expect(optionTop(), lessThanOrEqualTo(1));

      await tester.pumpWidget(build(titleBuilder: (_) => const Text('Custom')));
      expect(find.text('Custom'), findsOneWidget);
      expect(optionTop(), greaterThan(10));
    });
  }

  group('selection', () {
    const poll = Poll<int>(
      id: 'a',
      title: 'Question?',
      allowsMultipleAnswers: true,
      isEditable: true,
      options: [
        PollOption(id: 1, label: 'Option A'),
        PollOption(id: 2, label: 'Option B'),
      ],
    );

    List<bool?> selected(WidgetTester tester) => [
      for (final button in tester.widgetList<PollOptionButton>(_optionButtons))
        button.isSelected,
    ];

    testWidgets('survives scrolling away when the host saves it', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      Set<int>? saved;
      await tester.pumpWidget(
        _app(
          ListView.builder(
            controller: controller,
            itemCount: 30,
            itemBuilder: (_, index) => index > 0
                ? const SizedBox(height: 200)
                : SimplePoll<int>(
                    poll: poll,
                    vote: null,
                    initialSelection: saved,
                    onSelectionChanged: (selection) => saved = selection,
                    onVoteChanged: (_) {},
                  ),
          ),
        ),
      );
      await tester.tap(find.text('Option B'));
      await tester.pumpAndSettle();
      expect(saved, {2});

      controller.jumpTo(4000);
      await tester.pumpAndSettle();
      expect(_optionButtons, findsNothing);
      controller.jumpTo(0);
      await tester.pumpAndSettle();
      expect(selected(tester), [false, true]);
    });

    testWidgets('ignores saved options that no longer exist', (tester) async {
      await tester.pumpWidget(
        _app(
          SimplePoll<int>(
            poll: poll,
            vote: null,
            initialSelection: const {99},
            onVoteChanged: (_) {},
          ),
        ),
      );
      expect(tester.widget<ElevatedButton>(_voteButton).enabled, isFalse);
    });

    testWidgets('switching polls starts from the new initialSelection', (
      tester,
    ) async {
      Widget build(Poll<int> poll, Set<int> initialSelection) => _app(
        SimplePoll<int>(
          poll: poll,
          vote: null,
          initialSelection: initialSelection,
          onVoteChanged: (_) {},
        ),
      );
      await tester.pumpWidget(build(poll, {1}));
      await tester.pumpWidget(build(poll, {2}));
      expect(selected(tester), [true, false]);

      await tester.pumpWidget(build(poll.copyWith(id: 'b'), {2}));
      expect(selected(tester), [false, true]);
    });

    testWidgets('undo reports the choices it re-opens', (tester) async {
      Set<int>? saved;
      await tester.pumpWidget(
        _app(
          SimplePoll<int>(
            poll: poll,
            vote: const PollVote({1}),
            onSelectionChanged: (selection) => saved = selection,
            onVoteChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('undo'));
      await tester.pumpAndSettle();
      expect(saved, {1});
    });
  });

  group('failed vote', () {
    const poll = Poll<int>(
      title: 'Question?',
      options: [PollOption(id: 1, label: 'Option A')],
    );

    testWidgets('is reported without onVoteError', (tester) async {
      await tester.pumpWidget(
        _app(
          SimplePoll<int>(
            poll: poll,
            vote: null,
            onVoteChanged: (_) async => throw StateError('offline'),
          ),
        ),
      );
      await tester.tap(_optionButtons);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isStateError);
    });

    testWidgets('reaches its own onVoteError after switching polls', (
      tester,
    ) async {
      final submit = Completer<void>();
      final reported = <Object?>[];
      Widget build(Poll<int> poll) => _app(
        SimplePoll<int>(
          poll: poll,
          vote: null,
          onVoteChanged: (_) => submit.future,
          onVoteError: (_, _) => reported.add(poll.id),
        ),
      );
      await tester.pumpWidget(build(poll.copyWith(id: 'a')));
      await tester.tap(_optionButtons);
      await tester.pumpWidget(build(poll.copyWith(id: 'b')));

      submit.completeError(StateError('offline'));
      await tester.pumpAndSettle();

      expect(reported, ['a']);
    });
  });

  group('end timer', () {
    Widget build(Duration endsIn) => _app(
      SimplePoll<int>(
        poll: Poll(
          title: 'Question?',
          endsAt: DateTime.now().add(endsIn),
          options: const [PollOption(id: 1, label: 'Option A')],
        ),
        vote: null,
        onVoteChanged: (_) {},
      ),
    );

    testWidgets('checks again after firing early', (tester) async {
      await tester.pumpWidget(build(const Duration(seconds: 1)));

      // Only the test clock moves, so the timer fires before the real end.
      await tester.pump(const Duration(seconds: 2));
      expect(_optionButtons, findsOneWidget);

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1100)),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(PollOptionResult), findsOneWidget);
    });

    for (final (button, vote) in [
      ('Vote', null),
      ('undo', const PollVote({1})),
    ]) {
      testWidgets(
        '$button does nothing once ended, before the screen updates',
        (tester) async {
          var calls = 0;
          await tester.pumpWidget(
            _app(
              SimplePoll<int>(
                poll: Poll(
                  endsAt: DateTime.now().add(const Duration(seconds: 1)),
                  allowsMultipleAnswers: true,
                  isEditable: true,
                  options: const [PollOption(id: 1, label: 'Option A')],
                ),
                vote: vote,
                initialSelection: const {1},
                onVoteChanged: (_) => calls++,
              ),
            ),
          );
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 1100)),
          );

          await tester.tap(find.text(button));
          expect(calls, 0);
        },
      );
    }

    testWidgets('never exceeds the browser limit', (tester) async {
      final delays = <Duration>[];
      await runZoned(
        () => tester.pumpWidget(build(const Duration(days: 60))),
        zoneSpecification: ZoneSpecification(
          createTimer: (self, parent, zone, duration, callback) {
            delays.add(duration);
            return parent.createTimer(zone, duration, callback);
          },
        ),
      );

      expect(delays, isNotEmpty);
      expect(
        delays.every((delay) => delay.inMilliseconds < 0x7fffffff),
        isTrue,
      );
    });
  });
}
