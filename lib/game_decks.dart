/// All game data is local. The decks contain no user answers.
const gameTitles = <String>[
  'How well do you know me?',
  'Would you rather?',
  'Who’s more likely?',
  'This or that',
  'Truth or dare',
  'Two truths and a lie',
  'Guess the memory',
  'Couples trivia',
  'Finish my sentence',
  'Emoji challenge',
  'Love bingo',
  'Spin the wheel',
  'Draw and guess',
  'Couples escape room',
  'Secret missions',
  'Love auction',
  'Perfect date builder',
  'Guess my top five',
  'Story together',
  'Couples championship',
];

const gameRules = <String>[
  'Pick your answer in secret. Pass the device and see if your partner can guess it. Take turns leading.',
  'Both make the same impossible choice in secret. Compare answers and tell each other why.',
  'Vote for one of you in secret. How often do your votes agree?',
  'Go with your gut. Pick a favorite each, then see whether you matched. Try to beat the clock!',
  'Take turns choosing a question or a playful task. Skip anything, for any reason.',
  'Write three things about yourself. Make the last one a lie. We’ll mix them up for your partner to find.',
  'Describe a place or time you both remember without naming it. Your partner guesses, then you judge together.',
  'Work as a team. Pick one answer together, then check the explanation.',
  'Complete the same sentence in secret. Reveal your endings together and look for common ground.',
  'Pick something from the category and describe it using only emojis. Your partner has to decode it.',
  'Complete a row, column or diagonal together. Tap squares as you go.',
  'Spin for an activity. Try it together or spin again for something else.',
  'Sketch the secret word with one finger. Pass the drawing to your partner to guess. Keep an eye on the timer!',
  'Crack three locks. Each partner reads one clue in secret. Talk to combine them, then enter the code together.',
  'Read a private mission each. Try both without giving the surprise away. Reveal the missions together.',
  'Each person starts with 100 coins. Bid in secret for each imaginary experience. Both spend their bids, so save coins for later!',
  'Pick each part of a date individually. Shared picks win. For a split vote, take turns choosing whose idea goes in the plan.',
  'Rank five things from favorite to least favorite, then pass the device. Can your partner predict your order?',
  'Build one little story, one line at a time. Pass the device after every turn. Read your masterpiece together.',
  'Team up across five mini-games. Collect a point for every match or correct guess and try for a clean sweep.',
];

typedef CardData = ({String question, List<String> picks});
CardData _card(String line) {
  final parts = line.split('|');
  return (question: parts.first, picks: parts.skip(1).toList());
}

const _know = [
  'What do I reach for on a rough day?|An old movie|My favorite meal|Fresh air|A huge hug',
  'What would I rescue from a time capsule?|Pictures|Letters|My first phone|Toys',
  'Which class would I sign us up for?|Pottery|Improv|Salsa|Pasta making',
  'Which travel mishap would bother me most?|Lost suitcase|No signal|Missed train|Rain every day',
  'What do I do first at a party?|Find a friend|Meet new people|Greet the pet|Check the snacks',
  'Which would I put in our dream home?|Library|Garden|Cinema|Games room',
  'What’s my ideal start to the weekend?|Long lie-in|Quick run|Brunch|Day trip',
  'What would I enter at a fair?|A pie|A prize vegetable|A photo|A dance contest',
  'Where would I linger the longest?|Record shop|Bookshop|Market|Gallery',
  'Which kind of surprise would I love?|A handwritten note|Dinner out|A weekend away|A day off chores',
  'Which would tempt me out of bed early?|Sunrise hike|An empty beach|Fresh pastries|A flight',
  'What would I collect if space were free?|Art|Instruments|Plants|Vintage cars',
];
const _rather = [
  'Pick our holiday|A week on a houseboat|A week in a treehouse',
  'Live with one quirk|We rhyme every sentence|We sing every greeting',
  'Win a lifetime supply|Fresh flowers|Fresh bread',
  'Choose our tiny business|Midnight bakery|Sunrise kayak tours',
  'Try a little time travel|Revisit our first day|See us in ten years',
  'Get a new skill|Play every instrument|Speak every language',
  'Choose a surprise|A mystery train trip|A chef at home',
  'Step on stage together|Duet at a concert|Improv scene on TV',
  'Keep one luxury|Never do dishes|Never do laundry',
  'Add a free room|Rooftop greenhouse|Basement cinema',
  'Become a team|Wildlife photographers|Dessert judges',
  'Find a secret door|It leads to the moon|It leads under the sea',
];
const _likely = [
  'Get lost following a map?',
  'Start a dance party while cooking?',
  'Name a houseplant?',
  'Talk to a stranger’s dog before its owner?',
  'Win a pub quiz on a lucky guess?',
  'Cry at a happy ending?',
  'Invent a new holiday?',
  'Pack for a week for one night away?',
  'Order dessert before dinner?',
  'Organize a surprise weekend?',
  'Fall asleep halfway through a thriller?',
  'Remember what we wore on our first date?',
  'Build a pillow fort on a rainy day?',
  'Make a playlist for a five-minute drive?',
  'Walk into a room and forget why?',
];
const _quick = [
  'Sunrise|Sunset',
  'Beach|Mountains',
  'Sweet|Salty',
  'Picnic|Fine dining',
  'Dancing|Singing',
  'Cozy night|Big party',
  'Books|Films',
  'Train|Road trip',
  'Tiny cabin|Loft apartment',
  'Pizza|Tacos',
  'Comedy|Mystery',
  'Handwritten letter|Voice note',
  'Board games|Video games',
  'Cat café|Dog park',
  'Coffee|Tea',
  'Early bird|Night owl',
  'Surprise|Plan',
];
const _truth = [
  'What did you notice about me first?|Make up a five-second theme tune for us.',
  'What’s a small kindness you still remember?|Give an Oscar speech thanking me for something tiny.',
  'What’s your silliest comfort ritual?|Make up a silly handshake together.',
  'Which of our jokes still makes you smile?|Narrate our last meal like a sports commentator.',
  'What did you want to be at six?|Mime your favorite day of the week.',
  'What tiny thing makes you feel loved?|Deliver a compliment like a weather forecast.',
  'What’s a habit of mine you secretly love?|Invent a dance move named after us.',
  'Which embarrassing song do you still love?|Pretend to advertise a nearby object.',
  'What would you love to try together?|Describe me using five food metaphors.',
];
const _trivia = [
  'Which planet has the longest day (one spin)?|Venus|Earth|Jupiter|Venus takes around 243 Earth days to rotate once.',
  'Where did the tango develop?|The Río de la Plata region|Paris|Madrid|Tango grew in Buenos Aires and Montevideo.',
  'Which animals sometimes hold paws while resting on water?|Sea otters|Beavers|Walruses|Sea otters can link paws to avoid drifting apart.',
  'What does the Japanese word “koi” mean besides a fish?|Romantic love|A shared meal|Sunrise|Different Japanese characters for koi can refer to love or carp.',
  'Which bird often performs a synchronized dance with a mate?|Crane|Kiwi|Emu|Crane pairs bow and leap as part of their dances.',
  'Which flower gives us vanilla pods?|Orchid|Rose|Tulip|Vanilla comes from the fruit of a climbing orchid.',
  'Which city has a famous Bridge of Sighs by the Doge’s Palace?|Venice|Florence|Naples|The enclosed limestone bridge crosses the Rio di Palazzo.',
  'Which world has a heart-shaped region called Tombaugh Regio?|Pluto|Mars|Mercury|New Horizons photographed Pluto’s icy heart in 2015.',
  'What is the smallest prime number?|2|1|3|Two is the only even prime number.',
  'How many hearts does an octopus have?|3|2|4|Two pump blood to the gills and one to the rest of the body.',
];
const _ends = [
  'One day I’d love us to…',
  'Our best inside joke started when…',
  'I knew we clicked when…',
  'We make a great team because…',
  'I feel most at home when…',
  'A little tradition we could start is…',
  'I wish we had a photo of…',
  'The soundtrack of our life needs…',
  'A day that deserves a sequel is…',
];
const _missions = [
  'Get your partner to laugh using a made-up word.',
  'Slip a genuine compliment into a story.',
  'Get your partner to say the name of a fruit.',
  'Find out which city your partner wants to visit next.',
  'Make your partner smile using only gestures.',
  'Mention a favorite memory without saying the word “remember”.',
  'Get your partner to hum a tune.',
  'Invent a secret greeting with your partner.',
];
const _bids = [
  'A year of free brunches',
  'A private island for a week',
  'A magic laundry basket',
  'A front row seat at any concert',
  'An extra Sunday every week',
  'A personal chef for a month',
  'A free flight anywhere',
  'A library of unreleased movies',
  'Breakfast in bed every Friday',
];
const _lock = [
  'Three digits, one way out|The first digit is 4. The next is double it.|The last digit is three less than the middle one.|485|Start with 4, then double, then subtract 3.',
  'The missing train|Our train leaves at 6 in the evening. Use a 24-hour clock.|The minutes equal half an hour plus a quarter hour. Enter HHMM.|1845|Convert 6 PM to 18 hours.',
  'Room with a view|The first digit is the sides of a triangle. The last is twice the first.|The middle digit is the sum of the other two.|396|Three sides, then double that for the final digit.',
  'The lighthouse|Start with the number of days in a week. End with the number of wheels on a bicycle.|The middle digit is the first minus the last.|752|Subtract the wheels from the days.',
  'Stargazing|Put the number of planets in our solar system first. Put the number of Earth moons last.|The middle digit is the first divided by two.|841|Pluto is a dwarf planet.',
];
const wheelOptions = [
  'Dance for a minute',
  'Plan a mini picnic',
  'Swap compliments',
  'Doodle each other',
  'Share a happy memory',
  'Pick a song each',
  'Make up a handshake',
  'Tell your worst joke',
];
const _decks = <List<String>>[
  _know,
  _rather,
  _likely,
  _quick,
  _truth,
  ['Three statements'],
  ['A day only we know'],
  _trivia,
  _ends,
  [
    'A movie',
    'A place',
    'A favorite meal',
    'A song',
    'A TV show',
    'An animal',
    'A shared memory',
  ],
  ['Bingo'],
  ['Wheel'],
  [
    'Lighthouse',
    'Ice cream truck',
    'Skateboard',
    'Campfire',
    'Snow globe',
    'Jellyfish',
    'Birthday cake',
    'Pancakes',
    'Roller coaster',
    'Pineapple',
    'Sneaker',
    'Hot air balloon',
    'Postcard',
    'Headphones',
    'Backpack',
    'Rainbow',
  ],
  _lock,
  _missions,
  _bids,
  [
    'Where?|At home|In a park|In town',
    'What’s on the menu?|A shared dessert|Picnic snacks|Takeout',
    'How do we end it?|A favorite song|A silly selfie|A round of trivia',
  ],
  [
    'Dream days off|Read|Hike|Brunch|Sleep|Game',
    'Desserts|Ice cream|Brownies|Fruit|Cookies|Cheesecake',
    'Little gestures|Hugs|Notes|Flowers|Compliments|Help with chores',
    'Movie genres|Comedy|Romance|Action|Drama|Sci-fi',
  ],
  [
    'An unexpected parcel arrives…',
    'A door appears in our kitchen…',
    'A cat gives us a map…',
    'We wake up on a tiny island…',
    'The moon sends us a letter…',
  ],
  ['Team challenge'],
];

const championship = [0, 1, 2, 3, 7];
int roundsFor(int game) => switch (game) {
  5 || 6 || 17 => 2,
  10 || 11 || 14 => 1,
  15 || 19 => 5,
  18 => 6,
  _ => 3,
};

List<CardData> dealGame(int game, String a, String b) {
  if (game == 19) {
    return championship.map((id) => dealGame(id, a, b).first).toList();
  }
  final deck = [..._decks[game]];
  if (game != 16) deck.shuffle();
  return [
    for (final line in deck)
      if (game == 2)
        (question: line, picks: [a, b])
      else if (game == 3)
        _card('Which one?|$line')
      else if (game == 4)
        _card('Choose together|$line')
      else
        _card(line),
  ];
}

const truthModes = <String, List<String>>{
  'Funny': _truth,
  'Romantic': [
    'Which of my compliments stayed with you?|Write a three-line love letter on the spot.',
    'What would our ideal Sunday look like?|Make a bouquet using imaginary flowers and explain each one.',
    'Which song belongs to us?|Hum a tune for me to finish.',
    'What is your favorite way to show affection?|Act out a scene from our imaginary romantic comedy.',
    'Where would you like to watch the stars with me?|Invent a constellation for us and name it.',
  ],
  'Adventure': [
    'Which trip would you take again tomorrow?|Plan an adventure within a ten-minute walk.',
    'What is your most unexpected travel memory?|Describe your dream destination without naming it.',
    'What dish would you cross an ocean to try?|Invent a snack for a very long train ride.',
    'Would you rather travel light or have everything on hand?|Pick three objects to take on a desert island.',
    'What would you want to try on a rainy day away?|Plan an indoor scavenger hunt with three clues.',
  ],
  'Deep': [
    'What does rest mean to you lately?|Take a full minute to listen without interrupting.',
    'When did you last change your mind about something important?|Name two things you have learned from me.',
    'What small act of trust makes a big difference to you?|Thank me for something that usually goes unnoticed.',
    'Which dream keeps popping up in your thoughts?|Share a first step toward one shared dream.',
    'What part of your day would you love me to understand better?|Draw a little map of a place that feels like home.',
  ],
  'Long-distance': [
    'What everyday detail do you miss most when we’re apart?|Pick a recipe to cook on our next call.',
    'How do you like to feel connected on a busy day?|Draft a five-word message for tomorrow morning.',
    'Which little routines would you like to share from afar?|Choose a song to start our next virtual date.',
    'What helps when you miss someone?|Describe the view you would show me on a walk.',
    'Which day apart would you love to tell me more about?|Plan a two-minute surprise for our next call.',
  ],
};
List<CardData> dealTruth(String mode) =>
    truthModes[mode]!.map((s) => _card('Choose together|$s')).toList()
      ..shuffle();
