/// English prompts. Preserve ordering for saved catalog references.
const questions = <({String category, String text})>[
  (category: "Memories", text: "What tiny moment with me would you relive?"),
  (
    category: "Memories",
    text: "Which sound takes you back to our first days together?",
  ),
  (
    category: "Memories",
    text: "What ordinary place feels special because of us?",
  ),
  (category: "Memories", text: "What did you notice about me before we spoke?"),
  (
    category: "Memories",
    text: "Which of our plans turned out better after going wrong?",
  ),
  (
    category: "Memories",
    text: "Which picture of us could you describe with your eyes closed?",
  ),
  (
    category: "Memories",
    text: "What do you remember about the first time we got the giggles?",
  ),
  (
    category: "Everyday life",
    text: "What is your favorite five minutes of an ordinary morning?",
  ),
  (
    category: "Everyday life",
    text: "Which chore would you happily trade with me forever?",
  ),
  (
    category: "Everyday life",
    text: "What do you always check before leaving the house?",
  ),
  (
    category: "Everyday life",
    text: "When does a busy day start to feel like yours again?",
  ),
  (
    category: "Everyday life",
    text: "Which routine of mine have you quietly adopted?",
  ),
  (
    category: "Everyday life",
    text: "Where do you sit when you have the whole place to yourself?",
  ),
  (
    category: "Everyday life",
    text: "Which small luxury makes a weekday feel like a holiday?",
  ),
  (
    category: "Funny",
    text: "If our kitchen could leave us a review, what would it say?",
  ),
  (
    category: "Funny",
    text: "Which object in our home would make the worst roommate?",
  ),
  (
    category: "Funny",
    text: "What ridiculous skill would win you a very specific world title?",
  ),
  (
    category: "Funny",
    text:
        "What would a nature documentary narrator say about my morning routine?",
  ),
  (
    category: "Funny",
    text: "Which word sounds funniest after you repeat it five times?",
  ),
  (
    category: "Funny",
    text: "If you had to haunt a shop, which one would you choose?",
  ),
  (
    category: "Funny",
    text:
        "What excuse would our future selves give for arriving late to dinner?",
  ),
  (
    category: "Romance",
    text: "How can I make the middle of your week feel romantic?",
  ),
  (
    category: "Romance",
    text: "What would you name a candle inspired by our first date?",
  ),
  (
    category: "Romance",
    text: "Which song would you play for a kitchen slow dance?",
  ),
  (
    category: "Romance",
    text: "Where would you hide a note for me to find years later?",
  ),
  (category: "Romance", text: "What kind of compliment makes you blush?"),
  (category: "Romance", text: "What does an unhurried hello look like to you?"),
  (
    category: "Romance",
    text:
        "What small tradition would you like to start on our next anniversary?",
  ),
  (
    category: "Childhood",
    text: "Which childhood game would you like to teach me?",
  ),
  (
    category: "Childhood",
    text: "What smell brings back a room you grew up in?",
  ),
  (
    category: "Childhood",
    text: "Which school subject would little you have taught brilliantly?",
  ),
  (
    category: "Childhood",
    text: "What did you think adulthood would feel like at age eight?",
  ),
  (
    category: "Childhood",
    text: "Which snack did you hope to find in your lunch?",
  ),
  (
    category: "Childhood",
    text: "Where would I have found you on a rainy afternoon as a kid?",
  ),
  (
    category: "Childhood",
    text: "Which story did you want to hear again and again?",
  ),
  (
    category: "Dreams",
    text: "What would you try if the first ten attempts were free?",
  ),
  (
    category: "Dreams",
    text: "What would your dream workshop have on its shelves?",
  ),
  (
    category: "Dreams",
    text: "If we had a spare year, what could we build together?",
  ),
  (
    category: "Dreams",
    text: "Which dream of yours has changed shape over time?",
  ),
  (
    category: "Dreams",
    text: "What would you put on a postcard from your happiest future?",
  ),
  (category: "Dreams", text: "Whose work makes you want to create something?"),
  (
    category: "Dreams",
    text: "What is an ambition you would keep even if no one knew?",
  ),
  (
    category: "Future",
    text: "Which of our current habits do you hope we still have in ten years?",
  ),
  (
    category: "Future",
    text: "What do you imagine the view from our future window looks like?",
  ),
  (
    category: "Future",
    text: "Which milestone would you like us to invent for ourselves?",
  ),
  (
    category: "Future",
    text:
        "What might a perfect ordinary Tuesday look like five years from now?",
  ),
  (
    category: "Future",
    text: "Which future decision are you excited to make as a team?",
  ),
  (
    category: "Future",
    text: "What would you like to get a little easier for us next year?",
  ),
  (
    category: "Future",
    text: "What would you like an older version of us to remember about today?",
  ),
  (
    category: "Travel",
    text: "Which town would you want to explore before breakfast?",
  ),
  (
    category: "Travel",
    text: "What do you pack even when you probably won't need it?",
  ),
  (
    category: "Travel",
    text: "How would you spend four unexpected hours in a new city?",
  ),
  (category: "Travel", text: "What detail makes a place worth visiting twice?"),
  (
    category: "Travel",
    text: "Which trip would you like to take entirely by train?",
  ),
  (
    category: "Travel",
    text: "What would you bring me back from a day at the coast?",
  ),
  (
    category: "Travel",
    text: "How much of a holiday do you like to leave unplanned?",
  ),
  (category: "Food", text: "Which dish tastes most like a celebration to you?"),
  (
    category: "Food",
    text: "What three ingredients should always be in our kitchen?",
  ),
  (
    category: "Food",
    text: "If we opened a tiny cafe, what would sell out first?",
  ),
  (
    category: "Food",
    text: "What is the strangest food pairing you genuinely enjoy?",
  ),
  (category: "Food", text: "Which recipe do you want us to perfect together?"),
  (category: "Food", text: "What would you order if dessert came first?"),
  (
    category: "Food",
    text: "Which meal would you send me at the end of a long day?",
  ),
  (
    category: "Family",
    text:
        "Which tradition from your family or chosen family would you like to keep?",
  ),
  (
    category: "Family",
    text: "Who taught you a practical skill you use all the time?",
  ),
  (
    category: "Family",
    text: "What makes you feel welcomed at a big gathering?",
  ),
  (
    category: "Family",
    text: "What is a story people close to you love to retell?",
  ),
  (category: "Family", text: "Which holiday rule would you gladly change?"),
  (
    category: "Family",
    text: "Who do you wish we could invite over for a whole afternoon?",
  ),
  (
    category: "Family",
    text: "What could make visits with loved ones easier for us?",
  ),
  (
    category: "Friendship",
    text: "What was the first sign that we could be friends?",
  ),
  (
    category: "Friendship",
    text: "What kind of friend are you on a group trip?",
  ),
  (
    category: "Friendship",
    text: "Which friend has introduced you to something you now love?",
  ),
  (
    category: "Friendship",
    text: "How do you like to reconnect after a long silence?",
  ),
  (
    category: "Friendship",
    text: "What is the kindest favor a friend has done for you?",
  ),
  (
    category: "Friendship",
    text: "What do you want our friends to feel when they visit us?",
  ),
  (
    category: "Friendship",
    text: "Which activity would you like us to share with another couple?",
  ),
  (category: "Values", text: "What do you think is worth doing slowly?"),
  (category: "Values", text: "What makes you trust someone's judgment?"),
  (category: "Values", text: "Which belief have you revised since we met?"),
  (
    category: "Values",
    text: "What does a generous use of time look like to you?",
  ),
  (category: "Values", text: "When do you find it easiest to speak up?"),
  (
    category: "Values",
    text: "Which quality in other people makes you feel hopeful?",
  ),
  (
    category: "Values",
    text: "What matters more to you now than it did a year ago?",
  ),
  (
    category: "Communication",
    text: "How do you like me to check in when you go quiet?",
  ),
  (
    category: "Communication",
    text: "What helps you feel heard when we disagree?",
  ),
  (
    category: "Communication",
    text: "Which conversations are easier for you on a walk?",
  ),
  (category: "Communication", text: "How can we signal that we need a pause?"),
  (
    category: "Communication",
    text: "What makes a question feel curious and kind?",
  ),
  (
    category: "Communication",
    text: "What is something you prefer to talk through before deciding?",
  ),
  (
    category: "Communication",
    text: "How do you like to celebrate good news before discussing details?",
  ),
  (
    category: "Appreciation",
    text: "What did I do this week that made your day a little easier?",
  ),
  (
    category: "Appreciation",
    text: "What part of my personality shines when we are in a group?",
  ),
  (
    category: "Appreciation",
    text:
        "Which behind-the-scenes effort would you like me to notice more often?",
  ),
  (category: "Appreciation", text: "What do we do especially well as a team?"),
  (
    category: "Appreciation",
    text: "Which of my interests have you enjoyed learning about?",
  ),
  (
    category: "Appreciation",
    text: "What do you admire about how I treat strangers?",
  ),
  (
    category: "Appreciation",
    text: "Which ordinary moment recently made you glad we met?",
  ),
  (
    category: "Connection",
    text: "What helps you feel close to me when we are both busy?",
  ),
  (
    category: "Connection",
    text: "When do you feel most comfortable being completely silly with me?",
  ),
  (
    category: "Connection",
    text: "What do you wish we had more time to talk about?",
  ),
  (
    category: "Connection",
    text: "What tells you that you can let your guard down?",
  ),
  (
    category: "Connection",
    text: "Which small gesture helps you settle after a hard day?",
  ),
  (
    category: "Connection",
    text: "How would you like me to respond when you share a worry?",
  ),
  (
    category: "Connection",
    text: "When does silence between us feel especially good?",
  ),
  (category: "Money", text: "What small purchase has brought you lasting joy?"),
  (
    category: "Money",
    text: "What would make saving for a shared goal feel fun?",
  ),
  (
    category: "Money",
    text: "What does a good day out on a tiny budget look like?",
  ),
  (
    category: "Money",
    text: "Which experience would you happily save up for twice?",
  ),
  (
    category: "Money",
    text: "How often would you like to check in about shared expenses?",
  ),
  (category: "Money", text: "Which things do you love finding secondhand?"),
  (
    category: "Money",
    text: "What would make talking about money feel more comfortable?",
  ),
  (
    category: "Lifestyle",
    text: "How many plans make a weekend feel just full enough?",
  ),
  (category: "Lifestyle", text: "What sounds would you like to wake up to?"),
  (
    category: "Lifestyle",
    text: "What would you keep in a room devoted to your favorite hobby?",
  ),
  (
    category: "Lifestyle",
    text: "Which part of our neighborhood suits you best?",
  ),
  (category: "Lifestyle", text: "When do you get your best ideas?"),
  (
    category: "Lifestyle",
    text: "What would you like us to do more often without screens?",
  ),
  (
    category: "Lifestyle",
    text: "What is one item you could comfortably live without?",
  ),
  (
    category: "Commitment",
    text: "What does showing up for each other look like on a difficult week?",
  ),
  (
    category: "Commitment",
    text: "Which promise do you think is worth renewing often?",
  ),
  (
    category: "Commitment",
    text: "What would you want to say in a toast to our partnership?",
  ),
  (
    category: "Commitment",
    text: "How should we decide which traditions to make our own?",
  ),
  (
    category: "Commitment",
    text: "What does independence within a partnership mean to you?",
  ),
  (
    category: "Commitment",
    text: "Who has taught you something useful about lasting commitment?",
  ),
  (
    category: "Commitment",
    text: "Which part of sharing a life still surprises you?",
  ),
  (
    category: "Parenting",
    text: "What would you want a child in our lives to learn from watching us?",
  ),
  (
    category: "Parenting",
    text: "Which book would you give a child starting school?",
  ),
  (
    category: "Parenting",
    text: "What is a quality you admire in a caregiver you know?",
  ),
  (
    category: "Parenting",
    text: "Which family rule from childhood would you reconsider as an adult?",
  ),
  (
    category: "Parenting",
    text: "What kinds of support do you think new parents need most?",
  ),
  (
    category: "Parenting",
    text: "How do you feel about the place children might have in our future?",
  ),
  (
    category: "Parenting",
    text: "What silly tradition would you share with a younger generation?",
  ),
  (
    category: "Long distance",
    text: "Which part of my day would you love a little window into?",
  ),
  (
    category: "Long distance",
    text: "What would you put in a tiny care package for me?",
  ),
  (
    category: "Long distance",
    text: "Which everyday activity would you enjoy doing over a call?",
  ),
  (
    category: "Long distance",
    text: "How do you like to say good night across time zones?",
  ),
  (
    category: "Long distance",
    text: "What is the first thing you want to do when we meet again?",
  ),
  (
    category: "Long distance",
    text: "Which photo could make you feel closer to me today?",
  ),
  (
    category: "Long distance",
    text: "How can we make a missed call easier on both of us?",
  ),
  (
    category: "Imagination",
    text: "If we lived in a lighthouse, what would our evenings look like?",
  ),
  (
    category: "Imagination",
    text: "What would the flag of our own little island look like?",
  ),
  (
    category: "Imagination",
    text: "Which animal would be the mayor of a town you designed?",
  ),
  (
    category: "Imagination",
    text: "What magical feature would you add to our front door?",
  ),
  (
    category: "Imagination",
    text: "What would you put in a museum dedicated to the two of us?",
  ),
  (
    category: "Imagination",
    text: "If our laughter had a color, what would it be?",
  ),
  (
    category: "Imagination",
    text: "What would we sell at a market on the moon?",
  ),
  (
    category: "What if",
    text: "If we swapped hobbies for a month, what would you miss?",
  ),
  (
    category: "What if",
    text: "What would you do with a surprise extra hour every Friday?",
  ),
  (
    category: "What if",
    text: "If our city closed to cars for a day, where would you go?",
  ),
  (
    category: "What if",
    text: "Which historical event would you visit for just ten minutes?",
  ),
  (
    category: "What if",
    text: "If you could ask our future pet one question, what would it be?",
  ),
  (
    category: "What if",
    text: "Which language would you choose if we could both speak it tomorrow?",
  ),
  (
    category: "What if",
    text: "What would you show me if we could visit one of your dreams?",
  ),
  (
    category: "Deep talks",
    text: "When have you surprised yourself with your own courage?",
  ),
  (
    category: "Deep talks",
    text: "What is a lesson you learned later than you expected?",
  ),
  (
    category: "Deep talks",
    text: "Which version of yourself do you feel protective of?",
  ),
  (category: "Deep talks", text: "What have you made peace with recently?"),
  (
    category: "Deep talks",
    text: "What do you hope people understand about you over time?",
  ),
  (
    category: "Deep talks",
    text: "Which kind of change feels exciting and scary at once?",
  ),
  (
    category: "Deep talks",
    text: "When do you feel most at home in your own skin?",
  ),
  (
    category: "Growth",
    text: "Which new skill would you like us to be beginners at together?",
  ),
  (
    category: "Growth",
    text: "What have you learned from watching me handle a challenge?",
  ),
  (
    category: "Growth",
    text: "What makes you want to keep practicing on a bad day?",
  ),
  (
    category: "Growth",
    text: "Which habit would you like to make easier for your future self?",
  ),
  (
    category: "Growth",
    text: "What have you stopped measuring your success by?",
  ),
  (
    category: "Growth",
    text: "When is encouragement more useful to you than advice?",
  ),
  (
    category: "Growth",
    text: "What small win deserves a little more credit this week?",
  ),
  (
    category: "Boundaries",
    text: "How can I tell when you need time to yourself?",
  ),
  (
    category: "Boundaries",
    text: "Which moments do you prefer to keep off social media?",
  ),
  (
    category: "Boundaries",
    text: "What is a kind way to turn down a plan when you are tired?",
  ),
  (
    category: "Boundaries",
    text: "How much notice makes a surprise visit comfortable for you?",
  ),
  (
    category: "Boundaries",
    text: "Which decisions do you prefer to make on your own?",
  ),
  (
    category: "Boundaries",
    text:
        "What should we check with each other before sharing a story about us?",
  ),
  (
    category: "Boundaries",
    text: "What helps you feel comfortable changing your mind?",
  ),
  (
    category: "Preferences",
    text: "How do you like to spend the first hour of a day off?",
  ),
  (
    category: "Preferences",
    text: "Which seat do you pick on a nearly empty bus?",
  ),
  (
    category: "Preferences",
    text: "What is the perfect weather for doing absolutely nothing?",
  ),
  (
    category: "Preferences",
    text: "What kind of present is most fun for you to unwrap?",
  ),
  (
    category: "Preferences",
    text: "Which scent would you put in every hotel room?",
  ),
  (
    category: "Preferences",
    text: "What do you look for first on a restaurant menu?",
  ),
  (
    category: "Preferences",
    text: "How do you like to wind down after being around a lot of people?",
  ),
  (
    category: "Adventure",
    text: "What local place have you always meant to explore?",
  ),
  (
    category: "Adventure",
    text: "Which outdoor skill would be useful on our next adventure?",
  ),
  (
    category: "Adventure",
    text: "What is the most memorable detour you have taken?",
  ),
  (
    category: "Adventure",
    text: "Where would you take me for a tiny adventure after work?",
  ),
  (category: "Adventure", text: "What unusual class would you sign us up for?"),
  (
    category: "Adventure",
    text: "Which landscape would you want to see at sunrise?",
  ),
  (
    category: "Adventure",
    text: "What would be on the map of a treasure hunt designed for us?",
  ),
  (
    category: "Bucket list",
    text: "Which experience belongs on both of our wish lists?",
  ),
  (
    category: "Bucket list",
    text: "What is a once-in-a-lifetime event you would love to witness?",
  ),
  (
    category: "Bucket list",
    text: "What could we cross off a dream list before this month ends?",
  ),
  (
    category: "Bucket list",
    text: "Which handmade object would you like to create from scratch?",
  ),
  (
    category: "Bucket list",
    text: "What would you add to a list of twenty things to taste together?",
  ),
  (
    category: "Bucket list",
    text: "Which performance would you love to see from the front row?",
  ),
  (
    category: "Bucket list",
    text: "What would make a dream trip meaningful beyond the destination?",
  ),
  (
    category: "Gratitude",
    text: "What happened this morning that you are glad you noticed?",
  ),
  (
    category: "Gratitude",
    text: "What is something about our timing that feels lucky?",
  ),
  (
    category: "Gratitude",
    text: "Which person would you like to thank with a handwritten note?",
  ),
  (
    category: "Gratitude",
    text: "What everyday convenience feels like magic when you think about it?",
  ),
  (
    category: "Gratitude",
    text: "Which part of today would you bottle up for a rainy day?",
  ),
  (
    category: "Gratitude",
    text: "What has someone taught you without realizing it?",
  ),
  (
    category: "Gratitude",
    text: "What do you have now that you once looked forward to?",
  ),
  (
    category: "Silly debates",
    text: "Which sandwich filling would make the best pillow and why?",
  ),
  (
    category: "Silly debates",
    text: "What is the proper name for the last sip of a drink?",
  ),
  (
    category: "Silly debates",
    text: "Which vegetable has the strongest main character energy?",
  ),
  (
    category: "Silly debates",
    text: "What is the fairest way to divide one last crispy fry?",
  ),
  (
    category: "Silly debates",
    text: "Which household appliance would win a talent show?",
  ),
  (
    category: "Silly debates",
    text: "What is the most dramatic way to announce that dinner is ready?",
  ),
  (
    category: "Silly debates",
    text: "Should socks have a left and right foot, and why?",
  ),
];

const challenges = <({String category, String text, int minutes})>[
  (
    category: "Kindness",
    text:
        "Leave a two-line thank-you note somewhere your partner will find it.",
    minutes: 5,
  ),
  (
    category: "Kindness",
    text: "Take one small task off each other's list today.",
    minutes: 10,
  ),
  (
    category: "Kindness",
    text: "Make each other a glass of water just the way you like it.",
    minutes: 5,
  ),
  (
    category: "Kindness",
    text: "Set up a comfortable reading spot for your partner.",
    minutes: 10,
  ),
  (
    category: "Kindness",
    text:
        "Ask what would make tomorrow easier and pick one thing to help with.",
    minutes: 5,
  ),
  (
    category: "Kindness",
    text: "Pack a favorite snack for your partner's next outing.",
    minutes: 10,
  ),
  (
    category: "Kindness",
    text: "Let your partner pick the music for a shared chore.",
    minutes: 5,
  ),
  (
    category: "Kindness",
    text: "Mend, clean or organize something you both use.",
    minutes: 15,
  ),
  (
    category: "Kindness",
    text: "Write a message of encouragement for your partner's next busy day.",
    minutes: 5,
  ),
  (
    category: "Kindness",
    text: "Share a favorite shortcut that makes an everyday task easier.",
    minutes: 10,
  ),
  (
    category: "Romance",
    text: "Choose a song for a slow dance or a seated sway together.",
    minutes: 5,
  ),
  (
    category: "Romance",
    text: "Write three lines about the first time you saw each other.",
    minutes: 10,
  ),
  (
    category: "Romance",
    text:
        "Give each other a compliment that has nothing to do with appearance.",
    minutes: 5,
  ),
  (
    category: "Romance",
    text: "Make a paper ticket for a future date and give it to your partner.",
    minutes: 10,
  ),
  (
    category: "Romance",
    text: "Take turns describing the moment you first felt a spark.",
    minutes: 5,
  ),
  (
    category: "Romance",
    text:
        "Recreate a detail from your first date with things you already have.",
    minutes: 15,
  ),
  (
    category: "Romance",
    text: "Draw a little map of the places where you fell for each other.",
    minutes: 10,
  ),
  (
    category: "Romance",
    text: "Invent a private way to say hello across a busy room.",
    minutes: 5,
  ),
  (
    category: "Romance",
    text:
        "Write each other a four-line poem with one deliberately silly rhyme.",
    minutes: 10,
  ),
  (
    category: "Romance",
    text: "Pick a date to celebrate a tiny milestone only you two understand.",
    minutes: 5,
  ),
  (
    category: "Listening",
    text: "Each share one highlight and one hard part of the day.",
    minutes: 5,
  ),
  (
    category: "Listening",
    text:
        "Give each other three uninterrupted minutes to talk about a new interest.",
    minutes: 10,
  ),
  (
    category: "Listening",
    text: "Ask which kind of support would feel best this evening.",
    minutes: 5,
  ),
  (
    category: "Listening",
    text: "Tell a short story and let your partner give it a title.",
    minutes: 10,
  ),
  (
    category: "Listening",
    text:
        "Describe a goal and ask your partner to reflect back what excites you.",
    minutes: 10,
  ),
  (
    category: "Listening",
    text: "Finish this sentence together, “This week we could use more…”",
    minutes: 5,
  ),
  (
    category: "Listening",
    text: "Take turns explaining what a restful weekend means to you.",
    minutes: 10,
  ),
  (
    category: "Listening",
    text:
        "Practice asking whether your partner wants ideas or a listening ear.",
    minutes: 5,
  ),
  (
    category: "Listening",
    text:
        "Pick one pending decision and say which part matters most to each of you.",
    minutes: 10,
  ),
  (
    category: "Listening",
    text: "Agree on a friendly signal for taking a break from a conversation.",
    minutes: 5,
  ),
  (
    category: "Adventure",
    text:
        "Take a familiar route and look for five things you have never noticed.",
    minutes: 15,
  ),
  (
    category: "Adventure",
    text: "Follow a public path until you find three different leaf shapes.",
    minutes: 20,
  ),
  (
    category: "Adventure",
    text: "Each pick a color and count how many places you spot it outdoors.",
    minutes: 10,
  ),
  (
    category: "Adventure",
    text: "Take turns choosing directions on a short neighborhood stroll.",
    minutes: 15,
  ),
  (
    category: "Adventure",
    text: "Step outside and name the farthest sound you can each hear.",
    minutes: 10,
  ),
  (
    category: "Adventure",
    text: "Find a new spot to watch the sky change color.",
    minutes: 20,
  ),
  (
    category: "Adventure",
    text: "Photograph the same outdoor scene from two different angles.",
    minutes: 10,
  ),
  (
    category: "Adventure",
    text: "Make up a guided tour of one very ordinary street.",
    minutes: 15,
  ),
  (
    category: "Adventure",
    text:
        "Sit somewhere with a view and sketch the skyline in one continuous line.",
    minutes: 10,
  ),
  (
    category: "Adventure",
    text: "Visit a public space you have only ever passed through.",
    minutes: 20,
  ),
  (
    category: "Movement",
    text: "Mirror each other's hand movements to a favorite song.",
    minutes: 5,
  ),
  (
    category: "Movement",
    text: "Make a short seated dance routine using just arms and shoulders.",
    minutes: 10,
  ),
  (
    category: "Movement",
    text: "Try a gentle stretch each and share which feels best.",
    minutes: 5,
  ),
  (
    category: "Movement",
    text: "Move at a comfortable pace together for the length of three songs.",
    minutes: 15,
  ),
  (
    category: "Movement",
    text: "Invent a victory dance for finishing a household task.",
    minutes: 5,
  ),
  (
    category: "Movement",
    text: "Practice tossing rolled socks into a basket together.",
    minutes: 10,
  ),
  (
    category: "Movement",
    text: "Play a slow round of follow the leader in a clear space.",
    minutes: 5,
  ),
  (
    category: "Movement",
    text: "Take turns choosing a comfortable movement for each minute.",
    minutes: 10,
  ),
  (
    category: "Movement",
    text: "Make up a secret handshake with exactly four moves.",
    minutes: 5,
  ),
  (
    category: "Movement",
    text: "Turn tidying a room into a dance break with a shared playlist.",
    minutes: 10,
  ),
  (
    category: "Creativity",
    text: "Draw each other without lifting your pen from the page.",
    minutes: 10,
  ),
  (
    category: "Creativity",
    text: "Make a tiny comic strip about your most recent shared mishap.",
    minutes: 15,
  ),
  (
    category: "Creativity",
    text: "Build a miniature dream home out of objects on the table.",
    minutes: 10,
  ),
  (
    category: "Creativity",
    text: "Give each other imaginary awards and make acceptance speeches.",
    minutes: 5,
  ),
  (
    category: "Creativity",
    text: "Create an album cover for the soundtrack of your relationship.",
    minutes: 15,
  ),
  (
    category: "Creativity",
    text: "Invent a new holiday and design its first greeting card.",
    minutes: 10,
  ),
  (
    category: "Creativity",
    text: "Name a fictional band and hum its first hit together.",
    minutes: 5,
  ),
  (
    category: "Creativity",
    text: "Fold two paper creatures and give them a shared backstory.",
    minutes: 15,
  ),
  (
    category: "Creativity",
    text: "Design a crest with one symbol for each of you and one for both.",
    minutes: 10,
  ),
  (
    category: "Creativity",
    text: "Take turns adding one word to a story until it gets ridiculous.",
    minutes: 5,
  ),
  (
    category: "Kitchen",
    text: "Plate an ordinary snack as if it came from a fancy restaurant.",
    minutes: 10,
  ),
  (
    category: "Kitchen",
    text: "Build matching sandwiches and give them different menu names.",
    minutes: 15,
  ),
  (
    category: "Kitchen",
    text: "Choose one ingredient to use up in tomorrow's meal.",
    minutes: 5,
  ),
  (
    category: "Kitchen",
    text: "Taste the same food and describe it without using its name.",
    minutes: 10,
  ),
  (
    category: "Kitchen",
    text: "Make a new drink from ingredients you both enjoy.",
    minutes: 15,
  ),
  (
    category: "Kitchen",
    text: "Invent a three-course menu inspired by a place you want to visit.",
    minutes: 10,
  ),
  (
    category: "Kitchen",
    text: "Each prepare half of a snack board and meet in the middle.",
    minutes: 20,
  ),
  (
    category: "Kitchen",
    text: "Trade your best kitchen tips and try one together.",
    minutes: 5,
  ),
  (
    category: "Kitchen",
    text: "Write a family or personal recipe in your own words.",
    minutes: 15,
  ),
  (
    category: "Kitchen",
    text: "Choose a dish and sketch the most over-the-top version of it.",
    minutes: 10,
  ),
  (
    category: "Discovery",
    text: "Learn to say a favorite phrase in a language new to you both.",
    minutes: 10,
  ),
  (
    category: "Discovery",
    text: "Show each other one shortcut on a device you use every day.",
    minutes: 5,
  ),
  (
    category: "Discovery",
    text: "Give each other a five-minute beginner lesson in a hobby.",
    minutes: 15,
  ),
  (
    category: "Discovery",
    text: "Read one short poem together and pick different favorite lines.",
    minutes: 10,
  ),
  (
    category: "Discovery",
    text: "Look up the story behind the name of a nearby street.",
    minutes: 10,
  ),
  (
    category: "Discovery",
    text: "Guess the origin of a funny word and check it together.",
    minutes: 5,
  ),
  (
    category: "Discovery",
    text: "Learn a simple paper fold and teach it to each other.",
    minutes: 15,
  ),
  (
    category: "Discovery",
    text: "Share one fact about the year each of you was born.",
    minutes: 10,
  ),
  (
    category: "Discovery",
    text: "Find a constellation on a sky chart and trace its shape.",
    minutes: 15,
  ),
  (
    category: "Discovery",
    text:
        "Trade recommendations for one thing to read, hear or watch this week.",
    minutes: 10,
  ),
  (
    category: "Slow time",
    text: "Enjoy a drink together with your phones out of reach.",
    minutes: 10,
  ),
  (
    category: "Slow time",
    text: "Sit comfortably and count five different sounds around you.",
    minutes: 5,
  ),
  (
    category: "Slow time",
    text: "Pick a small corner and make it calmer using only what you own.",
    minutes: 15,
  ),
  (
    category: "Slow time",
    text: "Read side by side in silence and swap a sentence at the end.",
    minutes: 10,
  ),
  (
    category: "Slow time",
    text: "Close your eyes if comfortable and imagine the same quiet place.",
    minutes: 5,
  ),
  (
    category: "Slow time",
    text: "Watch clouds, shadows or rain together without taking photos.",
    minutes: 15,
  ),
  (
    category: "Slow time",
    text: "Make a list of things you can happily leave until next week.",
    minutes: 10,
  ),
  (
    category: "Slow time",
    text:
        "Choose one short song and listen all the way through without multitasking.",
    minutes: 5,
  ),
  (
    category: "Slow time",
    text: "Give each other a little quiet time and reconnect over a snack.",
    minutes: 15,
  ),
  (
    category: "Slow time",
    text: "Dim the lights and share a favorite peaceful memory.",
    minutes: 10,
  ),
  (
    category: "Long distance",
    text: "Send a voice note describing the view from where you are.",
    minutes: 5,
  ),
  (
    category: "Long distance",
    text:
        "Pick a song to start at the same moment and trade your favorite lyric.",
    minutes: 10,
  ),
  (
    category: "Long distance",
    text: "Send three emojis about your day and let your partner decode them.",
    minutes: 5,
  ),
  (
    category: "Long distance",
    text: "Draw postcards from your respective rooms and exchange pictures.",
    minutes: 10,
  ),
  (
    category: "Long distance",
    text: "Text a riddle about an object nearby and offer one hint each.",
    minutes: 5,
  ),
  (
    category: "Long distance",
    text: "Plan the first hour of your next visit together.",
    minutes: 15,
  ),
  (
    category: "Long distance",
    text: "Make the same kind of drink and share a short video toast.",
    minutes: 10,
  ),
  (
    category: "Long distance",
    text: "Share a photo of a color that reminds you of your partner.",
    minutes: 5,
  ),
  (
    category: "Long distance",
    text: "Each record a one-minute tour of a favorite object.",
    minutes: 10,
  ),
  (
    category: "Long distance",
    text: "Build a six-song playlist by adding tracks in turns.",
    minutes: 15,
  ),
];

/// Estimated USD for two people. Local prices and availability vary.
const dates = <({String title, String detail, int cost, int minutes, String setting})>[
  (
    title: "Blanket fort cinema",
    detail:
        "Drape blankets over chairs and line the floor with cushions. Each choose a short video for a double feature.",
    cost: 0,
    minutes: 30,
    setting: "Home",
  ),
  (
    title: "Tiny museum",
    detail:
        "Pick three objects each with a story behind them. Set up two exhibits and take turns leading a tour.",
    cost: 0,
    minutes: 20,
    setting: "Home",
  ),
  (
    title: "Radio for two",
    detail:
        "Make a short playlist with songs from different years of your lives. Introduce each song like a radio host before pressing play.",
    cost: 0,
    minutes: 45,
    setting: "Home",
  ),
  (
    title: "Dinner in reverse",
    detail:
        "Use food you already have to serve dessert, a main and a little starter in that order. Give each course a new name.",
    cost: 0,
    minutes: 30,
    setting: "Home",
  ),
  (
    title: "Dumpling workshop",
    detail:
        "Choose a simple filling and get a pack of wrappers. Learn two folds together and cook your creations for dinner.",
    cost: 8,
    minutes: 60,
    setting: "Home",
  ),
  (
    title: "Portrait swap",
    detail:
        "Draw each other in three minutes, then swap pages and add an imaginary setting. Sign and date both portraits.",
    cost: 0,
    minutes: 15,
    setting: "Home",
  ),
  (
    title: "Paper travel agency",
    detail:
        "Choose a dream destination each and sketch a one-day itinerary. Find one detail you can recreate at home this week.",
    cost: 0,
    minutes: 30,
    setting: "Home",
  ),
  (
    title: "Tea room for two",
    detail:
        "Get two teas and something small to share. Set the table with your nicest cups and invent a house blend.",
    cost: 10,
    minutes: 45,
    setting: "Home",
  ),
  (
    title: "Closet runway",
    detail:
        "Pick a theme such as a seaside holiday or a space banquet. Put together outfits from your own clothes and host a runway show.",
    cost: 0,
    minutes: 60,
    setting: "Home",
  ),
  (
    title: "Household orchestra",
    detail:
        "Find three objects that make interesting sounds. Build a rhythm together and add a melody or funny lyrics.",
    cost: 0,
    minutes: 25,
    setting: "Home",
  ),
  (
    title: "Paint the same sunset",
    detail:
        "Choose a favorite sunset photo and set out paints and paper. Work separately, then hang your pictures side by side.",
    cost: 12,
    minutes: 75,
    setting: "Home",
  ),
  (
    title: "Future headlines",
    detail:
        "Write three newspaper headlines about your shared life a decade from now. Interview each other about how the stories unfolded.",
    cost: 0,
    minutes: 20,
    setting: "Home",
  ),
  (
    title: "Bistro at home",
    detail:
        "Shop for ingredients for one shared dish. One person handles the table and music while the other starts dinner, then swap for dessert.",
    cost: 18,
    minutes: 90,
    setting: "Home",
  ),
  (
    title: "Memory detective",
    detail:
        "Each choose five objects that hint at a shared experience. Lay out one clue at a time and see how soon the memory comes back.",
    cost: 0,
    minutes: 30,
    setting: "Home",
  ),
  (
    title: "Popcorn lab",
    detail:
        "Pop a batch of corn and split it into small bowls. Test sweet and savory toppings and crown your signature mix.",
    cost: 6,
    minutes: 40,
    setting: "Home",
  ),
  (
    title: "House of cards",
    detail:
        "Use a deck of cards or folded paper to build your dream street. Name the shops and choose where you would live.",
    cost: 0,
    minutes: 30,
    setting: "Home",
  ),
  (
    title: "Pasta from scratch",
    detail:
        "Gather flour, eggs or a suitable alternative, and simple sauce ingredients. Roll and cut the dough together for a handmade dinner.",
    cost: 25,
    minutes: 90,
    setting: "Home",
  ),
  (
    title: "Album liner notes",
    detail:
        "Pick ten photos that sum up a season together. Write a caption each and put them in an album on your device.",
    cost: 0,
    minutes: 45,
    setting: "Home",
  ),
  (
    title: "Seedling studio",
    detail:
        "Plant herbs in two small pots and decorate labels with their names. Pick a recipe to make after your first harvest.",
    cost: 8,
    minutes: 40,
    setting: "Home",
  ),
  (
    title: "Kitchen dance hall",
    detail:
        "Clear a comfortable space and take turns choosing a slow song and a dance tune. Finish with a bow or a seated flourish.",
    cost: 0,
    minutes: 15,
    setting: "Home",
  ),
  (
    title: "Cozy puzzle cafe",
    detail:
        "Pick up a used jigsaw and put out drinks. Start from opposite edges and meet in the middle.",
    cost: 5,
    minutes: 50,
    setting: "Home",
  ),
  (
    title: "Poetry from scraps",
    detail:
        "Cut words from old flyers or write them on paper slips. Arrange them into little poems for each other.",
    cost: 0,
    minutes: 25,
    setting: "Home",
  ),
  (
    title: "Brunch after dark",
    detail:
        "Plan a breakfast menu for dinner and put on pajamas. Serve one favorite from each of your childhoods.",
    cost: 15,
    minutes: 60,
    setting: "Home",
  ),
  (
    title: "Living room retreat",
    detail:
        "Choose a special snack, a new book each and a calm playlist. Put devices away and take turns reading favorite passages.",
    cost: 35,
    minutes: 120,
    setting: "Home",
  ),
  (
    title: "Home planetarium",
    detail:
        "Darken a room and shine a flashlight through holes in a paper card. Name your constellations and tell their origin stories.",
    cost: 0,
    minutes: 20,
    setting: "Home",
  ),
  (
    title: "Color hunt",
    detail:
        "Pick a color for each other and look for five examples on a walk. Compare your most surprising finds.",
    cost: 0,
    minutes: 45,
    setting: "Outdoors",
  ),
  (
    title: "Bench hopping",
    detail:
        "Visit three public benches and spend a few minutes at each. Rate them for comfort, view and conversation.",
    cost: 0,
    minutes: 30,
    setting: "Outdoors",
  ),
  (
    title: "Sunrise bakery run",
    detail:
        "Check the sunrise time and choose a public lookout. Pick up two pastries on the way and enjoy the changing light.",
    cost: 8,
    minutes: 45,
    setting: "Outdoors",
  ),
  (
    title: "Postcard walk",
    detail:
        "Take photos of local sights as if you were visitors. Each choose one picture and write a postcard to your future selves.",
    cost: 0,
    minutes: 60,
    setting: "Outdoors",
  ),
  (
    title: "Cloud casting",
    detail:
        "Find a comfortable patch of grass or a bench. Turn cloud shapes into characters and invent a story as they drift.",
    cost: 0,
    minutes: 30,
    setting: "Outdoors",
  ),
  (
    title: "Picnic by the water",
    detail:
        "Pack fruit, bread and a favorite spread. Find a public waterside spot and count the different birds or boats that pass.",
    cost: 10,
    minutes: 60,
    setting: "Outdoors",
  ),
  (
    title: "One-block expedition",
    detail:
        "Choose a block you usually hurry past. Take it slowly and look for dates on buildings, tiny gardens and unusual doorways.",
    cost: 0,
    minutes: 45,
    setting: "Outdoors",
  ),
  (
    title: "Sound safari",
    detail:
        "Find a safe, quiet place to sit. Each sketch a map of the sounds around you and compare what caught your attention.",
    cost: 0,
    minutes: 30,
    setting: "Outdoors",
  ),
  (
    title: "Chalk gallery",
    detail:
        "Bring washable chalk to a place where drawing is allowed. Start a giant scene together and swap sides halfway through.",
    cost: 5,
    minutes: 45,
    setting: "Outdoors",
  ),
  (
    title: "Tree tour",
    detail:
        "Follow an accessible public path and pick a favorite tree each. Draw the shapes of the leaves and look up their names later.",
    cost: 0,
    minutes: 60,
    setting: "Outdoors",
  ),
  (
    title: "Ferry afternoon",
    detail:
        "Check local ferry fares and choose a short round trip. Sit on different sides each way to enjoy both views.",
    cost: 12,
    minutes: 90,
    setting: "Outdoors",
  ),
  (
    title: "Golden hour portraits",
    detail:
        "Head outside before sunset and take turns framing portraits using shadows and reflections. Choose together which photos to keep.",
    cost: 0,
    minutes: 30,
    setting: "Outdoors",
  ),
  (
    title: "Storybook trail",
    detail:
        "Choose a familiar loop. Each time you turn a corner, add a new chapter to a story set along your route.",
    cost: 0,
    minutes: 45,
    setting: "Outdoors",
  ),
  (
    title: "Garden escape",
    detail:
        "Check garden entry prices and pack water. Each choose one plant for an imaginary courtyard and sketch the design together.",
    cost: 20,
    minutes: 90,
    setting: "Outdoors",
  ),
  (
    title: "Pocket picnic",
    detail:
        "Bring two snacks from home and sit somewhere with sky overhead. Take turns guessing which snack you would have picked as kids.",
    cost: 0,
    minutes: 20,
    setting: "Outdoors",
  ),
  (
    title: "Bubble afternoon",
    detail:
        "Bring a bubble wand to an open grassy area. Experiment with the breeze and take pictures of the biggest bubbles.",
    cost: 6,
    minutes: 45,
    setting: "Outdoors",
  ),
  (
    title: "Free art trail",
    detail:
        "Find three public murals or sculptures within reach. Make up new titles before looking for the artist credits.",
    cost: 0,
    minutes: 60,
    setting: "Outdoors",
  ),
  (
    title: "Market basket walk",
    detail:
        "Take a small budget to an outdoor market. Each choose an ingredient for the other and plan a meal that uses both.",
    cost: 15,
    minutes: 75,
    setting: "Outdoors",
  ),
  (
    title: "Shadow theater",
    detail:
        "Stand near a sunny wall or path. Build creatures with hand shadows and put on a tiny show for each other.",
    cost: 0,
    minutes: 30,
    setting: "Outdoors",
  ),
  (
    title: "Stargazing shortlist",
    detail:
        "Check the forecast and choose an open, safe spot away from glare. Find the brightest points in the sky and learn one name.",
    cost: 0,
    minutes: 45,
    setting: "Outdoors",
  ),
  (
    title: "Boat for two",
    detail:
        "Look up tandem boat rentals at a local park. Choose a calm day, wear life jackets and follow the rental route together.",
    cost: 40,
    minutes: 120,
    setting: "Outdoors",
  ),
  (
    title: "Alphabet stroll",
    detail:
        "Look for letters in signs or shapes along a public route. Work together to collect the alphabet before you get back.",
    cost: 0,
    minutes: 60,
    setting: "Outdoors",
  ),
  (
    title: "Park games",
    detail:
        "Bring a soft flying disc or ball and find a clear patch of grass. Invent three cooperative games with your own rules.",
    cost: 8,
    minutes: 30,
    setting: "Outdoors",
  ),
  (
    title: "Neighborhood time travel",
    detail:
        "Find an old public photo of your area and visit the same viewpoint. Spot what has changed and what has stayed.",
    cost: 0,
    minutes: 45,
    setting: "Outdoors",
  ),
  (
    title: "Bike and picnic loop",
    detail:
        "Check bike rental rates and choose a short protected route. Wear helmets and stop halfway for a packed lunch.",
    cost: 25,
    minutes: 90,
    setting: "Outdoors",
  ),
  (
    title: "Library treasure hunt",
    detail:
        "Give each other three clues such as a blue cover or a faraway place. Meet back at a table with your finds.",
    cost: 0,
    minutes: 45,
    setting: "Out",
  ),
  (
    title: "Pastry playoffs",
    detail:
        "Choose two different treats from a bakery and split each in half. Decide which wins for texture, flavor and appearance.",
    cost: 10,
    minutes: 45,
    setting: "Out",
  ),
  (
    title: "Gallery guessing game",
    detail:
        "Find a free exhibition. Each secretly pick a favorite piece and offer clues until the other finds it.",
    cost: 0,
    minutes: 60,
    setting: "Out",
  ),
  (
    title: "Secondhand stylists",
    detail:
        "Set a small budget in a thrift shop. Choose one accessory for each other and decide together what to take home.",
    cost: 15,
    minutes: 60,
    setting: "Out",
  ),
  (
    title: "Dream bookshop",
    detail:
        "Browse a local bookshop together. Each find a title for the other to add to a reading list or borrow later.",
    cost: 0,
    minutes: 30,
    setting: "Out",
  ),
  (
    title: "Cafe sketchbook",
    detail:
        "Take paper and pens to a cafe. Over drinks and a snack, sketch your cups or the view from your table.",
    cost: 20,
    minutes: 90,
    setting: "Out",
  ),
  (
    title: "Civic architecture tour",
    detail:
        "Check free visiting hours at a public building. Hunt for old clocks, intricate floors and the most interesting window.",
    cost: 0,
    minutes: 60,
    setting: "Out",
  ),
  (
    title: "Bowling with a twist",
    detail:
        "Check lane and shoe prices first. Play one round for your combined score and invent a shared celebration.",
    cost: 30,
    minutes: 75,
    setting: "Out",
  ),
  (
    title: "Candy time machine",
    detail:
        "Each pick a sweet you loved as a child. Find a seat nearby to trade tastes and childhood memories.",
    cost: 5,
    minutes: 30,
    setting: "Out",
  ),
  (
    title: "Community spotlight",
    detail:
        "Check a library or community center for a free talk. Bring one question each and compare notes on the way home.",
    cost: 0,
    minutes: 45,
    setting: "Out",
  ),
  (
    title: "Dumpling crawl",
    detail:
        "Choose two nearby places with small portions. Share one dish at each and compare fillings, sauces and shapes.",
    cost: 18,
    minutes: 60,
    setting: "Out",
  ),
  (
    title: "Arcade relay",
    detail:
        "Set a token limit and pick cooperative machines. Switch who leads after every game and spend your last tokens together.",
    cost: 12,
    minutes: 60,
    setting: "Out",
  ),
  (
    title: "Record store discovery",
    detail:
        "Browse different sections and choose one unfamiliar album title each. Listen to available samples and start a shared discovery list.",
    cost: 0,
    minutes: 45,
    setting: "Out",
  ),
  (
    title: "Open mic night",
    detail:
        "Find an open mic with a small cover and plan for a drink each. Pick a favorite performance to talk about afterward.",
    cost: 25,
    minutes: 90,
    setting: "Out",
  ),
  (
    title: "Photo booth story",
    detail:
        "Find a photo booth and plan a short story in four expressions. Split the prints or tuck them into an album.",
    cost: 8,
    minutes: 30,
    setting: "Out",
  ),
  (
    title: "Pottery painting",
    detail:
        "Check studio fees and choose two small pieces. Pick a shared color palette and make a mismatched pair.",
    cost: 35,
    minutes: 120,
    setting: "Out",
  ),
  (
    title: "Indoor scavenger hunt",
    detail:
        "At a public indoor market, look for a spiral, a tiny sign and something older than you. Add two clues each.",
    cost: 0,
    minutes: 60,
    setting: "Out",
  ),
  (
    title: "Dessert expedition",
    detail:
        "Find a dessert neither of you has tried. Share a serving and invent a menu description before checking the ingredients.",
    cost: 20,
    minutes: 75,
    setting: "Out",
  ),
  (
    title: "Matinee club",
    detail:
        "Choose a daytime screening and set aside time for a walk afterward. Each give the film an alternate ending.",
    cost: 45,
    minutes: 120,
    setting: "Out",
  ),
  (
    title: "Music at noon",
    detail:
        "Look for a free lunchtime concert nearby. Sit together and try to follow one instrument through an entire piece.",
    cost: 0,
    minutes: 45,
    setting: "Out",
  ),
  (
    title: "Transit roulette",
    detail:
        "Check fares and pick a short bus route you know little about. Ride to a public landmark and return before your tickets expire.",
    cost: 10,
    minutes: 45,
    setting: "Out",
  ),
  (
    title: "Cooking class duo",
    detail:
        "Look up local group cooking workshops within budget. Choose a dish you both want to learn and plan a repeat at home.",
    cost: 60,
    minutes: 120,
    setting: "Out",
  ),
  (
    title: "Tiny local history tour",
    detail:
        "Browse old maps in a library or free heritage room. Trace a familiar route and look for the oldest street names.",
    cost: 0,
    minutes: 60,
    setting: "Out",
  ),
  (
    title: "Breakfast club",
    detail:
        "Try a neighborhood breakfast spot at a quiet hour. Split one familiar dish and one you have never ordered.",
    cost: 25,
    minutes: 75,
    setting: "Out",
  ),
  (
    title: "Theater evening",
    detail:
        "Check community theater prices and choose a show together. Dress up, arrive early and read the program before curtain time.",
    cost: 80,
    minutes: 150,
    setting: "Out",
  ),
  (
    title: "Window swap",
    detail:
        "On a call, describe what you can see without showing the view. Sketch each other's descriptions before comparing.",
    cost: 0,
    minutes: 30,
    setting: "Remote",
  ),
  (
    title: "Recipe relay",
    detail:
        "Compare pantry ingredients and suggest an easy snack for each other. Make them on a call and share your tasting notes.",
    cost: 0,
    minutes: 45,
    setting: "Remote",
  ),
  (
    title: "Two-city weather report",
    detail:
        "Prepare a playful forecast for your neighborhood. Give each other outfit advice and a headline about your day.",
    cost: 0,
    minutes: 30,
    setting: "Remote",
  ),
  (
    title: "Couch cinema",
    detail:
        "Choose a film or episode you both have access to. Count down to pressing play and meet afterward for your own awards ceremony.",
    cost: 0,
    minutes: 60,
    setting: "Remote",
  ),
  (
    title: "Voice postcard",
    detail:
        "Record a short message about a favorite part of your day and a wish for tomorrow. Exchange and listen when you both have time.",
    cost: 0,
    minutes: 20,
    setting: "Remote",
  ),
  (
    title: "Matching mugs",
    detail:
        "Agree on a drink you can both get locally. Set up a video call and share a toast to something on the horizon.",
    cost: 8,
    minutes: 30,
    setting: "Remote",
  ),
  (
    title: "Online gallery stroll",
    detail:
        "Choose a free museum collection and browse the same room or page. Each pick a piece to put in an imaginary shared home.",
    cost: 0,
    minutes: 45,
    setting: "Remote",
  ),
  (
    title: "Screen-side sketching",
    detail:
        "Draw the same object from memory while you chat. Show both drawings at once and add details to each other's ideas.",
    cost: 0,
    minutes: 30,
    setting: "Remote",
  ),
  (
    title: "Dream apartment",
    detail:
        "Sketch separate plans for an imaginary apartment. Compare your favorite rooms and combine the best features into one layout.",
    cost: 0,
    minutes: 60,
    setting: "Remote",
  ),
  (
    title: "Three-song exchange",
    detail:
        "Choose a song for this morning, this evening and next weekend. Trade the titles and explain your choices.",
    cost: 0,
    minutes: 25,
    setting: "Remote",
  ),
  (
    title: "Snack across borders",
    detail:
        "Choose a type of snack available where you both live. Find different versions and compare packaging, crunch and flavor on a call.",
    cost: 12,
    minutes: 45,
    setting: "Remote",
  ),
  (
    title: "Same sky journal",
    detail:
        "Each spend five minutes watching the sky where you are. Trade descriptions and make a two-part journal entry together.",
    cost: 0,
    minutes: 30,
    setting: "Remote",
  ),
  (
    title: "Travel desk",
    detail:
        "Each plan one half of an imaginary day in the same city using free guides. Combine the halves and choose one must-see stop.",
    cost: 0,
    minutes: 45,
    setting: "Remote",
  ),
  (
    title: "Mystery sounds",
    detail:
        "Take turns making sounds with everyday objects off camera. Give one hint each time and see how many objects you can identify.",
    cost: 0,
    minutes: 20,
    setting: "Remote",
  ),
  (
    title: "The interview show",
    detail:
        "Pick a playful theme and write three questions each. Take turns hosting a short interview with your partner as the guest.",
    cost: 0,
    minutes: 40,
    setting: "Remote",
  ),
  (
    title: "Parallel plant club",
    detail:
        "Each pick up a small herb or cutting. Pot them together on a call and choose names that make a pair.",
    cost: 10,
    minutes: 60,
    setting: "Remote",
  ),
  (
    title: "Comic by mail",
    detail:
        "Draw the opening frame of a comic and send a photo. Take turns adding frames until your characters finally meet.",
    cost: 0,
    minutes: 30,
    setting: "Remote",
  ),
  (
    title: "Time zone brunch",
    detail:
        "Set a time when you are both awake and prepare whatever meal fits. Decorate your plates to match a shared theme.",
    cost: 0,
    minutes: 45,
    setting: "Remote",
  ),
  (
    title: "Bedroom bookshelf tour",
    detail:
        "Each bring three books or keepsakes to the call. Explain how you got them and which one you would lend first.",
    cost: 0,
    minutes: 30,
    setting: "Remote",
  ),
  (
    title: "Letter for later",
    detail:
        "Write short letters while you sit together on a call. Agree on a future date to exchange them and set personal reminders.",
    cost: 0,
    minutes: 25,
    setting: "Remote",
  ),
  (
    title: "Synchronized takeout",
    detail:
        "Choose the same cuisine within a shared budget. Meet over video for dinner and compare local versions of a dish.",
    cost: 20,
    minutes: 60,
    setting: "Remote",
  ),
  (
    title: "Around the room bingo",
    detail:
        "Write nine everyday objects on paper. Call clues and search your own rooms together until one of you completes a row.",
    cost: 0,
    minutes: 30,
    setting: "Remote",
  ),
  (
    title: "Tiny language school",
    detail:
        "Find a free beginner lesson in a language you both like. Practice greetings and act out ordering a meal together.",
    cost: 0,
    minutes: 45,
    setting: "Remote",
  ),
  (
    title: "Two truths about today",
    detail:
        "Prepare two real details from today and one invented one. Trade stories and see which detail surprises your partner most.",
    cost: 0,
    minutes: 20,
    setting: "Remote",
  ),
  (
    title: "Reunion rehearsal",
    detail:
        "Choose a meeting point for a future visit. Act out the first few minutes and draw a map of your ideal first afternoon.",
    cost: 0,
    minutes: 60,
    setting: "Remote",
  ),
];
