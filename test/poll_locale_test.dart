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

    expect(formatted['en'], '10 days from now');
    expect(formatted.values.toSet(), hasLength(5));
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
