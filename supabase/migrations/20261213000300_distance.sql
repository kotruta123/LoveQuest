-- Remote play and the shared mailbox. Only authenticated RPCs expose projections.
begin;

create table hugshuffle_private.game_cards (
  kind smallint not null,
  position smallint primary key,
  content jsonb not null
);
create index game_cards_by_kind on hugshuffle_private.game_cards(kind);
-- Snapshot of the English game decks, including private solutions.
insert into hugshuffle_private.game_cards values
(0,0,$card${"kind":0,"q":"What would I collect if space were free?","opts":["Art","Instruments","Plants","Vintage cars"]}$card$),
(0,1,$card${"kind":0,"q":"Where would I linger the longest?","opts":["Record shop","Bookshop","Market","Gallery"]}$card$),
(0,2,$card${"kind":0,"q":"Which would I put in our dream home?","opts":["Library","Garden","Cinema","Games room"]}$card$),
(0,3,$card${"kind":0,"q":"What would I enter at a fair?","opts":["A pie","A prize vegetable","A photo","A dance contest"]}$card$),
(0,4,$card${"kind":0,"q":"What’s my ideal start to the weekend?","opts":["Long lie-in","Quick run","Brunch","Day trip"]}$card$),
(0,5,$card${"kind":0,"q":"What do I do first at a party?","opts":["Find a friend","Meet new people","Greet the pet","Check the snacks"]}$card$),
(0,6,$card${"kind":0,"q":"What do I reach for on a rough day?","opts":["An old movie","My favorite meal","Fresh air","A huge hug"]}$card$),
(0,7,$card${"kind":0,"q":"Which class would I sign us up for?","opts":["Pottery","Improv","Salsa","Pasta making"]}$card$),
(0,8,$card${"kind":0,"q":"Which kind of surprise would I love?","opts":["A handwritten note","Dinner out","A weekend away","A day off chores"]}$card$),
(0,9,$card${"kind":0,"q":"Which would tempt me out of bed early?","opts":["Sunrise hike","An empty beach","Fresh pastries","A flight"]}$card$),
(0,10,$card${"kind":0,"q":"What would I rescue from a time capsule?","opts":["Pictures","Letters","My first phone","Toys"]}$card$),
(0,11,$card${"kind":0,"q":"Which travel mishap would bother me most?","opts":["Lost suitcase","No signal","Missed train","Rain every day"]}$card$),
(1,12,$card${"kind":1,"q":"Keep one luxury","opts":["Never do dishes","Never do laundry"]}$card$),
(1,13,$card${"kind":1,"q":"Choose our tiny business","opts":["Midnight bakery","Sunrise kayak tours"]}$card$),
(1,14,$card${"kind":1,"q":"Add a free room","opts":["Rooftop greenhouse","Basement cinema"]}$card$),
(1,15,$card${"kind":1,"q":"Live with one quirk","opts":["We rhyme every sentence","We sing every greeting"]}$card$),
(1,16,$card${"kind":1,"q":"Find a secret door","opts":["It leads to the moon","It leads under the sea"]}$card$),
(1,17,$card${"kind":1,"q":"Pick our holiday","opts":["A week on a houseboat","A week in a treehouse"]}$card$),
(1,18,$card${"kind":1,"q":"Try a little time travel","opts":["Revisit our first day","See us in ten years"]}$card$),
(1,19,$card${"kind":1,"q":"Choose a surprise","opts":["A mystery train trip","A chef at home"]}$card$),
(1,20,$card${"kind":1,"q":"Win a lifetime supply","opts":["Fresh flowers","Fresh bread"]}$card$),
(1,21,$card${"kind":1,"q":"Get a new skill","opts":["Play every instrument","Speak every language"]}$card$),
(1,22,$card${"kind":1,"q":"Step on stage together","opts":["Duet at a concert","Improv scene on TV"]}$card$),
(1,23,$card${"kind":1,"q":"Become a team","opts":["Wildlife photographers","Dessert judges"]}$card$),
(2,24,$card${"kind":2,"q":"Talk to a stranger’s dog before its owner?","opts":["1","2"]}$card$),
(2,25,$card${"kind":2,"q":"Organize a surprise weekend?","opts":["1","2"]}$card$),
(2,26,$card${"kind":2,"q":"Make a playlist for a five-minute drive?","opts":["1","2"]}$card$),
(2,27,$card${"kind":2,"q":"Get lost following a map?","opts":["1","2"]}$card$),
(2,28,$card${"kind":2,"q":"Win a pub quiz on a lucky guess?","opts":["1","2"]}$card$),
(2,29,$card${"kind":2,"q":"Fall asleep halfway through a thriller?","opts":["1","2"]}$card$),
(2,30,$card${"kind":2,"q":"Build a pillow fort on a rainy day?","opts":["1","2"]}$card$),
(2,31,$card${"kind":2,"q":"Order dessert before dinner?","opts":["1","2"]}$card$),
(2,32,$card${"kind":2,"q":"Remember what we wore on our first date?","opts":["1","2"]}$card$),
(2,33,$card${"kind":2,"q":"Invent a new holiday?","opts":["1","2"]}$card$),
(2,34,$card${"kind":2,"q":"Start a dance party while cooking?","opts":["1","2"]}$card$),
(2,35,$card${"kind":2,"q":"Name a houseplant?","opts":["1","2"]}$card$),
(2,36,$card${"kind":2,"q":"Walk into a room and forget why?","opts":["1","2"]}$card$),
(2,37,$card${"kind":2,"q":"Pack for a week for one night away?","opts":["1","2"]}$card$),
(2,38,$card${"kind":2,"q":"Cry at a happy ending?","opts":["1","2"]}$card$),
(3,39,$card${"kind":3,"q":"Which one?","opts":["Pizza","Tacos"]}$card$),
(3,40,$card${"kind":3,"q":"Which one?","opts":["Surprise","Plan"]}$card$),
(3,41,$card${"kind":3,"q":"Which one?","opts":["Beach","Mountains"]}$card$),
(3,42,$card${"kind":3,"q":"Which one?","opts":["Dancing","Singing"]}$card$),
(3,43,$card${"kind":3,"q":"Which one?","opts":["Sunrise","Sunset"]}$card$),
(3,44,$card${"kind":3,"q":"Which one?","opts":["Train","Road trip"]}$card$),
(3,45,$card${"kind":3,"q":"Which one?","opts":["Cozy night","Big party"]}$card$),
(3,46,$card${"kind":3,"q":"Which one?","opts":["Board games","Video games"]}$card$),
(3,47,$card${"kind":3,"q":"Which one?","opts":["Comedy","Mystery"]}$card$),
(3,48,$card${"kind":3,"q":"Which one?","opts":["Sweet","Salty"]}$card$),
(3,49,$card${"kind":3,"q":"Which one?","opts":["Books","Films"]}$card$),
(3,50,$card${"kind":3,"q":"Which one?","opts":["Tiny cabin","Loft apartment"]}$card$),
(3,51,$card${"kind":3,"q":"Which one?","opts":["Coffee","Tea"]}$card$),
(3,52,$card${"kind":3,"q":"Which one?","opts":["Handwritten letter","Voice note"]}$card$),
(3,53,$card${"kind":3,"q":"Which one?","opts":["Early bird","Night owl"]}$card$),
(3,54,$card${"kind":3,"q":"Which one?","opts":["Cat café","Dog park"]}$card$),
(3,55,$card${"kind":3,"q":"Which one?","opts":["Picnic","Fine dining"]}$card$),
(4,56,$card${"kind":4,"q":"Truth • What’s your silliest comfort ritual?\nDare • Make up a silly handshake together."}$card$),
(4,57,$card${"kind":4,"q":"Truth • What’s a small kindness you still remember?\nDare • Give an Oscar speech thanking me for something tiny."}$card$),
(4,58,$card${"kind":4,"q":"Truth • What’s a habit of mine you secretly love?\nDare • Invent a dance move named after us."}$card$),
(4,59,$card${"kind":4,"q":"Truth • What did you want to be at six?\nDare • Mime your favorite day of the week."}$card$),
(4,60,$card${"kind":4,"q":"Truth • What would you love to try together?\nDare • Describe me using five food metaphors."}$card$),
(4,61,$card${"kind":4,"q":"Truth • Which of our jokes still makes you smile?\nDare • Narrate our last meal like a sports commentator."}$card$),
(4,62,$card${"kind":4,"q":"Truth • What did you notice about me first?\nDare • Make up a five-second theme tune for us."}$card$),
(4,63,$card${"kind":4,"q":"Truth • What tiny thing makes you feel loved?\nDare • Deliver a compliment like a weather forecast."}$card$),
(4,64,$card${"kind":4,"q":"Truth • Which embarrassing song do you still love?\nDare • Pretend to advertise a nearby object."}$card$),
(7,65,$card${"kind":7,"q":"Which animals sometimes hold paws while resting on water?","opts":["Sea otters","Beavers","Walruses"],"solution":"Sea otters","explanation":"Sea otters can link paws to avoid drifting apart."}$card$),
(7,66,$card${"kind":7,"q":"What does the Japanese word “koi” mean besides a fish?","opts":["Sunrise","A shared meal","Romantic love"],"solution":"Romantic love","explanation":"Different Japanese characters for koi can refer to love or carp."}$card$),
(7,67,$card${"kind":7,"q":"Which planet has the longest day (one spin)?","opts":["Earth","Venus","Jupiter"],"solution":"Venus","explanation":"Venus takes around 243 Earth days to rotate once."}$card$),
(7,68,$card${"kind":7,"q":"Which flower gives us vanilla pods?","opts":["Orchid","Rose","Tulip"],"solution":"Orchid","explanation":"Vanilla comes from the fruit of a climbing orchid."}$card$),
(7,69,$card${"kind":7,"q":"Which bird often performs a synchronized dance with a mate?","opts":["Kiwi","Emu","Crane"],"solution":"Crane","explanation":"Crane pairs bow and leap as part of their dances."}$card$),
(7,70,$card${"kind":7,"q":"What is the smallest prime number?","opts":["2","3","1"],"solution":"2","explanation":"Two is the only even prime number."}$card$),
(7,71,$card${"kind":7,"q":"Which world has a heart-shaped region called Tombaugh Regio?","opts":["Mercury","Pluto","Mars"],"solution":"Pluto","explanation":"New Horizons photographed Pluto’s icy heart in 2015."}$card$),
(7,72,$card${"kind":7,"q":"How many hearts does an octopus have?","opts":["3","2","4"],"solution":"3","explanation":"Two pump blood to the gills and one to the rest of the body."}$card$),
(7,73,$card${"kind":7,"q":"Where did the tango develop?","opts":["Madrid","The Río de la Plata region","Paris"],"solution":"The Río de la Plata region","explanation":"Tango grew in Buenos Aires and Montevideo."}$card$),
(7,74,$card${"kind":7,"q":"Which city has a famous Bridge of Sighs by the Doge’s Palace?","opts":["Florence","Venice","Naples"],"solution":"Venice","explanation":"The enclosed limestone bridge crosses the Rio di Palazzo."}$card$),
(8,75,$card${"kind":8,"q":"I knew we clicked when…"}$card$),
(8,76,$card${"kind":8,"q":"I feel most at home when…"}$card$),
(8,77,$card${"kind":8,"q":"The soundtrack of our life needs…"}$card$),
(8,78,$card${"kind":8,"q":"A day that deserves a sequel is…"}$card$),
(8,79,$card${"kind":8,"q":"One day I’d love us to…"}$card$),
(8,80,$card${"kind":8,"q":"Our best inside joke started when…"}$card$),
(8,81,$card${"kind":8,"q":"We make a great team because…"}$card$),
(8,82,$card${"kind":8,"q":"A little tradition we could start is…"}$card$),
(8,83,$card${"kind":8,"q":"I wish we had a photo of…"}$card$),
(9,84,$card${"kind":9,"q":"An animal"}$card$),
(9,85,$card${"kind":9,"q":"A movie"}$card$),
(9,86,$card${"kind":9,"q":"A TV show"}$card$),
(9,87,$card${"kind":9,"q":"A place"}$card$),
(9,88,$card${"kind":9,"q":"A song"}$card$),
(9,89,$card${"kind":9,"q":"A shared memory"}$card$),
(9,90,$card${"kind":9,"q":"A favorite meal"}$card$),
(11,91,$card${"kind":11,"q":"Dance for a minute"}$card$),
(11,92,$card${"kind":11,"q":"Plan a mini picnic"}$card$),
(11,93,$card${"kind":11,"q":"Swap compliments"}$card$),
(11,94,$card${"kind":11,"q":"Doodle each other"}$card$),
(11,95,$card${"kind":11,"q":"Share a happy memory"}$card$),
(11,96,$card${"kind":11,"q":"Pick a song each"}$card$),
(11,97,$card${"kind":11,"q":"Make up a handshake"}$card$),
(11,98,$card${"kind":11,"q":"Tell your worst joke"}$card$),
(12,99,$card${"kind":12,"q":"Draw and guess","solution":"Headphones"}$card$),
(12,100,$card${"kind":12,"q":"Draw and guess","solution":"Campfire"}$card$),
(12,101,$card${"kind":12,"q":"Draw and guess","solution":"Ice cream truck"}$card$),
(12,102,$card${"kind":12,"q":"Draw and guess","solution":"Pancakes"}$card$),
(12,103,$card${"kind":12,"q":"Draw and guess","solution":"Sneaker"}$card$),
(12,104,$card${"kind":12,"q":"Draw and guess","solution":"Skateboard"}$card$),
(12,105,$card${"kind":12,"q":"Draw and guess","solution":"Postcard"}$card$),
(12,106,$card${"kind":12,"q":"Draw and guess","solution":"Lighthouse"}$card$),
(12,107,$card${"kind":12,"q":"Draw and guess","solution":"Pineapple"}$card$),
(12,108,$card${"kind":12,"q":"Draw and guess","solution":"Roller coaster"}$card$),
(12,109,$card${"kind":12,"q":"Draw and guess","solution":"Hot air balloon"}$card$),
(12,110,$card${"kind":12,"q":"Draw and guess","solution":"Snow globe"}$card$),
(12,111,$card${"kind":12,"q":"Draw and guess","solution":"Backpack"}$card$),
(12,112,$card${"kind":12,"q":"Draw and guess","solution":"Rainbow"}$card$),
(12,113,$card${"kind":12,"q":"Draw and guess","solution":"Jellyfish"}$card$),
(12,114,$card${"kind":12,"q":"Draw and guess","solution":"Birthday cake"}$card$),
(13,115,$card${"kind":13,"q":"Room with a view","clue1":"The first digit is the sides of a triangle. The last is twice the first.","clue2":"The middle digit is the sum of the other two.","solution":"396","explanation":"Three sides, then double that for the final digit."}$card$),
(13,116,$card${"kind":13,"q":"The lighthouse","clue1":"Start with the number of days in a week. End with the number of wheels on a bicycle.","clue2":"The middle digit is the first minus the last.","solution":"752","explanation":"Subtract the wheels from the days."}$card$),
(13,117,$card${"kind":13,"q":"Stargazing","clue1":"Put the number of planets in our solar system first. Put the number of Earth moons last.","clue2":"The middle digit is the first divided by two.","solution":"841","explanation":"Pluto is a dwarf planet."}$card$),
(13,118,$card${"kind":13,"q":"The missing train","clue1":"Our train leaves at 6 in the evening. Use a 24-hour clock.","clue2":"The minutes equal half an hour plus a quarter hour. Enter HHMM.","solution":"1845","explanation":"Convert 6 PM to 18 hours."}$card$),
(13,119,$card${"kind":13,"q":"Three digits, one way out","clue1":"The first digit is 4. The next is double it.","clue2":"The last digit is three less than the middle one.","solution":"485","explanation":"Start with 4, then double, then subtract 3."}$card$),
(14,120,$card${"kind":14,"q":"Your secret mission","solution":"Get your partner to hum a tune."}$card$),
(14,121,$card${"kind":14,"q":"Your secret mission","solution":"Find out which city your partner wants to visit next."}$card$),
(14,122,$card${"kind":14,"q":"Your secret mission","solution":"Get your partner to say the name of a fruit."}$card$),
(14,123,$card${"kind":14,"q":"Your secret mission","solution":"Make your partner smile using only gestures."}$card$),
(14,124,$card${"kind":14,"q":"Your secret mission","solution":"Slip a genuine compliment into a story."}$card$),
(14,125,$card${"kind":14,"q":"Your secret mission","solution":"Get your partner to laugh using a made-up word."}$card$),
(14,126,$card${"kind":14,"q":"Your secret mission","solution":"Mention a favorite memory without saying the word “remember”."}$card$),
(14,127,$card${"kind":14,"q":"Your secret mission","solution":"Invent a secret greeting with your partner."}$card$),
(15,128,$card${"kind":15,"q":"A front row seat at any concert"}$card$),
(15,129,$card${"kind":15,"q":"Breakfast in bed every Friday"}$card$),
(15,130,$card${"kind":15,"q":"A magic laundry basket"}$card$),
(15,131,$card${"kind":15,"q":"An extra Sunday every week"}$card$),
(15,132,$card${"kind":15,"q":"A year of free brunches"}$card$),
(15,133,$card${"kind":15,"q":"A free flight anywhere"}$card$),
(15,134,$card${"kind":15,"q":"A private island for a week"}$card$),
(15,135,$card${"kind":15,"q":"A personal chef for a month"}$card$),
(15,136,$card${"kind":15,"q":"A library of unreleased movies"}$card$),
(16,137,$card${"kind":16,"q":"Where?","opts":["At home","In a park","In town"]}$card$),
(16,138,$card${"kind":16,"q":"What’s on the menu?","opts":["A shared dessert","Picnic snacks","Takeout"]}$card$),
(16,139,$card${"kind":16,"q":"How do we end it?","opts":["A favorite song","A silly selfie","A round of trivia"]}$card$),
(17,140,$card${"kind":17,"q":"Movie genres","opts":["Comedy","Romance","Action","Drama","Sci-fi"]}$card$),
(17,141,$card${"kind":17,"q":"Dream days off","opts":["Read","Hike","Brunch","Sleep","Game"]}$card$),
(17,142,$card${"kind":17,"q":"Little gestures","opts":["Hugs","Notes","Flowers","Compliments","Help with chores"]}$card$),
(17,143,$card${"kind":17,"q":"Desserts","opts":["Ice cream","Brownies","Fruit","Cookies","Cheesecake"]}$card$),
(18,144,$card${"kind":18,"q":"A cat gives us a map…"}$card$),
(18,145,$card${"kind":18,"q":"We wake up on a tiny island…"}$card$),
(18,146,$card${"kind":18,"q":"The moon sends us a letter…"}$card$),
(18,147,$card${"kind":18,"q":"A door appears in our kitchen…"}$card$),
(18,148,$card${"kind":18,"q":"An unexpected parcel arrives…"}$card$);

create table hugshuffle_private.game_sessions (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references hugshuffle_private.couples(id) on delete cascade,
  mode smallint not null check (mode between 0 and 19),
  started timestamptz not null default clock_timestamp(),
  finished timestamptz,
  first_seat smallint not null check(first_seat in (1,2)),
  cards jsonb not null,
  completed jsonb not null default '[]',
  points int not null default 0
);
create index games_by_pair on hugshuffle_private.game_sessions(couple_id,started desc);
create unique index one_open_game on hugshuffle_private.game_sessions(couple_id) where finished is null;

create table hugshuffle_private.game_moves (
  game uuid not null references hugshuffle_private.game_sessions(id) on delete cascade,
  turn int not null,
  seat smallint not null,
  choice text not null,
  clue text,
  primary key(game,turn,seat)
);

create table hugshuffle_private.postcards (
  id uuid primary key default gen_random_uuid(),
  couple_id uuid not null references hugshuffle_private.couples(id) on delete cascade,
  author uuid not null references hugshuffle_private.profiles(user_id) on delete cascade,
  kind text not null check(kind in ('note','hug','kiss','thinking','gift','date','reunion','available','memory','playlist','movie','trip','letter','capsule')),
  body text not null check(char_length(body) between 1 and 1200),
  posted timestamptz not null default now(),
  delivery timestamptz not null default now(),
  meeting timestamptz,
  photo bytea,
  reaction text,
  reacted_by uuid references hugshuffle_private.profiles(user_id) on delete set null
);
create index postcard_inbox on hugshuffle_private.postcards(couple_id, delivery desc);
create index postcard_author on hugshuffle_private.postcards(author, posted desc);
alter table hugshuffle_private.game_cards enable row level security;
alter table hugshuffle_private.game_sessions enable row level security;
alter table hugshuffle_private.game_moves enable row level security;
alter table hugshuffle_private.postcards enable row level security;
revoke all on hugshuffle_private.game_cards, hugshuffle_private.game_sessions, hugshuffle_private.game_moves,
 hugshuffle_private.postcards from public, anon, authenticated;

alter table hugshuffle_private.xp_transactions
  drop constraint xp_transactions_reason_check,
  drop constraint xp_transactions_points_check,
  add constraint allowed_award check((reason='daily' and points=10) or (reason='remote' and points=20));

-- Serialized by the same lock used by disconnect, block and daily answers.
create function public.start_game(expected_couple uuid, mode int) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := hugshuffle_private.lock_pair(expected_couple);
  seat_no int;
  count_cards int;
  deck jsonb;
  first_card jsonb;
  game_id uuid;
begin
  if $2 is null or $2 not between 0 and 19 then raise exception 'Unknown game.'; end if;
  select seat into seat_no from hugshuffle_private.profiles where user_id=me;
  if exists(select from hugshuffle_private.game_sessions where couple_id=$1 and finished is null) then
    raise exception 'Finish the current game first.';
  end if;
  if (select count(*) from hugshuffle_private.game_sessions where couple_id=$1 and started > now()-interval '5 minutes') >= 12 then
    raise exception 'Take a break before starting another game.';
  end if;
  count_cards := case when $2 in (5,6,12,17) then 2 when $2 in (10,11) then 1
     when $2=15 then 5 when $2=14 then 2 else 3 end;
  if $2=19 then
    select jsonb_agg((select content from hugshuffle_private.game_cards where kind=x order by random() limit 1) order by i)
      into deck from unnest(array[0,1,2,3,7]) with ordinality as kinds(x,i);
  elsif $2 in (5,6) then
    select jsonb_agg(jsonb_build_object('kind',$2,'q',case $2 when 5 then 'Spot the lie' else 'Guess the memory' end))
      into deck from generate_series(1,2);
  elsif $2=10 then
    select jsonb_build_array(jsonb_build_object('kind',10,'q','Love bingo','opts',jsonb_agg(item))) into deck from (
       select item from unnest(array['Swap a song','Share a photo','Blow a kiss','Send a hug','Find something pink','Make up a rhyme','Plan a picnic','Draw a heart','Wave hello','Give thanks','Trade a pun','Send a selfie']) as x(item)
       order by random() limit 9
    ) as board;
  elsif $2=18 then
    select content into first_card from hugshuffle_private.game_cards where kind=18 order by random() limit 1;
    select jsonb_agg(first_card) into deck from generate_series(1,6);
  else
    select jsonb_agg(content) into deck from (
      select content from hugshuffle_private.game_cards where kind=$2 order by
        case when $2=16 then position else random() end limit count_cards
    ) as drawn;
    if $2=14 then
      deck := jsonb_build_array(jsonb_build_object('kind',14,'q','Secret missions',
        'clue1',deck->0->>'solution','clue2',deck->1->>'solution'));
    end if;
  end if;
  insert into hugshuffle_private.game_sessions(couple_id, mode,first_seat,cards)
   values ($1,$2,seat_no,deck) returning id into game_id;
  return game_id;
end;
$$;

create function public.end_game(expected_couple uuid, session_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  perform hugshuffle_private.lock_pair(expected_couple);
  -- Erases sealed submissions rather than revealing them.
  delete from hugshuffle_private.game_sessions where couple_id=$1 and id=$2 and finished is null;
end;
$$;

create function public.play_turn(expected_couple uuid, session_id uuid,
  turn_no int, answer text, hint text default null) returns void
language plpgsql security definer set search_path = '' as $$
declare
  me uuid := hugshuffle_private.lock_pair(expected_couple);
  s hugshuffle_private.game_sessions%rowtype;
  seat_no int;
  leader int;
  k int;
  card jsonb;
  move text := btrim($4,E' \n\t\r');
  clue text := nullif(btrim($5,E' \n\t\r'),'');
  my_turn boolean;
  prior hugshuffle_private.game_moves%rowtype;
  draft jsonb;
  winning text;
  scored bool;
  last_round boolean;
  seat1 text; seat2 text;
begin
  select seat into seat_no from hugshuffle_private.profiles where user_id=me;
  select * into s from hugshuffle_private.game_sessions where id=$2 and couple_id=$1 and finished is null;
  if not found or $3 is distinct from jsonb_array_length(s.completed) then
    raise exception 'This round changed. Refresh to continue.';
  end if;
  leader := case when $3%2=0 then s.first_seat else 3-s.first_seat end;
  my_turn := leader=seat_no;
  card := s.cards->$3;
  k := (card->>'kind')::int;
  if move is null or char_length(move) not between 1 and 500 then raise exception 'Enter an answer.'; end if;
  if exists(select from hugshuffle_private.game_moves where game=$2 and turn=$3 and seat=seat_no) then
    raise exception 'You already played.';
  end if;
  select * into prior from hugshuffle_private.game_moves where game=$2 and turn=$3 and seat<>seat_no;
  if k in (5,6,9,12,18) and not my_turn and prior.game is null then raise exception 'Wait for a clue.'; end if;
  if k in (0,1,2,3,7,16) and not (card->'opts' ? move) then raise exception 'Choose from the card.'; end if;
  if k in (5,6,9,12) and my_turn then
    if clue is null or char_length(clue) > (case when k=12 then 26000 else 500 end) then
      raise exception 'Include a clue.';
    end if;
    if k=5 and (array_length(string_to_array(clue,E'\n'),1)<>3 or not (move=any(string_to_array(clue,E'\n')))) then
      raise exception 'Send three statements.';
    end if;
    if k=12 then
      -- The drawing client sends strokes of integer coordinates. Bound both
      -- coordinate size and point count before publishing a clue to the partner.
      if clue !~ '^[0-9,;|]+$' or
         length(clue)-length(replace(clue,',','')) not between 1 and 2400 or
         exists(select from unnest(string_to_array(replace(clue,'|',';'),';')) x(pt)
           where not case when pt ~ '^[0-9]{1,3},[0-9]{1,3}$' then
             split_part(pt,',',1)::int <= 300 and split_part(pt,',',2)::int <= 300
             else false end)
      then raise exception 'Invalid sketch.'; end if;
      move:=card->>'solution';
    end if;
  else
    clue:=null;
  end if;
  if k=17 and (array_length(string_to_array(move,E'\n'),1)<>5 or
     (select count(distinct v) from unnest(string_to_array(move,E'\n')) v where card->'opts' ? v)<>5) then
    raise exception 'Rank all five choices.';
  end if;
  if k=15 then
    if move !~ '^[0-9]{1,3}$' then raise exception 'Choose a whole number.'; end if;
    if (select coalesce(sum(choice::int),0) from hugshuffle_private.game_moves
        where game=s.id and seat=seat_no) + move::int > 100 then
      raise exception 'Not enough coins.';
    end if;
  end if;
  if k=10 and move not in ('012','345','678','036','147','258','048','246') then raise exception 'Complete a line.'; end if;

  insert into hugshuffle_private.game_moves(game,turn,seat,choice,clue) values($2,$3,seat_no,move,clue);
  if prior.game is null and k<>18 then return; end if;
  seat1:=case when seat_no=1 then move else prior.choice end;
  seat2:=case when seat_no=2 then move else prior.choice end;
  winning:=card->>'solution';
  scored:=case
    when k in (7,13) then seat1=winning and seat2=winning
    when k in (4,8,10,11,14,15,18) then true
    else lower(seat1)=lower(seat2) end;
  draft:=jsonb_build_object('question',card->>'q','a',seat1,'b',seat2,'scored',scored,
    'kind',k,'solution',winning,'explanation',card->>'explanation',
    'hint',case when k in(5,6,9) then prior.clue end,
    'plan',case when k=16 then case when leader=1 then seat1 else seat2 end end);
  if k=14 then draft:=draft||jsonb_build_object('clue1',card->>'clue1','clue2',card->>'clue2'); end if;
  last_round:=$3+1=jsonb_array_length(s.cards);
  update hugshuffle_private.game_sessions set completed=completed||jsonb_build_array(draft),
    points=points+scored::int,finished=case when last_round then clock_timestamp() end where id=$2;
  if last_round then
    insert into hugshuffle_private.xp_transactions(couple_id,day,reason,points)
      values($1,(clock_timestamp() at time zone 'UTC')::date,'remote',20) on conflict do nothing;
    delete from hugshuffle_private.game_sessions where id in
      (select id from hugshuffle_private.game_sessions where couple_id=$1 and finished is not null order by started desc offset 12);
  end if;
end;
$$;

create function public.send_postcard(expected_couple uuid, kind text, body text,
  delivery_time timestamptz default null, meeting_time timestamptz default null, photo_data text default null)
returns uuid language plpgsql security definer set search_path = '' as $$
declare
  me uuid := hugshuffle_private.lock_pair(expected_couple);
  send_at timestamptz:=coalesce(delivery_time,now());
  msg_id uuid;
  image_data bytea;
begin
  if (select count(*) from hugshuffle_private.postcards where author=me and posted > now()- interval '1 minute')>=10 then
    raise exception 'Please wait a minute before sending more.';
  end if;
  if not isfinite(send_at) or send_at>now()+interval '20 years' or send_at<now()-interval '1 minute' then
    raise exception 'Choose a valid delivery time.';
  end if;
  if (meeting_time is null) is distinct from ($2 not in ('date','reunion','available','trip','movie'))
    or not isfinite(meeting_time) or meeting_time < send_at or meeting_time>now()+interval '20 years' then
    raise exception 'Choose a future time for this plan.';
  end if;
  if (select count(*) from hugshuffle_private.postcards where author=me and couple_id=$1)>=40 then
    raise exception 'Your mailbox is full. Remove one of your earlier messages.';
  end if;
  if photo_data is not null then
    if $2<>'memory' or char_length(photo_data)>180000 then raise exception 'Choose a smaller photo.'; end if;
    if (select count(*) from hugshuffle_private.postcards where author=me and photo is not null)>=6 then
      raise exception 'Remove a picture before sharing another.';
    end if;
    image_data:=decode(photo_data,'base64');
    if octet_length(image_data) not between 32 and 131072
       or substring(image_data from 1 for 16) <> decode('89504e470d0a1a0a0000000d49484452','hex')
       or substring(image_data from 17 for 4) not between decode('00000001','hex') and decode('00000200','hex')
       or substring(image_data from 21 for 4) not between decode('00000001','hex') and decode('00000200','hex') then
      raise exception 'Choose a small PNG photo.';
    end if;
  end if;
  insert into hugshuffle_private.postcards(couple_id,author,kind,body,delivery,meeting,photo)
    values($1,me,$2,btrim($3,E' \n\r\t'),send_at,meeting_time,image_data) returning id into msg_id;
  return msg_id;
end;
$$;

create function public.remove_postcard(expected_couple uuid, item uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare me uuid := hugshuffle_private.lock_pair(expected_couple);
begin
  delete from hugshuffle_private.postcards where id=item and couple_id=$1 and author=me;
  if not found then raise exception 'You can only remove your own messages.'; end if;
end;
$$;

create function public.react_postcard(expected_couple uuid, item uuid, icon text) returns void
language plpgsql security definer set search_path = '' as $$
declare me uuid := hugshuffle_private.lock_pair(expected_couple);
begin
  if $3 is not null and $3 not in ('❤️','😂','🥰','✨') then raise exception 'Pick an emoji.'; end if;
  update hugshuffle_private.postcards set reaction=$3,reacted_by=case when $3 is not null then me end
    where id=item and couple_id=$1 and author<>me and delivery<=now();
  if not found then raise exception 'Message unavailable.'; end if;
end;
$$;

create function public.open_postcard_photo(expected_couple uuid, item uuid) returns text
language sql stable security definer set search_path = '' as $$
  select encode(m.photo,'base64') from hugshuffle_private.postcards m
    join hugshuffle_private.profiles p on m.couple_id=p.couple_id
  where m.id=$2 and m.couple_id=$1 and p.user_id=hugshuffle_private.viewer()
    and (m.author=p.user_id or m.delivery<=now());
$$;

-- A single snapshot to resume an active turn, review results or catch up on
-- messages. Never expose the full deck, a hidden answer or a pending delivery.
create function public.distance_state(expected_couple uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  me uuid := hugshuffle_private.viewer();
  seat_no int;
  s hugshuffle_private.game_sessions%rowtype;
  n int;
  card jsonb;
  leader int;
  mode_id int;
  mine bool;
  partner_clue text;
  game_data jsonb;
begin
  select seat into seat_no from hugshuffle_private.profiles where user_id=me and couple_id=$1;
  if seat_no is null then raise exception 'Your connection changed. Refresh and try again.'; end if;
  select * into s from hugshuffle_private.game_sessions where couple_id=$1 and finished is null;
  if found then
    n:=jsonb_array_length(s.completed);
    card:=s.cards->n;
    mode_id:=(card->>'kind')::int;
    leader:=case when n%2=0 then s.first_seat else 3-s.first_seat end;
    select exists(select from hugshuffle_private.game_moves where game=s.id and turn=n and seat=seat_no)
      into mine;
    if mode_id in (5,6,9,12) and leader<>seat_no then
      select clue into partner_clue from hugshuffle_private.game_moves where game=s.id and turn=n and seat=leader;
    end if;
    game_data:=jsonb_build_object('id',s.id,'mode',s.mode,'leader',leader,'turn',n,'played',mine,
      'kind',mode_id,'q',card->>'q','opts',card->'opts','total',jsonb_array_length(s.cards),'results',s.completed,
      'score',s.points,'clue',case
      when mode_id in (13,14) then card->>('clue'||seat_no::text)
      when mode_id=12 and leader=seat_no then card->>'solution' else partner_clue end);
  end if;
  return jsonb_build_object(
    'seat',seat_no,'game',game_data,
    'partner',(select display_name from hugshuffle_private.profiles where couple_id=$1 and user_id<>me),
    'xp',(select coalesce(sum(points),0) from hugshuffle_private.xp_transactions where couple_id=$1),
    'history',coalesce((select jsonb_agg(jsonb_build_object(
      'mode',mode,'score',points,'results',completed,'date',finished) order by finished desc)
      from hugshuffle_private.game_sessions where couple_id=$1 and finished is not null),'[]'::jsonb),
    'mail',coalesce((select jsonb_agg(jsonb_build_object('id',m.id,'kind',m.kind,
      'body',m.body,'delivery',m.delivery,'pending',m.delivery>now(),'meeting',m.meeting,
      'mine',m.author=me,'photo',m.photo is not null,'reaction',m.reaction) order by m.delivery desc)
      from hugshuffle_private.postcards m where m.couple_id=$1 and (m.author=me or m.delivery<=now())),'[]'::jsonb));
end;
$$;

-- Preserve the existing account export contract. Export only the caller's
-- submissions, including any scheduled messages and their own attachments.
alter function public.export_my_data() set schema hugshuffle_private;
revoke execute on function hugshuffle_private.export_my_data() from public, anon, authenticated;
create function public.export_my_data() returns jsonb
language sql stable security definer set search_path = '' as $$
 select hugshuffle_private.export_my_data() || jsonb_build_object(
   'postcards',coalesce((select jsonb_agg(jsonb_build_object('kind',kind,'body',body,'delivery',delivery,'meeting',meeting,
     'photo_base64',encode(photo,'base64'))) from hugshuffle_private.postcards where author=hugshuffle_private.viewer()),'[]'::jsonb),
   'moves',coalesce((select jsonb_agg(jsonb_build_object('mode',g.mode,'started',g.started,'turn',m.turn,
     'answer',m.choice,'hint',m.clue)) from hugshuffle_private.game_sessions g
     join hugshuffle_private.game_moves m on m.game=g.id
     join hugshuffle_private.profiles p on p.couple_id=g.couple_id and p.seat=m.seat
     where p.user_id=hugshuffle_private.viewer()),'[]'::jsonb)
 );
$$;

revoke execute on function public.start_game(uuid,int),public.end_game(uuid,uuid),
  public.play_turn(uuid,uuid,int,text,text), public.send_postcard(uuid,text,text,timestamptz,timestamptz,text),
  public.remove_postcard(uuid,uuid), public.react_postcard(uuid,uuid,text),
  public.open_postcard_photo(uuid,uuid), public.distance_state(uuid), public.export_my_data()
from public, anon, authenticated;
grant execute on function public.start_game(uuid,int),public.end_game(uuid,uuid),
  public.play_turn(uuid,uuid,int,text,text), public.send_postcard(uuid,text,text,timestamptz,timestamptz,text),
  public.remove_postcard(uuid,uuid), public.react_postcard(uuid,uuid,text),
  public.open_postcard_photo(uuid,uuid), public.distance_state(uuid), public.export_my_data()
to authenticated;
commit;
