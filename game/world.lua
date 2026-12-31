-- The Hollow City: city layout and building interiors
local ROYALS = require("royals")
local W = {W=800, H=900, T=32}

-- door = which side of the building the door is on
local function b(id, name, x, y, w, h, door, kind, tall)
  return {id=id, name=name, x=x, y=y, w=w, h=h, door=door, kind=kind, tall=tall}
end
W.zones = {
  b("palace",   "King's Palace",   250,  40, 300, 110, "s", "castle", 120),
  b("smithy",   "Dwarf Smithy",    450, 760, 110,  66, "w", "shop",    46),
  b("tavern",   "Tavern",          235, 640, 105,  80, "e", "tavern",  48),
  b("curios",   "Item Shop", 450, 650, 92,  70, "w", "wizard",  50),
  b("house1",   "House",            90, 420,  70,  62, "s", "house",   38),
  b("house2",   "House",           200, 420,  70,  62, "s", "house",   38),
  b("house3",   "House",            90, 520,  70,  62, "n", "house",   38),
  b("house4",   "House",           200, 520,  70,  62, "n", "house",   38),
  -- the newer part of the housing district, on its own lane
  b("house5",   "Cooper House",       40, 262,  70,  62, "s", "cottage", 36),
  b("house6",   "Miller House",      128, 262,  70,  62, "s", "cottage", 36),
  b("house7",   "Thatcher House",    216, 262,  70,  62, "s", "cottage", 36),
  b("house8",   "Weaver House",      296, 262,  70,  62, "s", "cottage", 36),
  b("barracks", "Knights Barracks", 530, 270, 120, 70, "w", "stone",   52),
  b("ork",      "Ork Hideout",     620, 520,  90,  66, "n", "shack",   40),
  b("dungeon",  "Dungeons",        470, 590,  60,  52, "w", "crypt",   34),
  -- three more ways down
  b("dungeon2", "Dungeons",         70, 170,  60,  52, "e", "crypt",   34),
  b("dungeon3", "Dungeons",        670, 170,  60,  52, "w", "crypt",   34),
  b("dungeon4", "Dungeons",         60, 826,  60,  52, "e", "crypt",   34),
  -- yours, once you buy it from the King
  b("myhouse",  "House For Sale",  290, 420,  70,  62, "s", "house",   38),
}

function W.doorPoint(z)
  local cx, cy = z.x + z.w/2, z.y + z.h/2
  if z.door == "n" then return cx, z.y - 14, -math.pi/2 end
  if z.door == "s" then return cx, z.y + z.h + 14, math.pi/2 end
  if z.door == "w" then return z.x - 14, cy, math.pi end
  return z.x + z.w + 14, cy, 0
end

-- streets: {x, y, w, h}
W.roads = {
  {380, 215, 40, 685},   -- main road: gate to palace
  { 70, 486, 660, 30},   -- cross road through the housing district
  {420, 778, 30, 30},    -- to the smithy
  {340, 665, 40, 30},    -- to the tavern
  {420, 670, 30, 30},    -- to the sorcerer, across the way
  {420, 600, 50, 30},    -- to the dungeons
  {420, 290, 110, 30},   -- to the barracks
  { 40, 330, 340, 30},   -- house lane
  {130, 181, 256, 30},   -- to the north west dungeon
  {414, 181, 256, 30},   -- to the north east dungeon
  {120, 838, 266, 30},   -- to the south west dungeon
}
W.walks = {}
for i, r in ipairs(W.roads) do W.walks[i] = {r[1]-16, r[2]-16, r[3]+32, r[4]+32} end
W.stairs = {336, 152, 128, 66}  -- palace steps

local function inside(list, x, y)
  for i = 1, #list do
    local r = list[i]
    if x >= r[1] and x < r[1]+r[3] and y >= r[2] and y < r[2]+r[4] then return true end
  end
end
function W.ground(x, y)
  local s = W.stairs
  if x >= s[1] and x < s[1]+s[3] and y >= s[2] and y < s[2]+s[4] then return "stair" end
  if inside(W.roads, x, y) then return "road" end
  if inside(W.walks, x, y) then return "side" end
  return "dirt"
end

-- props standing in the city: {kind, x, y, solid radius, label}
W.props = {
  {"campfire", 432, 742, 9},
  {"smithsign", 440, 766, 4, "DWARF SMITHY"},
  {"anvil", 440, 822, 7},
  {"tavernsign", 356, 656, 4, "TAVERN"},
  {"curiosign", 440, 656, 4, "ITEM SHOP"},
  {"lantern", 374, 690, 3}, {"lantern", 426, 700, 3}, {"lantern", 374, 570, 3},
  {"lantern", 426, 440, 3}, {"lantern", 376, 318, 3}, {"lantern", 426, 240, 3},
}

-- dead trees, pines and rocks on the empty ground
for _, q in ipairs({
  {"tree",199,107}, {"pine",730,88}, {"rock",280,749}, {"tree",629,806}, {"rock",104,63},
  {"pine",704,692}, {"tree",208,664}, {"pine",768,154}, {"rock",746,367}, {"tree",580,652},
  {"rock",61,566}, {"pine",730,833}, {"tree",32,862}, {"pine",597,860}, {"rock",506,440},
  {"tree",584,588}, {"rock",151,794}, {"pine",223,772}, {"tree",566,704}, {"pine",535,239},
  {"rock",102,738}, {"tree",534,383}, {"rock",592,408}, {"pine",29,107}, {"tree",120,641},
  {"pine",43,465}, {"rock",679,99}, {"tree",185,45}, {"rock",574,27}, {"pine",29,743},
  {"tree",592,112}, {"pine",307,549}, {"rock",523,736}, {"tree",717,630}, {"rock",305,601},
  {"pine",88,139}, {"tree",696,433}, {"pine",722,745},
}) do W.props[#W.props+1] = {q[1], q[2], q[3], q[1] == "rock" and 8 or 6} end

-- a lantern on the wall beside every door. offsets along that wall
local DOORLAMP = {castle={-66,66}, shop={31}, tavern={-35,35}, wizard={-32}, house={31}, cottage={-31},
  stone={-32}, shack={18}, crypt={20}}
for _, z in ipairs(W.zones) do
  for _, off in ipairs(DOORLAMP[z.kind]) do
    local x, y = z.x + z.w/2, z.y + z.h/2
    if z.door == "n" then x, y = x + off, z.y - 4
    elseif z.door == "s" then x, y = x + off, z.y + z.h + 4
    elseif z.door == "w" then x, y = z.x - 4, y + off
    else x, y = z.x + z.w + 4, y + off end
    W.props[#W.props+1] = {"walllantern", x, y, 0}
  end
end

-- peasant camps out on the empty ground: a campfire, thatch beds, a sleeper,
-- and two people who are awake (main.lua stands them there)
W.camps = {{724,292}, {640,732}, {172,724}, {632,56}, {140,112}}
W.campfolk = {}
for i, q in ipairs(W.camps) do
  local x, y = q[1], q[2]
  local function put(kind, dx, dy, r) W.props[#W.props+1] = {kind, x + dx, y + dy, r} end
  put("campfire", 0, 0, 9)
  put("thatchbed", -36, -12, 11)
  put(i % 2 == 0 and "thatchbed" or "thatchbed_sleeper", 34, -18, 11)
  put(i % 2 == 0 and "thatchbed_sleeper_f" or "thatchbed", 4, 38, 11)
  W.campfolk[#W.campfolk+1] = {x - 24, y + 17}
  W.campfolk[#W.campfolk+1] = {x + 27, y + 13}
end

-- people: knights guard the entrance and the palace
W.people = {
  {"knight", 362, 798, quest=1, name="Sir Roland"}, {"knight", 432, 712, post="intro", name="Sir Gareth"},
  {"knight", 362, 172, post="after", name="Sir Bertram"}, {"knight", 438, 172, quest=2, name="Sir Godwin"},
  {"knight", 340, 232, post="waiting", name="Sir Hamond"}, {"knight", 460, 232, post="after", name="Sir Oswin"},
}

-- INTERIORS. # stone, = wood, w window, p painting, f flag,
-- s shelves, r weapon rack, d door
local function room(name, floor, wall, rows, props, rects)
  local map = {}
  for y, line in ipairs(rows) do
    map[y] = {}
    for x = 1, #line do map[y][x] = line:sub(x, x) end
  end
  return {name=name, floor=floor, wall=wall, map=map, props=props, rects=rects or {}}
end
local function P(kind, cx, cy, r, extra)
  local t = {kind, cx*32, cy*32, r or 0}
  if extra then for k, v in pairs(extra) do t[k] = v end end
  return t
end

-- the houses share a floor plan. who lives there:
local function home(title, wall, kind, who)
  local rows = {
    "###w####",
    "#......#",
    "#......#",
    "#......#",
    "###d####",
  }
  if wall == "wood" then for i = 1, #rows do rows[i] = rows[i]:gsub("#", "=") end end
  return room(title, "plank", wall, rows, { P("bed", 1.8, 1.8, 18), P("wardrobe", 6.2, 1.6, 14), P("stool", 5.6, 3.4, 6),
       P("walllantern", 2.75, 1.1), P("walllantern", 4.3, 1.1), P("walllantern", 6.9, 3.0), P(kind, 3.5, 1.7, 30, who) })
end
-- four houses of the King's family
local function house(n)
  local id = "house"..n
  local r = ROYALS[id]
  return home("House of "..(r.name:match("%S+ (.*)") or r.name), "wall", "royal"..n,
    {talk="royal", who=id, name=r.name, female=r.female})
end
-- and four of ordinary families
local FOLK = {
  {"Cooper House",   "Aldous Cooper"},
  {"Miller House",   "Beatrice Miller", female=true},
  {"Thatcher House", "Simon Thatcher"},
  {"Weaver House",   "Rosamund Weaver", female=true},
}
local function cottage(n)
  local f = FOLK[n]
  return home(f[1], "wood", "folk"..n, {talk="folk", who="folk"..n, name=f[2], female=f.female})
end

W.rooms = {
  smithy = room("Dwarf Smithy", "flag", "wall", {
    "##s#s##r##",
    "#........#",
    "#........#",
    "r........r",
    "#........#",
    "####d#####",
  }, { P("dwarf", 4.5, 1.6, 0, {talk="shop"}), P("counter", 4.5, 2.4, 18),
       P("forge", 1.8, 1.8, 18), P("anvil", 2.2, 3.4, 8), P("elixirs", 7.8, 1.8, 16),
       P("barrel", 8.4, 4.4, 9), P("walllantern", 6.3, 1.1), P("walllantern", 8.9, 3.6) }),
  tavern = room("Tavern", "plank", "wood", {
    "==w==s==w==",
    "=.........=",
    "=.........=",
    "w.........w",
    "=.........=",
    "=.........=",
    "====d======",
  }, { P("barkeep", 5.5, 1.6, 0, {talk="barkeep"}), P("counter", 5.5, 2.4, 18),
       P("barrel", 1.5, 1.5, 9), P("barrel", 2.3, 1.5, 9), P("table", 2.6, 4.2, 13),
       P("stool", 1.7, 4.4, 6), P("table", 8.0, 4.4, 13), P("stool", 8.9, 4.4, 6),
       P("fireplace", 9.3, 1.6, 14), P("walllantern", 3.7, 1.1), P("walllantern", 7.3, 1.1), P("walllantern", 1.1, 3.0),
       P("bard", 8.3, 2.3, 11, {talk="bard"}) }),
  house1 = house(1), house2 = house(2), house3 = house(3), house4 = house(4),
  house5 = cottage(1), house6 = cottage(2), house7 = cottage(3), house8 = cottage(4),
  -- Morvane's shop: shelves of jars, and something on the boil
  curios = room("Item Shop", "flag", "wall", {
    "#s#s#w#s#s#",
    "#.........#",
    "s.........s",
    "#.........#",
    "s.........s",
    "#####d#####",
  }, { P("wizard", 5.5, 1.6, 0, {talk="wizard"}), P("counter", 5.5, 2.4, 18),
       P("cauldron", 2.0, 2.2, 14), P("elixirs", 9.0, 1.8, 16), P("candles", 1.6, 4.4, 6),
       P("candles", 9.4, 4.4, 6), P("crate", 9.3, 3.2, 10), P("walllantern", 4.0, 1.1), P("walllantern", 7.0, 1.1) }),
  barracks = room("Knights Barracks", "flag", "wall", {
    "##f##r##f##",
    "#.........#",
    "#.........#",
    "r.........r",
    "#.........#",
    "#####d#####",
  }, { P("bed", 1.8, 1.8, 18), P("bed", 9.2, 1.8, 18), P("table", 5.5, 2.4, 13),
       P("knight", 3.4, 3.2, 9, {post="waiting", name="Sir Aldric"}), P("walllantern", 4.0, 1.1), P("walllantern", 7.0, 1.1) }),
  ork = room("Ork Hideout", "plank", "wood", {
    "===r===",
    "=.....=",
    "=.....=",
    "=.....=",
    "===d===",
  }, { P("ork", 3.5, 1.6, 9, {talk="ork"}), P("barrel", 1.5, 1.5, 9), P("crate", 5.4, 1.6, 12),
       P("crate", 5.5, 2.8, 12), P("walllantern", 1.1, 2.6), P("walllantern", 5.9, 2.6) }),
  -- your own house: the bed is for resting
  myhouse = room("Your House", "plank", "wall", {
    "###w##w###",
    "#........#",
    "#........#",
    "#........#",
    "####d#####",
  }, { P("bed", 1.8, 1.8, 18, {talk="mybed"}), P("fireplace", 3.7, 1.5, 14), P("table", 5.8, 1.8, 13),
       P("stool", 5.8, 2.7, 6), P("wardrobe", 8.4, 1.6, 14), P("walllantern", 5.0, 1.1), P("walllantern", 8.9, 3.0) }),
  -- throne room from your sketch: throne above wide stairs, the King's room
  -- to the left and the cell to the right
  palace = room("King's Palace", "flag", "wall", {
    "########pf#fp########",
    "#######.......#######",
    "##pf###.......#######",
    "#....#p.......p######",
    "#....##.......#######",
    "#....#f.......f######",
    "#....##.......###...#",
    "#....#p.......p##...#",
    "#...................#",
    "#....##.......###...#",
    "#######.......#######",
    "##########d##########",
  }, { P("throne_king", 10.5, 1.7, 52, {talk="king", name=ROYALS.king.name}), P("candles", 8.4, 2.3, 6), P("candles", 12.6, 2.3, 6),
       P("candles", 8.4, 4.8, 6), P("candles", 12.6, 4.8, 6), P("candles", 8.4, 8.8, 6),
       P("candles", 12.6, 8.8, 6), P("chest", 7.7, 1.5, 10), P("chest", 13.3, 1.5, 10),
       P("chest", 7.6, 2.9, 10), P("knight", 8.6, 6.2, 9, {post="intro", name="Sir Leofric"}),
       P("knight", 12.4, 6.2, 9, {post="after", name="Sir Tristram"}),
       -- the King's room
       P("kingbed", 3.0, 4.15, 26), P("grandwardrobe", 1.65, 6.7, 16), P("candles", 4.6, 6.0, 6),
       P("walllantern", 1.1, 8.0), P("walllantern", 7.1, 3.0), P("walllantern", 13.9, 3.0),
       P("walllantern", 7.1, 10.5), P("walllantern", 13.9, 10.5), P("walllantern", 19.9, 8.5) },
     { {"stair", 224, 96, 224, 96}, {"carpet", 320, 64, 64, 288} }),
}
return W
