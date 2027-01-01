import 'package:flutter_test/flutter_test.dart';
import 'package:simple_polls/simple_polls.dart';
import 'package:timeago/timeago.dart' as timeago;

class _CustomFrMessages extends timeago.FrMessages {
  @override
  String days(int days) => 'custom';
}

void main() {
  final endsAt = DateTime.now().add(const Duration(days: 10, minutes: 1));

  // Runs first: the built-in locales are registered once, on first use.
  test('built-in locales leave the app\'s timeago messages alone', () {
    timeago.setLocaleMessages('fr', _CustomFrMessages());

    expect(PollLocale.fr.formatTimeRemaining(endsAt), contains('10 jours'));
    expect(
      timeago.format(endsAt, locale: 'fr', allowFromNow: true),
      contains('custom'),
    );
  });

  test('built-in locales format the time left in their language', () {
    final formatted = {
      for (final locale in [
        PollLocale.en,
        PollLocale.it,
        PollLocale.fr,
        PollLocale.es,
        PollLocale.de,
      ])
        locale.languageCode: locale.formatTimeRemaining(endsAt),
    };

    expect(formatted['en'], 'in 10 days');
    expect(formatted.values.toSet(), hasLength(5));
  });

  test('formatVoteCount uses the singular where the language does', () {
    expect([0, 1, 2].map(PollLocale.en.formatVoteCount), [
      '0 votes',
      '1 vote',
      '2 votes',
    ]);
    expect([0, 1, 2].map(PollLocale.fr.formatVoteCount), [
      '0 vote',
      '1 vote',
      '2 votes',
    ]);
    expect(PollLocale.de.formatVoteCount(1), '1 Stimme');
    expect(PollLocale.it.formatVoteCount(1), '1 voto');
    expect(PollLocale.es.formatVoteCount(1), '1 voto');
  });

  test('counts fall back without the optional labels', () {
    const locale = PollLocale(
      languageCode: 'ja',
      votesLabel: '票',
      endsLabel: '終了',
      pollingEndedLabel: '終了しました',
      undoLabel: '取り消す',
      voteButtonLabel: '投票',
    );
    expect(locale.formatVoteCount(1), '1 票');
    expect(locale.formatVoterCount(1), isNull);
  });

  test('timeRemainingFormatter replaces timeago', () {
    final locale = PollLocale(
      languageCode: 'en',
      votesLabel: 'votes',
      endsLabel: 'Ends',
      pollingEndedLabel: 'Ended',
      undoLabel: 'undo',
      voteButtonLabel: 'Vote',
      timeRemainingFormatter: (endsAt) => 'soon',
    );

    expect(locale.formatTimeRemaining(endsAt), 'soon');
  });
}
