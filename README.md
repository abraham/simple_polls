# simple_polls

simple_polls widget is polling widget with language localizations.

> [!NOTE]
> Version 4.0.0 makes vote counts nullable and lets `copyWith` clear fields,
> with breaking changes to `Poll` and `PollOption` — see the
> [CHANGELOG](CHANGELOG.md).

## Example

for full example please view example/main.dart.

```dart
Poll<int>? poll = Poll(
  id: 'poll-1', // Keeps picks from carrying over between polls.
  title: 'This is the title of poll. This is the title of poll. This is the title of poll.',
  endsAt: DateTime.now().toUtc().add(Duration(days: 10)),
  isEditable: true,
  options: <PollOption<int>>[
    PollOption(id: 1, label: 'Option 1', voteCount: 40),
    PollOption(id: 2, label: 'Option 2', voteCount: 25),
    PollOption(id: 3, label: 'Option 3', voteCount: 35),
  ],
);

PollVote<int>? vote;

// SimplePoll is a fully controlled widget: it never mutates poll/vote,
// it only reports the user's intent through onVoteChanged.
SimplePoll<int>(
  poll: poll,
  vote: vote,
  onVoteChanged: (newVote) {
    print('Selected option ids: ${newVote?.selectedOptionIds}');
    setState(() {
      poll = poll.withVoteApplied(previousVote: vote, newVote: newVote);
      vote = newVote;
    });
  },
)
```

Polls use Material 3 Expressive by default. For the 2.x look, pass
`style: PollStyle(variant: StyleVariant.material3)`.

### Polls from a server

```dart
SimplePoll<int>(
  poll: Poll(
    id: data.id,
    title: data.question,
    endsAt: data.endsAt,
    isClosed: data.ended, // Ends the poll even if the device clock is wrong.
    allowsMultipleAnswers: true,
    voterCount: data.voterCount, // Shares are of voters instead of votes.
    options: [
      for (final option in data.options)
        // A null voteCount means unknown: no numbers are shown.
        PollOption(id: option.id, label: option.label, voteCount: option.votes),
    ],
  ),
  vote: vote,
  onVoteChanged: submitVote,
  showResults: isAuthor, // Shows the results without voting.

  // Keeps multi-select picks when a list disposes the poll.
  initialSelection: drafts[data.id],
  onSelectionChanged: (selection) => drafts[data.id] = selection,
)
```

## Screenshots

|  | Options | Results |
| --- | --- | --- |
| English | ![English poll options](https://raw.githubusercontent.com/abraham/simple_polls/main/example/images/en_options.png) | ![English poll results](https://raw.githubusercontent.com/abraham/simple_polls/main/example/images/en_results.png) |
| Italian | ![Italian poll options](https://raw.githubusercontent.com/abraham/simple_polls/main/example/images/it_options.png) | ![Italian poll results](https://raw.githubusercontent.com/abraham/simple_polls/main/example/images/it_results.png) |

>NOTE:
>Built-in locales are `PollLocale.en` (default), `.it`, `.fr`, `.es`, `.de`.
>Construct a custom `PollLocale` to add another language or override any label.
>This widget does not translate the poll title/options, they should be translated by the caller.
