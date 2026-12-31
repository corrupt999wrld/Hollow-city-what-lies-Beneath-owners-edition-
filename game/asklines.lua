-- ASKING ABOUT A WARE (Y in a shop). YOUR WRITING: change any line you like.
-- Each ware has two lines, said in turn. Words in {braces} are filled in with
-- the real numbers, so a line can never quote a wrong price or strength:
--   {cost} price           {atk} attack           {sta} stamina (swing or food)
--   {deep} deepest level a weapon cuts at full strength
--   {def} defence          {off} taken off each blow
--   {hp} health            {n} elixir strength    {back} stamina given back
--   {rest} seconds of resting that equals          {sec} seconds a drink lasts
--   {quick} walking speed  {dmg} damage a turn    {turns} turns
--   {dodge} blows in 100 they dodge   {bleed} health a bite takes each turn
--   {arrow} price of an arrow         {carry} elixirs a follower carries
local C = require("content")
local B = require("battle")
local Wares = require("wares")
local Dg = require("dungeon")
local Mate = require("buddy")
local A = {}

-- the real numbers behind a ware, to fill the {braces} with
function A.facts(id, price, stock, quick)
  local it = C.items[id] or {}
  local atk, deep, arrow = it.type == "weapon" and it.power or nil, 0, nil
  if id == "arrows" or id == "parrows" then atk = C.items.crossbow.power end
  if atk then
    for f = 1, Dg.MAX do if atk >= (B.DEEP.need[f] or 0) then deep = f end end
  end
  for _, s in ipairs(stock) do if s[1] == "arrows" then arrow = s[2] end end
  local back = it.n and 2 + it.n*2
  local f = {cost=price..(price == 1 and " coin" or " coins"), atk=atk, deep=deep,
    sta=it.sta, def=it.def, off=it.def and math.floor(math.min(10, it.def)/2),
    hp=it.hp or (it.type == "heal" and it.power) or nil, n=it.n,
    back=back, rest=back and back*5, sec=it.drunk or it.quick, quick=quick,
    dodge=math.floor(B.DODGE_CHANCE*100 + 0.5), bleed=2, arrow=arrow, carry=Mate.CARRY}
  if id == "parrows" then f.dmg, f.turns = 3, 3
  elseif id == "stink" then f.dmg, f.turns = Wares.STINK, Wares.TURNS end
  return f
end

A.lines = {
  -- THE DWARF SMITH -------------------------------------------------
  nugget = {
    "Five nuggets buys ye 1 gold coin, friend. I weigh 'em fair, ask anyone on this street.",
    "Pockets clinkin'? Every 5 nuggets is 1 gold coin in yer hand. Neighbours get honest scales.",
  },
  sword1 = {
    "Steel Sword, {cost}: {atk} attack, {sta} stamina a swing, true to level {deep}. Half the street began on one!",
    "Just {cost} for {atk} attack at {sta} stamina a swing. Good to level {deep}. Me own nephew swears by it.",
  },
  sword2 = {
    "Bronze Sword, {cost}: {atk} attack, {sta} stamina a swing, full bite to level {deep}. Heavy, but loyal.",
    "{atk} attack and full bite to level {deep} for {cost}. It takes {sta} stamina a swing, so pack some jerky!",
  },
  goldsword = {
    "The Gold Sword! {atk} attack, only {sta} stamina a swing, full bite to level {deep}. {cost}, and worth it.",
    "Aye, {cost}. But {atk} attack at {sta} stamina carries ye to level {deep}. The knights pop in to admire her.",
  },
  crossbow = {
    "Crossbow, {cost}: {atk} attack, {sta} stamina, good to level {deep}. X loads it. Arrows are {arrow} coins.",
    "Tired arms? {atk} attack for {sta} stamina, to level {deep}, at {cost}. Stand back and let her sing!",
  },
  arrows = {
    "Arrows, {cost} each. One shot at {atk} attack from yer crossbow. Take a fistful before the stairs.",
    "{cost} buys a {atk} attack shot that costs ye 0 stamina. Cheaper than a bandage, friend!",
  },
  parrows = {
    "Poison Arrow, {cost}: a {atk} attack shot, then {dmg} damage a turn for {turns} turns. Lovely and nasty.",
    "For {cost}, a {atk} attack shot that keeps bitin': {dmg} damage, {turns} turns runnin'. Goblins hate 'em.",
  },
  leather = {
    "Leather Armor, {cost}: {def} DEF, so {off} off every blow. A small price to keep yer ribs in place.",
    "{cost} gets ye {def} DEF, that's {off} less hurt each hit. I stitched it meself by the forge.",
  },
  steelarmor = {
    "Steel Armor: {def} DEF, the most there is! {off} off every blow for {cost}. The King's knights wear no better.",
    "{cost} for {def} DEF, and each hit lands {off} softer. Yer mother would want ye to have it.",
  },
  potion = {
    "Health Elixir, {cost}: {hp} health back in one gulp. Keep one on ye, neighbour, I mean it.",
    "{hp} health for {cost}. A follower can drink 'em too, and carries {carry}. Look after yer friends!",
  },
  atk1 = {
    "ATK Elixir +{n}, {cost}: +{n} damage till yer next fight's done. A wee kick for a wee price.",
    "{cost} puts +{n} on every blow for one whole fight. Sip it before ye swing, friend.",
  },
  atk3 = {
    "ATK Elixir +{n}, {cost}: +{n} damage on every hit this fight. The gate guards are fond of it.",
    "+{n} attack for {cost}, lasting a whole fight. Big goblin in yer way? Not for long!",
  },
  atk5 = {
    "+{n} damage for a full fight, {cost}. Tastes of pepper and fireworks, and folk keep comin' back.",
    "ATK Elixir +{n}, {cost}. Every swing hits {n} harder till the fight ends. Grand down deep.",
  },
  atk10 = {
    "The strong stuff: +{n} damage for one fight, {cost}. Save it for a Vampire Lord, neighbour.",
    "{cost} buys +{n} on every blow this fight. Strongest bottle on me shelf, that one.",
  },
  sta1 = {
    "Stamina Elixir +{n}, {cost}: {back} stamina at once. Cheaper than sittin' about for {rest} seconds!",
    "{back} stamina for {cost}. Just the thing when yer sword arm turns to porridge.",
  },
  sta3 = {
    "Stamina Elixir +{n}, {cost}: {back} stamina back. The night watch drink it, and so should you.",
    "{cost}, {back} stamina. That's a few more swings before the monsters get a say.",
  },
  sta5 = {
    "{back} stamina in one gulp for {cost}. Me cousin ran all the way home on one o' these!",
    "Stamina Elixir +{n}, {cost}: {back} stamina now, not after {rest} seconds of waitin'.",
  },
  sta10 = {
    "The big 'un: {back} stamina for {cost}. Restin' takes {rest} seconds to give ye that much!",
    "{cost} for {back} stamina in a blink. Deep-level folk won't set off without it.",
  },
  -- MORVANE, THE ITEM SHOP ------------------------------------------
  stink = {
    "Stink Bomb, {cost}: {dmg} damage a turn for {turns} turns to every monster there. Hold your nose, friend!",
    "For {cost} the whole pack suffers {dmg} damage a turn, {turns} turns long. My neighbours still complain.",
  },
  smoke = {
    "Smoke Bomb, {cost}: they lose 1 turn, then your strike or escape is 100% sure. Very handy, dear friend!",
    "Monsters dodge {dodge} blows in 100. Not through my smoke! {cost}: 1 free turn and a 100% sure move.",
  },
  garlic = {
    "Garlic Water, {cost}: stops a vampire bite at once. That saves you {bleed} health every single turn.",
    "Bitten? {cost} ends the loss of {bleed} health a turn. My gran swore by it, and she's still about.",
  },
  lavender = {
    "Lavender Oil, {cost}: 0 tarantulas bother you for 1 whole dungeon trip. Smells lovely too, no?",
    "One dab, {cost}, and tarantulas leave you be for 1 whole dungeon. For a neighbour, a bargain!",
  },
  bread = {
    "Fresh bread, {cost}, +{hp} health. Baked this morning and the crust still sings. Take a loaf, dear.",
    "Just {cost} for +{hp} health and a full belly. No kinder price on this street, I promise you.",
  },
  jerky = {
    "Dried Jerky, {cost}, +{sta} stamina. Chewy, salty, and it keeps forever. The guards love it.",
    "+{sta} stamina for {cost}. Tuck some in your bag for when that sword feels heavy, eh?",
  },
  -- THE TAVERN KEEPER -----------------------------------------------
  beer = {
    "House beer, love, {cost}: {sec} seconds of warm wobble at half pace. So sit and stay a while!",
    "Only {cost} for {sec} seconds tipsy at half speed. The whole street drinks it, and they're lovely.",
  },
  mead = {
    "Honey mead, {cost}: {sec} seconds of golden glow, half pace while it lasts. Local bees, naturally.",
    "{cost} buys {sec} seconds merry at half speed. My aunt keeps the bees out past the east wall.",
  },
  coffee = {
    "Coffee, {cost}: {sec} seconds walking {quick}x as fast. Best thing on the board before an errand!",
    "For {cost} your legs go {quick}x quicker for {sec} seconds. Even the knights sneak in for a cup.",
  },
  ale = {
    "Ale, {cost}: {sec} seconds tipsy at half pace. Brewed out the back, neighbour, none finer.",
    "Spare {cost}? That's {sec} seconds of merriment at half speed, and who's in a hurry in here?",
  },
  wine = {
    "Wine, {cost}: {sec} seconds feeling royal, at half pace. Same cask the nobles ask for, love!",
    "{cost}, {sec} seconds, half speed. A fine red to toast good King Edwin. Treat yourself!",
  },
  cider = {
    "Apple cider, {cost}: {sec} seconds of fizz and wobble at half pace. Picked by neighbours' own hands.",
    "{cost} for {sec} seconds tipsy. You'll stroll at half speed and smile the whole way, I promise.",
  },
}

local turn = {}
-- the next line for a ware, with its numbers in. nil if it has none
function A.line(id, facts)
  local set = A.lines[id]
  if not set then return end
  turn[id] = (turn[id] or 0) % #set + 1
  return (set[turn[id]]:gsub("{(%a+)}", function(k) return facts[k] and tostring(facts[k]) end))
end

return A
