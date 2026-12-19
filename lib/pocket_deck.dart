/// Stable order for the PD1 invitation format. No player answers are recorded.
enum PocketKind {
  cheer(
    'Good news club',
    2,
    'Celebrate',
    'Let a little win have its moment.',
    [
      'Something finally clicked',
      'A kind thing somebody did',
      'A tiny win nobody saw',
      'A choice you feel good about',
      'Something that made you laugh',
      'A good surprise',
      'A skill that got a little easier',
      'A moment you want to replay',
    ],
    [
      'Tell the story behind the card. Small moments count. A favorite memory works too.',
      'Give the story a joyful headline. Ask what made that moment special. Give them time to answer.',
      'Swap roles. Find a win of your own, then let your partner interview you about it.',
      'Invent a ridiculous two-second celebration. A sound, a wave or an emoji all count. Try it together.',
    ],
  ),
  thanks(
    'Little things',
    2,
    'Celebrate',
    'Spot the kindness behind an everyday act.',
    [
      'A moment of patience',
      'Something they remembered',
      'A way they made space for you',
      'A small effort that saved the day',
      'A joke at just the right time',
      'Something they made easier',
      'A quiet show of courage',
      'A time they looked out for someone',
    ],
    [
      'Describe a real thing your partner did. Leave out one detail and see if they remember it.',
      'Guess the detail, then listen. Your partner can name one quality they noticed in you.',
      'Trade places. Offer a specific thank-you of your own. What did you notice about how they did it?',
      'Pick a name for this little superpower. Keep it between you or simply say thanks.',
    ],
  ),
  echo(
    'Echo back',
    5,
    'Unwind',
    'Take a turn being heard without fixing anything.',
    [
      'An ordinary part of today',
      'A small thing you are looking forward to',
      'A part of your day that felt busy',
      'A place where you feel at ease',
      'Something you wish you had more time for',
      'A moment you felt like yourself',
      'Something new you are learning',
      'A change in your routine',
    ],
    [
      'Pick a light topic. Ask for listening, encouragement or ideas. Then say as much or as little as you like.',
      'Reflect one detail you heard. Ask “Did I get that right?” Leave room for a correction. Offer ideas only if invited.',
      'Swap. The new speaker chooses the kind of support they want. The new listener checks what they heard.',
      'Each name one thing the other person did that felt comfortable. Quiet time is fine too.',
    ],
  ),
  postcard(
    'Sound postcards',
    5,
    'Unwind',
    'Build a tiny scene with sounds and clues.',
    [
      'Sunday in a seaside town',
      'A train café in the rain',
      'A warm kitchen at midnight',
      'A garden before sunrise',
      'The quietest place on the moon',
      'A snowy cabin with a fireplace',
      'A bookstore with a sleepy cat',
      'An orchard on a breezy day',
    ],
    [
      'Imagine this scene. Choose a secret object there. Make a sound or type a sound effect to hint at it.',
      'Guess the object. Add a tiny detail to the scene. Your partner can reveal the answer now.',
      'Swap roles. Pick a different object. Try a sound effect or a three-word description this time.',
      'Make up a postcard caption together. Each person contributes three words.',
    ],
  ),
  invention(
    'Odd inventions',
    5,
    'Play',
    'Team up to sell a wonderfully useless idea.',
    [
      'A toaster that gives compliments',
      'An umbrella for a very small cloud',
      'A sofa that books holidays',
      'A pair of socks that never agree',
      'A spoon that predicts the weather',
      'A lamp for a nocturnal detective',
      'A suitcase with stage fright',
      'A kettle that translates cat purrs',
    ],
    [
      'Pitch this invention in a single sentence. Give your imaginary customer a memorable name.',
      'Add a totally unexpected feature. Start with “Yes, and it also…”',
      'Swap roles. The second inventor picks one drawback. The first inventor turns it into the best selling point.',
      'Perform a tiny advertisement together. One person does the voice, the other adds sound effects or emoji.',
    ],
  ),
  hunt(
    'Pocket museum',
    10,
    'Play',
    'Curate a two-object exhibition wherever you are.',
    [
      'Something with a surprising texture',
      'An object that could be a spaceship',
      'Something with a better past than it seems',
      'The unofficial mascot of your day',
      'Something that deserves a trophy',
      'An object from a tiny imaginary city',
      'A shape that makes you smile',
      'An ordinary thing with a secret talent',
    ],
    [
      'Pick a nearby object or picture one in your mind. Describe it with three clues. No photo needed.',
      'Make a guess. Give the object a very serious museum title, then ask for the real story.',
      'Switch curators. The second player offers three clues about another object. Give it a title too.',
      'Decide how the exhibits are connected. Give your two-object museum a name and an opening ceremony.',
    ],
  );

  const PocketKind(
    this.title,
    this.minutes,
    this.mood,
    this.summary,
    this.cards,
    this.steps,
  );
  final String title, mood, summary;
  final int minutes;
  final List<String> cards, steps;
}

const cardsPerPocket = 8;
const pocketSteps = 4;

class PocketCard {
  const PocketCard(this.kind, this.index);
  final PocketKind kind;
  final int index;
  int get id => kind.index * cardsPerPocket + index;
  String get prompt => kind.cards[index];
  String get code => 'PD1-${(id + 1).toString().padLeft(2, '0')}';
  static PocketCard? fromId(int value) {
    if (value < 0 || value >= PocketKind.values.length * cardsPerPocket) {
      return null;
    }
    return PocketCard(
      PocketKind.values[value ~/ cardsPerPocket],
      value % cardsPerPocket,
    );
  }

  static PocketCard? parse(String input) {
    final match = RegExp(
      r'^PD1-([0-9]{2})$',
    ).firstMatch(input.trim().toUpperCase());
    return match == null ? null : fromId(int.parse(match[1]!) - 1);
  }
}

List<PocketKind> pocketOptions(int minutes, String mood) => [
  for (final kind in PocketKind.values)
    if ((minutes == 0 || kind.minutes <= minutes) &&
        (mood == 'Any mood' || mood == kind.mood))
      kind,
];
