// Labels and time formatting for `SimplePoll`. Use a built-in locale or
// construct one to override any label or add a language.
import 'package:flutter/foundation.dart';
import 'package:timeago/timeago.dart' as timeago;

import '../models/poll_models.dart';

typedef PollTimeRemainingFormatter = String Function(DateTime endsAt);

@immutable
class PollLocale {
  /// The `timeago` locale used to format the time left, e.g. `'it'`. `en`,
  /// `it`, `fr`, `es`, and `de` are built in; register any other with
  /// `timeago.setLocaleMessages`.
  final String languageCode;
  final String votesLabel;

  /// Replaces [votesLabel] for a single vote, e.g. "1 vote".
  final String? singleVoteLabel;

  /// Shown with [Poll.voterCount], e.g. "12 voters". Without it, polls show
  /// their vote count instead.
  final String? votersLabel;

  /// Replaces [votersLabel] for a single voter, e.g. "1 voter".
  final String? singleVoterLabel;
  final String endsLabel;
  final String pollingEndedLabel;
  final String undoLabel;
  final String voteButtonLabel;

  /// Screen reader label for the user's own pick in the results.
  final String selectedLabel;

  /// Screen reader label for the option(s) with the most votes.
  final String leadingLabel;

  /// Separates the decimals in percentages, e.g. "33,3%" in Italian.
  final String decimalSeparator;

  /// Follows the number in percentages, including any space, e.g. "33,3 %" in
  /// German.
  final String percentSuffix;

  /// Replaces the `timeago` formatting of the time left.
  final PollTimeRemainingFormatter? timeRemainingFormatter;

  const PollLocale({
    required this.languageCode,
    required this.votesLabel,
    this.singleVoteLabel,
    this.votersLabel,
    this.singleVoterLabel,
    required this.endsLabel,
    required this.pollingEndedLabel,
    required this.undoLabel,
    required this.voteButtonLabel,
    this.selectedLabel = 'Selected',
    this.leadingLabel = 'Leading',
    this.decimalSeparator = '.',
    this.percentSuffix = '%',
    this.timeRemainingFormatter,
  });

  static const en = PollLocale(
    languageCode: 'en',
    votesLabel: 'votes',
    singleVoteLabel: 'vote',
    votersLabel: 'voters',
    singleVoterLabel: 'voter',
    endsLabel: 'Ends',
    pollingEndedLabel: 'Polling Ended',
    undoLabel: 'undo',
    voteButtonLabel: 'Vote',
  );

  static const it = PollLocale(
    languageCode: 'it',
    votesLabel: 'voti',
    singleVoteLabel: 'voto',
    votersLabel: 'votanti',
    singleVoterLabel: 'votante',
    endsLabel: 'Finisce',
    pollingEndedLabel: 'Sondaggio terminato',
    undoLabel: 'annulla',
    voteButtonLabel: 'Vota',
    selectedLabel: 'Selezionato',
    leadingLabel: 'In testa',
    decimalSeparator: ',',
  );

  static const fr = PollLocale(
    languageCode: 'fr',
    votesLabel: 'votes',
    singleVoteLabel: 'vote',
    votersLabel: 'votants',
    singleVoterLabel: 'votant',
    endsLabel: 'Prend fin',
    pollingEndedLabel: 'Sondage terminé',
    undoLabel: 'annuler',
    voteButtonLabel: 'Voter',
    selectedLabel: 'Sélectionné',
    leadingLabel: 'En tête',
    decimalSeparator: ',',
    percentSuffix: '\u00A0%',
  );

  static const es = PollLocale(
    languageCode: 'es',
    votesLabel: 'votos',
    singleVoteLabel: 'voto',
    votersLabel: 'votantes',
    singleVoterLabel: 'votante',
    endsLabel: 'Termina',
    pollingEndedLabel: 'Encuesta finalizada',
    undoLabel: 'deshacer',
    voteButtonLabel: 'Votar',
    selectedLabel: 'Seleccionado',
    leadingLabel: 'A la cabeza',
    decimalSeparator: ',',
    percentSuffix: '\u00A0%',
  );

  static const de = PollLocale(
    languageCode: 'de',
    votesLabel: 'Stimmen',
    singleVoteLabel: 'Stimme',
    votersLabel: 'Personen',
    singleVoterLabel: 'Person',
    endsLabel: 'Endet',
    pollingEndedLabel: 'Umfrage beendet',
    undoLabel: 'rückgängig machen',
    voteButtonLabel: 'Abstimmen',
    selectedLabel: 'Ausgewählt',
    leadingLabel: 'Führend',
    decimalSeparator: ',',
    percentSuffix: '\u00A0%',
  );

  String formatVoteCount(int count) =>
      _formatCount(count, votesLabel, singleVoteLabel);

  /// Null when there is no [votersLabel].
  String? formatVoterCount(int count) => switch (votersLabel) {
    final label? => _formatCount(count, label, singleVoterLabel),
    null => null,
  };

  String _formatCount(int count, String plural, String? singular) {
    // French also uses the singular for zero.
    final isSingular = count == 1 || (count == 0 && languageCode == 'fr');
    return '$count ${isSingular ? singular ?? plural : plural}';
  }

  /// Formats [fraction], from 0 to 1, as a percentage.
  String formatPercentage(double fraction) {
    final number = (fraction * 100)
        .toStringAsFixed(1)
        .replaceFirst('.', decimalSeparator);
    return '$number$percentSuffix';
  }

  String formatTimeRemaining(DateTime endsAt) {
    if (timeRemainingFormatter case final format?) return format(endsAt);
    _registerTimeagoLocales();
    return timeago.format(
      endsAt,
      locale: _timeagoMessages.containsKey(languageCode)
          ? _timeagoLocale(languageCode)
          : languageCode,
      allowFromNow: true,
    );
  }
}

/// "in 10 days" reads better after "Ends:" than "10 days from now".
class _EnMessages extends timeago.EnMessages {
  @override
  String prefixFromNow() => 'in';
  @override
  String suffixFromNow() => '';
}

final _timeagoMessages = <String, timeago.LookupMessages>{
  'en': _EnMessages(),
  'it': timeago.ItMessages(),
  'fr': timeago.FrMessages(),
  'es': timeago.EsMessages(),
  'de': timeago.DeMessages(),
};

/// `timeago` locales are global, so use private names to leave the host app's
/// own messages alone.
String _timeagoLocale(String languageCode) => 'simple_polls_$languageCode';

var _timeagoLocalesRegistered = false;

void _registerTimeagoLocales() {
  if (_timeagoLocalesRegistered) return;
  _timeagoLocalesRegistered = true;
  _timeagoMessages.forEach((languageCode, messages) {
    timeago.setLocaleMessages(_timeagoLocale(languageCode), messages);
  });
}
