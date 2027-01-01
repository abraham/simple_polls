// Immutable data model for a poll: `Poll`, `PollOption`, and the vote a user has cast, `PollVote`.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// The `copyWith` default, which tells an omitted argument from a null one.
class _Unset {
  const _Unset();
}

const _unset = _Unset();

@immutable
class Poll<T extends Object> {
  /// Identifies this poll, so unsubmitted picks never carry over when a
  /// `SimplePoll` switches to another poll. Without it, polls with the same
  /// title, option ids, and option labels count as the same poll.
  final Object? id;

  /// The question/topic being polled. Empty hides it, e.g. in a feed where the
  /// post already asks the question.
  final String title;

  /// The available answers.
  final List<PollOption<T>> options;
  final DateTime? endsAt;

  /// Ends the poll now, whatever [endsAt] and the device clock say, e.g. once
  /// the server stops accepting votes. When false, [endsAt] decides.
  final bool isClosed;

  /// How many people voted, if known. Results then show each option's share of
  /// the voters instead of the votes, which differs when
  /// [allowsMultipleAnswers] is true.
  final int? voterCount;

  /// If true, users can select more than one option before submitting their vote.
  final bool allowsMultipleAnswers;

  /// If true, a voted poll shows an "undo" action to clear the vote and vote again.
  final bool isEditable;

  const Poll({
    this.id,
    this.title = '',
    required this.options,
    this.endsAt,
    this.isClosed = false,
    this.voterCount,
    this.allowsMultipleAnswers = false,
    this.isEditable = false,
  });

  /// The sum of every option's votes, or null if any of them is unknown.
  int? get totalVotes {
    var total = 0;
    for (final option in options) {
      final voteCount = option.voteCount;
      if (voteCount == null) return null;
      total += voteCount;
    }
    return total;
  }

  /// True when [isClosed], or when [endsAt] is set and already in the past.
  bool get hasEnded => isClosed || (endsAt?.isBefore(DateTime.now()) ?? false);

  /// True when the poll can still accept votes, i.e. it hasn't ended.
  bool get isActive => !hasEnded;

  /// Returns a copy with the given fields replaced. Passing null clears [id],
  /// [endsAt], or [voterCount], and keeps any other field.
  Poll<T> Function({
    Object? id,
    String? title,
    List<PollOption<T>>? options,
    DateTime? endsAt,
    bool? isClosed,
    int? voterCount,
    bool? allowsMultipleAnswers,
    bool? isEditable,
  })
  get copyWith => _copyWith;

  Poll<T> _copyWith({
    Object? id = _unset,
    String? title,
    List<PollOption<T>>? options,
    Object? endsAt = _unset,
    bool? isClosed,
    Object? voterCount = _unset,
    bool? allowsMultipleAnswers,
    bool? isEditable,
  }) {
    return Poll<T>(
      id: identical(id, _unset) ? this.id : id,
      title: title ?? this.title,
      options: options ?? this.options,
      endsAt: identical(endsAt, _unset) ? this.endsAt : endsAt as DateTime?,
      isClosed: isClosed ?? this.isClosed,
      voterCount: identical(voterCount, _unset)
          ? this.voterCount
          : voterCount as int?,
      allowsMultipleAnswers:
          allowsMultipleAnswers ?? this.allowsMultipleAnswers,
      isEditable: isEditable ?? this.isEditable,
    );
  }

  /// Returns a copy with [previousVote]'s counts removed and [newVote]'s counts
  /// added, so a host app can optimistically update vote counts locally after
  /// a [PollVoteChanged] callback fires. Counts never drop below zero, even if
  /// they didn't include [previousVote] yet, and unknown counts stay unknown.
  Poll<T> withVoteApplied({
    required PollVote<T>? previousVote,
    required PollVote<T>? newVote,
  }) {
    final previousIds = previousVote?.selectedOptionIds ?? const {};
    final newIds = newVote?.selectedOptionIds ?? const {};
    int? adjust(int? count, {required bool had, required bool has}) =>
        count == null
        ? null
        : math.max(0, count + (has ? 1 : 0) - (had ? 1 : 0));
    return copyWith(
      voterCount: adjust(
        voterCount,
        had: previousIds.isNotEmpty,
        has: newIds.isNotEmpty,
      ),
      options: [
        for (final option in options)
          option.copyWith(
            voteCount: adjust(
              option.voteCount,
              had: previousIds.contains(option.id),
              has: newIds.contains(option.id),
            ),
          ),
      ],
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Poll<T> &&
          other.id == id &&
          other.title == title &&
          listEquals(other.options, options) &&
          other.endsAt == endsAt &&
          other.isClosed == isClosed &&
          other.voterCount == voterCount &&
          other.allowsMultipleAnswers == allowsMultipleAnswers &&
          other.isEditable == isEditable);

  @override
  int get hashCode => Object.hash(
    id,
    title,
    Object.hashAll(options),
    endsAt,
    isClosed,
    voterCount,
    allowsMultipleAnswers,
    isEditable,
  );
}

@immutable
class PollOption<T extends Object> {
  /// A single answer a poll can be voted for.
  final T id;
  final String label;

  /// Null when unknown, e.g. while the server hides the results. Results then
  /// leave out the numbers instead of showing 0%.
  final int? voteCount;

  const PollOption({required this.id, required this.label, this.voteCount = 0});

  /// Returns a copy with the given fields replaced. Passing null clears
  /// [voteCount] and keeps [label].
  PollOption<T> Function({String? label, int? voteCount}) get copyWith =>
      _copyWith;

  PollOption<T> _copyWith({String? label, Object? voteCount = _unset}) {
    return PollOption<T>(
      id: id,
      label: label ?? this.label,
      voteCount: identical(voteCount, _unset)
          ? this.voteCount
          : voteCount as int?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PollOption<T> &&
          other.id == id &&
          other.label == label &&
          other.voteCount == voteCount);

  @override
  int get hashCode => Object.hash(id, label, voteCount);
}

@immutable
class PollVote<T extends Object> {
  /// The option(s) a user selected. A single-answer poll always has exactly one id.
  final Set<T> selectedOptionIds;

  const PollVote(this.selectedOptionIds);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PollVote<T> &&
          setEquals(other.selectedOptionIds, selectedOptionIds));

  @override
  int get hashCode => Object.hashAllUnordered(selectedOptionIds);
}
