import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../locale/poll_locale.dart';
import '../models/poll_models.dart';
import '../style/poll_style.dart';
import '../style/poll_style_defaults.dart';
import 'poll_expressive.dart';
import 'poll_option_button.dart';
import 'poll_option_result.dart';
import 'poll_status_bar.dart';

/// Called when the user casts, changes, or clears (`null`) their vote.
/// The returned future is awaited before the "submitting" state clears, so a
/// host app can `await` a network call before [SimplePoll] reflects the vote.
typedef PollVoteChanged<T extends Object> = FutureOr<void> Function(
  PollVote<T>? vote,
);

/// Called when [PollVoteChanged] throws or its future fails. Without one, the
/// error is reported through [FlutterError.reportError].
typedef PollVoteError = void Function(Object error, StackTrace stackTrace);

class SimplePoll<T extends Object> extends StatefulWidget {
  /// The main poll widget. This is a fully controlled widget: it never
  /// mutates [poll] or [vote], it only reports intended changes via
  /// [onVoteChanged]. Pass the updated [poll]/[vote] back in once the host
  /// app has applied the change (see [Poll.withVoteApplied]).
  final Poll<T> poll;

  /// The vote already cast for [poll], or `null` if the user hasn't voted yet.
  final PollVote<T>? vote;
  final PollVoteChanged<T> onVoteChanged;
  final PollVoteError? onVoteError;

  /// Shows the results even if the user hasn't voted, e.g. to the poll's
  /// author. Voting isn't possible while true.
  final bool showResults;

  /// The options that start out toggled in a multi-select poll without a
  /// [vote]. Only read when the widget is created or switches to another poll.
  final Set<T>? initialSelection;

  /// Called when the user changes which options are toggled in a multi-select
  /// poll, before voting. Save them and pass them back as [initialSelection] to
  /// keep them when a list disposes the poll, e.g. on scrolling away.
  final ValueChanged<Set<T>>? onSelectionChanged;
  final PollStyle style;
  final PollLocale locale;

  /// Overrides the default title text rendering, e.g. for rich text or a custom style.
  final WidgetBuilder? titleBuilder;

  const SimplePoll({
    super.key,
    required this.poll,
    required this.vote,
    required this.onVoteChanged,
    this.onVoteError,
    this.showResults = false,
    this.initialSelection,
    this.onSelectionChanged,
    this.style = const PollStyle(),
    this.locale = PollLocale.en,
    this.titleBuilder,
  });

  @override
  State<SimplePoll<T>> createState() => _SimplePollState<T>();
}

class _SimplePollState<T extends Object> extends State<SimplePoll<T>> {
  /// [_endTimer] fires once the poll's end time is reached so the widget
  /// flips to the results view even if [widget.vote] never changes.
  Timer? _endTimer;

  /// Browser timers overflow and fire at once beyond about 24.8 days, so wait
  /// for a distant end time in steps.
  static const _maxEndTimerDelay = Duration(days: 1);

  bool _isSubmitting = false;

  /// The single-select option whose vote is submitting, for its loader.
  T? _submittingOptionId;

  /// Incremented per submission and when the poll changes, so a submission that
  /// finishes late can't touch the state of a newer one.
  int _submissionId = 0;

  /// Whether this poll has shown its voting view. Only then do the result bars
  /// grow in, so they stay still when a poll scrolls into view already voted.
  bool _hasShownOptions = false;

  /// Incremented when the poll changes, so bars don't animate from the previous
  /// poll's values.
  int _pollGeneration = 0;

  /// Locally toggled-but-not-yet-submitted options for a multi-select poll.
  late Set<T> _pendingSelection;

  @override
  void initState() {
    super.initState();
    _resetSelection();
    _scheduleEndTimer();
  }

  @override
  void didUpdateWidget(covariant SimplePoll<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newVote = widget.vote;
    if (!_isSamePoll(widget.poll, oldWidget.poll)) {
      /// A genuinely different poll always resets any draft or submission.
      _resetSelection();
      _submissionId++;
      _pollGeneration++;
      _hasShownOptions = false;
      _isSubmitting = false;
      _submittingOptionId = null;
    } else if (newVote != oldWidget.vote && newVote != null) {
      _pendingSelection = {...newVote.selectedOptionIds};
    }

    /// When [newVote] becomes null on the *same* poll (e.g. the user tapped
    /// Undo), [_pendingSelection] is intentionally left as-is so a
    /// multi-select poll re-opens with the previous choices still toggled.
    if (widget.poll.endsAt != oldWidget.poll.endsAt ||
        widget.poll.isClosed != oldWidget.poll.isClosed) {
      _scheduleEndTimer();
    }
  }

  void _resetSelection() {
    // Saved picks may name options that no longer exist.
    final optionIds = {for (final option in widget.poll.options) option.id};
    _pendingSelection = {
      ...?widget.vote?.selectedOptionIds ?? widget.initialSelection,
    }.intersection(optionIds);
  }

  bool _isSamePoll(Poll<T> a, Poll<T> b) {
    if (a.id != b.id) return false;
    final hasId = a.id != null;
    List<Object> identity(Poll<T> poll) => [
      if (!hasId) poll.title,
      for (final option in poll.options) ...[
        option.id,
        if (!hasId) option.label,
      ],
    ];
    return listEquals(identity(a), identity(b));
  }

  void _scheduleEndTimer() {
    _endTimer?.cancel();
    final endsAt = widget.poll.endsAt;
    if (endsAt == null || widget.poll.hasEnded) return;

    // Timers drop fractions of a millisecond, so round up.
    final remaining =
        endsAt.difference(DateTime.now()) + const Duration(milliseconds: 1);
    _endTimer = Timer(
      remaining < _maxEndTimerDelay ? remaining : _maxEndTimerDelay,
      () {
        if (widget.poll.hasEnded) {
          setState(() {});
        } else {
          _scheduleEndTimer();
        }
      },
    );
  }

  @override
  void dispose() {
    _endTimer?.cancel();
    super.dispose();
  }

  Future<void> _submit(PollVote<T>? newVote) async {
    final submissionId = ++_submissionId;
    // The widget may show another poll by the time the vote completes.
    final SimplePoll(:onVoteChanged, :onVoteError) = widget;
    setState(() => _isSubmitting = true);
    try {
      await onVoteChanged(newVote);
    } catch (error, stackTrace) {
      if (onVoteError != null) {
        onVoteError(error, stackTrace);
      } else {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stackTrace,
            library: 'simple_polls',
            context: ErrorDescription('while submitting a vote'),
          ),
        );
      }
    } finally {
      if (mounted && submissionId == _submissionId) {
        setState(() {
          _isSubmitting = false;
          _submittingOptionId = null;
        });
      }
    }
  }

  void _selectSingle(T id) {
    if (!widget.poll.isActive || _isSubmitting) return;
    _submittingOptionId = id;
    _submit(PollVote<T>({id}));
  }

  void _toggleMultiple(T id) {
    if (!widget.poll.isActive || _isSubmitting) return;
    setState(() {
      if (!_pendingSelection.remove(id)) {
        _pendingSelection.add(id);
      }
    });
    _reportSelection();
  }

  void _reportSelection() =>
      widget.onSelectionChanged?.call(Set.of(_pendingSelection));

  void _submitMultiple() {
    if (!widget.poll.isActive || _isSubmitting) return;
    if (_pendingSelection.isEmpty) return;
    _submit(PollVote<T>(Set.of(_pendingSelection)));
  }

  void _undo() {
    if (!widget.poll.isActive || _isSubmitting) return;
    // Undoing re-opens the poll with the previous choices still toggled.
    if (widget.poll.allowsMultipleAnswers) _reportSelection();
    _submit(null);
  }

  @override
  Widget build(BuildContext context) {
    final poll = widget.poll;
    final vote = widget.vote;
    final style = widget.style;
    final hasVoted = vote != null && vote.selectedOptionIds.isNotEmpty;
    final showResults = widget.showResults || hasVoted || poll.hasEnded;
    if (!showResults) _hasShownOptions = true;
    final titleBuilder = widget.titleBuilder;

    final Widget options = Column(
      key: ValueKey<bool>(showResults),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: _buildOptions(showResults: showResults),
    );

    return Container(
      margin: style.margin,
      padding: style.effectivePadding,
      decoration: style.effectiveDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (titleBuilder != null || poll.title.isNotEmpty) ...[
            titleBuilder?.call(context) ??
                Text(poll.title, style: style.titleStyle(context)),
            SizedBox(height: style.titleGap),
          ],
          if (style.isExpressive) _animateSwitch(context, options) else options,
          SizedBox(height: style.optionsGap),
          if (poll.allowsMultipleAnswers && !showResults)
            Padding(
              padding: EdgeInsets.only(bottom: style.voteButtonGap),
              child: _buildVoteButton(context),
            ),

          PollStatusBar(
            poll: poll,
            locale: widget.locale,
            showUndo: poll.isEditable && hasVoted && poll.isActive,
            onUndo: _isSubmitting ? null : _undo,
            style: style,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildOptions({required bool showResults}) {
    final poll = widget.poll;
    final totalVotes = poll.totalVotes;
    // Without every count, there is no telling which option leads.
    final maxVotes = totalVotes == null
        ? 0
        : poll.options.map((option) => option.voteCount ?? 0).fold(0, math.max);

    return [
      for (final (index, option) in poll.options.indexed)
        if (showResults)
          PollOptionResult(
            key: ValueKey((_pollGeneration, index)),
            label: option.label,
            percentage: _share(option.voteCount, poll.voterCount ?? totalVotes),
            isSelected:
                widget.vote?.selectedOptionIds.contains(option.id) ?? false,
            isLeading: maxVotes > 0 && option.voteCount == maxVotes,
            growIn: _hasShownOptions,
            style: widget.style,
            locale: widget.locale,
          )
        else if (poll.allowsMultipleAnswers)
          // Multi-select only toggles; the Vote button submits.
          PollOptionButton(
            label: option.label,
            style: widget.style,
            isSelected: _pendingSelection.contains(option.id),
            onPressed: _isSubmitting ? null : () => _toggleMultiple(option.id),
          )
        else
          PollOptionButton(
            label: option.label,
            style: widget.style,
            isLoading: _isSubmitting && _submittingOptionId == option.id,
            // The submitting option stays enabled so it stands out from the rest.
            onPressed: _isSubmitting && _submittingOptionId != option.id
                ? null
                : () => _selectSingle(option.id),
          ),
    ];
  }

  /// [voteCount] out of [total], or null if either is unknown.
  double? _share(int? voteCount, int? total) {
    if (voteCount == null || total == null) return null;
    if (total <= 0) return 0;
    return (voteCount / total).clamp(0.0, 1.0);
  }

  Widget _buildVoteButton(BuildContext context) {
    final onPressed = _pendingSelection.isNotEmpty && !_isSubmitting
        ? _submitMultiple
        : null;
    final label = Text(widget.locale.voteButtonLabel);
    if (!widget.style.isExpressive) {
      return ElevatedButton(
        onPressed: onPressed,
        style: ButtonStyle(elevation: widget.style.buttonElevation),
        child: label,
      );
    }
    return expressiveButtonTheme(
      context,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(sizeVariant: ButtonSizeVariant.medium)
            .copyWith(elevation: widget.style.buttonElevation),
        icon: _isSubmitting ? const PollShapeLoader() : null,
        label: label,
      ),
    );
  }

  /// Cross-fades and resizes between the voting and results views.
  Widget _animateSwitch(BuildContext context, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    const duration = Durations.medium4;
    return AnimatedSize(
      duration: duration,
      curve: Easing.emphasizedDecelerate,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Easing.emphasizedDecelerate,
        switchOutCurve: Easing.emphasizedAccelerate,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [...previous, ?current],
        ),
        child: child,
      ),
    );
  }
}
