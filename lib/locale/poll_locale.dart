// Labels and time formatting for `SimplePoll`. Use a built-in locale or
// construct one to override any label or add a language.
import 'package:flutter/foundation.dart';
import 'package:timeago/timeago.dart' as timeago;

typedef PollTimeRemainingFormatter = String Function(DateTime endsAt);

@immutable
class PollLocale {
  /// The `timeago` locale used to format the time left, e.g. `'it'`. `it`,
  /// `fr`, `es`, and `de` are built in; register any other with
  /// `timeago.setLocaleMessages`.
  final String languageCode;
  final String votesLabel;
  final String endsLabel;
  final String pollingEndedLabel;
  final String undoLabel;
  final String voteButtonLabel;

  /// Screen reader label for the user's own pick in the results.
  final String selectedLabel;

  /// Screen reader label for the option(s) with the most votes.
  final String leadingLabel;

  /// Replaces the `timeago` formatting of the time left.
  final PollTimeRemainingFormatter? timeRemainingFormatter;

  const PollLocale({
    required this.languageCode,
    required this.votesLabel,
    required this.endsLabel,
    required this.pollingEndedLabel,
    required this.undoLabel,
    required this.voteButtonLabel,
    this.selectedLabel = 'Selected',
    this.leadingLabel = 'Leading',
    this.timeRemainingFormatter,
  });

  static const en = PollLocale(
    languageCode: 'en',
    votesLabel: 'votes',
    endsLabel: 'Ends',
    pollingEndedLabel: 'Polling Ended',
    undoLabel: 'undo',
    voteButtonLabel: 'Vote',
  );

  static const it = PollLocale(
    languageCode: 'it',
    votesLabel: 'voti',
    endsLabel: 'Finisce',
    pollingEndedLabel: 'Sondaggio terminato',
    undoLabel: 'annulla',
    voteButtonLabel: 'Vota',
    selectedLabel: 'Selezionato',
    leadingLabel: 'In testa',
  );

  static const fr = PollLocale(
    languageCode: 'fr',
    votesLabel: 'votes',
    endsLabel: 'Prend fin',
    pollingEndedLabel: 'Sondage terminé',
    undoLabel: 'annuler',
    voteButtonLabel: 'Voter',
    selectedLabel: 'Sélectionné',
    leadingLabel: 'En tête',
  );

  static const es = PollLocale(
    languageCode: 'es',
    votesLabel: 'votos',
    endsLabel: 'Termina',
    pollingEndedLabel: 'Encuesta finalizada',
    undoLabel: 'deshacer',
    voteButtonLabel: 'Votar',
    selectedLabel: 'Seleccionado',
    leadingLabel: 'A la cabeza',
  );

  static const de = PollLocale(
    languageCode: 'de',
    votesLabel: 'Stimmen',
    endsLabel: 'Endet',
    pollingEndedLabel: 'Umfrage beendet',
    undoLabel: 'rückgängig machen',
    voteButtonLabel: 'Abstimmen',
    selectedLabel: 'Ausgewählt',
    leadingLabel: 'Führend',
  );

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

final _timeagoMessages = <String, timeago.LookupMessages>{
  'it': timeago.ItMessages(),
  'fr': timeago.FrMessages(),
  'es': timeago.EsMessages(),
  'de': timeago.DeMessages(),
};

/// `timeago` locales are global, so use private names to leave the host app's
/// own messages alone.
String _timeagoLocale(String languageCode) => 'simple_polls_$languageCode';

var _timeagoLocalesRegistered = false;

/// `timeago` only ships English messages registered by default.
void _registerTimeagoLocales() {
  if (_timeagoLocalesRegistered) return;
  _timeagoLocalesRegistered = true;
  _timeagoMessages.forEach((languageCode, messages) {
    timeago.setLocaleMessages(_timeagoLocale(languageCode), messages);
  });
}
