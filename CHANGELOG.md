## 4.0.0

* BREAKING: `PollOption.voteCount` and `Poll.totalVotes` are now nullable. Pass
`voteCount: null` when a count is unknown, e.g. while the server hides the
results, and results leave out the numbers instead of showing 0%.
* BREAKING: `Poll.copyWith` and `PollOption.copyWith` now clear a nullable field
when passed null, e.g. `endsAt: null`. Leave it out to keep the current value.
* BREAKING: `simple_polls.dart` no longer exports the package's own widget
previews.
* Added `Poll.id`. Set it when a `SimplePoll` can switch between polls: picks
that weren't submitted, or a vote still submitting, no longer carry over to
another poll. Without an `id`, the title and option labels are now compared
along with the option ids, so changing them clears unsubmitted picks.
* Added `Poll.voterCount`. When set, results show each option's share of the
voters instead of the votes, and the status shows e.g. "12 voters". Added
`PollLocale.votersLabel` and `singleVoterLabel` for it.
* Added `Poll.isClosed` to end a poll whatever the device clock says.
* Added `SimplePoll.showResults` to show the results without voting.
* Added `SimplePoll.initialSelection` and `onSelectionChanged` to keep the picks
in a multi-select poll that haven't been submitted, e.g. in a scrolling list.
* Added `PollStyle.buttonShadows`. Set it to false to remove the shadows of the
option and Vote buttons, e.g. in long lists.
* Added `PollLocale.singleVoteLabel`, so one vote reads "1 vote" instead of
"1 votes", and `PollLocale.decimalSeparator` and `percentSuffix`, so percentages
read "33,3%" in Italian and "33,3 %" in French, Spanish, and German. Custom
locales keep their current text unless they set these.
* `Poll.title` is now optional, and an empty title no longer takes up space.
* `Poll`s with equal fields are now `==`.
* The time left in English now reads "Ends: in 10 days" instead of "Ends: 10
days from now".
* The built-in locales no longer replace the app's own `timeago` messages, or
use them. Pass `timeRemainingFormatter` to change how the time left reads.
* A failed vote without an `onVoteError` is now reported through
`FlutterError.reportError` instead of being dropped.
* Result bars only grow in when a poll switches from voting to results, not each
time it scrolls into view.
* The other options, and undo, are disabled while a vote is submitting.
* Screen readers announce each result's label, badges, and percentage together.
* Material 3 results mirror their padding in right-to-left layouts, and the
check on the user's pick uses the theme's primary color instead of green.
* Fixed polls sometimes staying open after `endsAt`, and never closing on the
web when `endsAt` was more than about 24 days away.
* Voting in a multi-select poll and undo no longer go through once a poll has
ended but the screen hasn't updated yet.
* `Poll.withVoteApplied` no longer returns negative vote counts, and negative
counts no longer crash the Material 3 results.

## 3.1.0

* Option labels are start-aligned and wrap onto multiple lines instead of
being centered and truncated with an ellipsis.

## 3.0.0

* Switched to `material_ui`. Requires Flutter 3.47.0 or newer.
* BREAKING: polls now use Material 3 Expressive by default: a rounded card,
Expressive buttons whose shape morphs when pressed or selected, spring
animated result bars, and Material shapes for the selection indicator, the
user's pick, the leading option(s), the submitting loader, and ended polls.
Pass `PollStyle(variant: StyleVariant.material3)` to keep the 2.x look.
* Added `PollStyle.variant`, `progressBarHeight`, and `containerRadius`.
`PollStyle.padding` and `optionShape` are now nullable and default per
variant.
* Added `PollLocale.selectedLabel` and `leadingLabel` for screen readers.
* BREAKING: `PollLocale` takes a required `languageCode` (the `timeago`
locale) instead of a required `formatTimeRemaining` function.
`formatTimeRemaining` is now a method; pass `timeRemainingFormatter` to
replace the `timeago` formatting.
* Fixed Italian and French translations: votes are "voti"/"votes" (were
"sondaggi"/"les sondages", meaning polls) and Italian undo is "annulla".
* Undo is now a real button (touch target and semantics) in both variants.
* Text uses the theme's text styles instead of fixed font sizes.

## 2.0.0

* BREAKING: API redesign
* `SimplePollsWidget` -> `SimplePoll<T>`, `PollFrameModel` -> `Poll<T>`,
`PollOptions` -> `PollOption<T>` (`id` is now generic instead of `dynamic`).
* The widget no longer mutates its model. It is a fully controlled widget:
it takes an immutable `Poll<T>` plus a `PollVote<T>?`, and reports intended
changes through a single `onVoteChanged` callback instead of the old
`onSelection`/`onMultiSelection`/`onReset` trio. `onVoteChanged` returns
`FutureOr<void>` so a network call can be awaited before the vote is
reflected, and a new `onVoteError` callback reports failures.
* Added `Poll.withVoteApplied(...)` to compute updated vote counts after a
vote changes.
* `margin`/`padding`/`decoration`/`optionsStyle`/`optionsBorderShape`
constructor parameters replaced by a single `style: PollStyle(...)`.
* `languageCode` string + hardcoded translation maps replaced by a
pluggable `locale: PollLocale` (built-in `PollLocale.en/.it/.fr/.es/.de`).
* `PollFrameModel.title` is now a `String` instead of a `Widget` (use the
new `titleBuilder` for custom rendering).
* Renamed internal widgets: `PollButtonsWidget` -> `PollOptionButton`,
`PollResultsWidget` -> `PollOptionResult`, `PollStatusWidget` ->
`PollStatusBar`, `CustomLinearProgressBar` -> `PollProgressBar`.

## 1.0.0

* Initial release.

## 1.0.1

* Minor changes.

## 1.0.2

* Minor changes on readme file, attached screenshots.

## 1.0.3

* Added a functionality to hide undo button on timer expire and added more documentation.

## 1.0.4

* Corrected and added more documentation.

## 1.0.5

* Now onselection method of SimplePollsWidget will return 2 objects as show below. This change was done because a loop was needed to get the selectd option now it just returns the options which registered a tap.
New:
onSelection: (PollFrameModel model, PollOptions selectedOptionModel) {
            print('Now total polls are : ' + model.totalPolls.toString());
            print('Selected option has label : ' + selectedOptionModel.label);
},

Old:
onSelection: (PollFrameModel model) {
        print('Now total polls are : ' + model.totalPolls.toString());
},

## 1.0.6

* Now user can set custom border shape of option and can pass a function onreset which will be called when poll is editable.

## 1.0.7

* Minor optimizations.

## 1.0.8

* Minor optimizations.
