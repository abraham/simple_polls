import 'package:flutter_test/flutter_test.dart';
import 'package:simple_polls/simple_polls.dart';

void main() {
  group('PollOption', () {
    test('defaults voteCount to 0', () {
      const option = PollOption(label: 'Yes', id: 1);
      expect(option.voteCount, 0);
    });

    test('copyWith overrides only the given fields', () {
      const option = PollOption(label: 'Yes', id: 1, voteCount: 5);
      final updated = option.copyWith(voteCount: 6);
      expect(updated.id, 1);
      expect(updated.label, 'Yes');
      expect(updated.voteCount, 6);
    });
  });

  group('Poll', () {
    test('defaults allowsMultipleAnswers and isEditable to false', () {
      const poll = Poll(title: 'Question', options: <PollOption<int>>[]);
      expect(poll.allowsMultipleAnswers, isFalse);
      expect(poll.isEditable, isFalse);
    });

    test('totalVotes sums each option voteCount', () {
      const poll = Poll(
        title: 'Question',
        options: [
          PollOption(id: 1, label: 'A', voteCount: 3),
          PollOption(id: 2, label: 'B', voteCount: 4),
        ],
      );
      expect(poll.totalVotes, 7);
    });

    test('is never ended/always active when endsAt is null', () {
      const poll = Poll(title: 'Question', options: <PollOption<int>>[]);
      expect(poll.hasEnded, isFalse);
      expect(poll.isActive, isTrue);
    });

    test('hasEnded/isActive reflect a past endsAt', () {
      final poll = Poll(
        title: 'Question',
        options: const <PollOption<int>>[],
        endsAt: DateTime.now().toUtc().subtract(const Duration(days: 1)),
      );
      expect(poll.hasEnded, isTrue);
      expect(poll.isActive, isFalse);
    });

    test('withVoteApplied increments the newly selected option', () {
      const poll = Poll(
        title: 'Question',
        options: [
          PollOption(id: 1, label: 'A', voteCount: 0),
          PollOption(id: 2, label: 'B', voteCount: 0),
        ],
      );
      final updated = poll.withVoteApplied(
        previousVote: null,
        newVote: const PollVote({1}),
      );
      expect(updated.options[0].voteCount, 1);
      expect(updated.options[1].voteCount, 0);
    });

    test('withVoteApplied moves the vote from the previous option', () {
      const poll = Poll(
        title: 'Question',
        options: [
          PollOption(id: 1, label: 'A', voteCount: 1),
          PollOption(id: 2, label: 'B', voteCount: 0),
        ],
      );
      final updated = poll.withVoteApplied(
        previousVote: const PollVote({1}),
        newVote: const PollVote({2}),
      );
      expect(updated.options[0].voteCount, 0);
      expect(updated.options[1].voteCount, 1);
    });

    test('withVoteApplied(null) undoes a vote', () {
      const poll = Poll(
        title: 'Question',
        options: [PollOption(id: 1, label: 'A', voteCount: 1)],
      );
      final updated = poll.withVoteApplied(
        previousVote: const PollVote({1}),
        newVote: null,
      );
      expect(updated.options[0].voteCount, 0);
    });
  });

  test('withVoteApplied keeps the id and never drops below zero', () {
    const poll = Poll(
      id: 'poll',
      title: 'Question',
      options: [PollOption(id: 1, label: 'A')],
    );
    final updated = poll.withVoteApplied(
      previousVote: const PollVote({1}),
      newVote: null,
    );
    expect(updated.id, 'poll');
    expect(updated.options.single.voteCount, 0);
  });

  group('copyWith', () {
    final poll = Poll(
      id: 'poll',
      title: 'Question',
      endsAt: DateTime(2030),
      voterCount: 2,
      options: const [PollOption(id: 1, label: 'A', voteCount: 2)],
    );

    test('clears nullable fields when passed null', () {
      final cleared = poll.copyWith(id: null, endsAt: null, voterCount: null);
      expect(cleared.id, isNull);
      expect(cleared.endsAt, isNull);
      expect(cleared.voterCount, isNull);
      expect(cleared.title, 'Question');
      expect(poll.options.single.copyWith(voteCount: null).voteCount, isNull);
    });

    test('keeps omitted fields', () {
      expect(poll.copyWith(), poll);
      expect(poll.options.single.copyWith(label: 'B').voteCount, 2);
    });
  });

  test('polls are equal only when every field is', () {
    Poll<int> build() => Poll(
      id: 'poll',
      title: 'Question',
      endsAt: DateTime(2030),
      voterCount: 2,
      options: [PollOption(id: 1, label: 'A', voteCount: 2)],
    );
    final poll = build();
    expect(build(), poll);
    expect(build().hashCode, poll.hashCode);

    for (final other in [
      poll.copyWith(id: 'other'),
      poll.copyWith(title: 'Other'),
      poll.copyWith(endsAt: DateTime(2031)),
      poll.copyWith(isClosed: true),
      poll.copyWith(voterCount: 3),
      poll.copyWith(allowsMultipleAnswers: true),
      poll.copyWith(isEditable: true),
      poll.copyWith(options: [poll.options.single.copyWith(voteCount: 3)]),
    ]) {
      expect(other, isNot(poll));
    }
  });

  test('isClosed ends a poll before its endsAt', () {
    final poll = Poll(
      title: 'Question',
      endsAt: DateTime.now().add(const Duration(days: 1)),
      options: const <PollOption<int>>[],
    );
    expect(poll.hasEnded, isFalse);
    expect(poll.copyWith(isClosed: true).hasEnded, isTrue);
  });

  test('totalVotes is null when any count is unknown', () {
    const poll = Poll(
      title: 'Question',
      options: [
        PollOption(id: 1, label: 'A', voteCount: 3),
        PollOption(id: 2, label: 'B', voteCount: null),
      ],
    );
    expect(poll.totalVotes, isNull);
  });

  test('withVoteApplied keeps unknown counts unknown', () {
    const poll = Poll(
      title: 'Question',
      options: [PollOption(id: 1, label: 'A', voteCount: null)],
    );
    final updated = poll.withVoteApplied(
      previousVote: null,
      newVote: const PollVote({1}),
    );
    expect(updated.options.single.voteCount, isNull);
    expect(updated.voterCount, isNull);
  });

  test('withVoteApplied counts each voter once', () {
    const poll = Poll(
      title: 'Question',
      voterCount: 5,
      allowsMultipleAnswers: true,
      options: [
        PollOption(id: 1, label: 'A', voteCount: 5),
        PollOption(id: 2, label: 'B', voteCount: 5),
      ],
    );
    int? votersAfter(PollVote<int>? previousVote, PollVote<int>? newVote) =>
        poll
            .withVoteApplied(previousVote: previousVote, newVote: newVote)
            .voterCount;

    expect(votersAfter(null, const PollVote({1, 2})), 6);
    expect(votersAfter(const PollVote({1}), const PollVote({1, 2})), 5);
    expect(votersAfter(const PollVote({1, 2}), null), 4);
  });

  group('PollVote', () {
    test('equal sets of ids are equal', () {
      expect(const PollVote({1, 2}), const PollVote({2, 1}));
    });
  });
}
