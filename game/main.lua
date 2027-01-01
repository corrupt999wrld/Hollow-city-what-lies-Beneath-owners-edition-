require("textfix") -- must come first: fixes wrapped text on the 3DS
local C = require("content")
local A = require("art")
local g = love.graphics
local Wd = require("world")
local V = require("view")
local X = require("fx")
local LINES = require("lines")
local TOWN = require("townlines")
local B = require("battle")
local S = require("sprites")
local Chest = require("chest")
local Voice = require("voice")
local Icons = require("icons")
local ROYALS = require("royals")
local NEW = require("newlines")
local King = require("king")
local Jail = require("jail")
local Loot = require("loot")
local Q = require("quests")
local Dg = require("dungeon")
local Mate = require("buddy")
local Bard = require("bard")
local Wares = require("wares")
local Save = require("savefile")
local Ask = require("asklines")
local Weather = require("weather")

local function weapon(id, name, power, sta, r, gr, b, bow)
  C.items[id] = {name=name, type="weapon", power=power, sta=sta, blade={r, gr, b}, bow=bow}
end
weapon("sword1", "Steel Sword", 5, 3, 0.75, 0.78, 0.83)
weapon("sword2", "Bronze Sword", 8, 4, 0.72, 0.45, 0.2)
weapon("goldsword", "Gold Sword", 15, 2, 0.95, 0.76, 0.2)
C.items.sword1.look, C.items.sword2.look, C.items.goldsword.look = "steel", "bronze", "gold"
weapon("crossbow", "Crossbow", 15, 0, 0.45, 0.28, 0.14, true)
-- the King's rewards
weapon("royaldagger", "Royal Dagger", 5, 3, 0.95, 0.76, 0.2)
weapon("royalblade", "Royal Blade", 12, 8, 0.72, 0.78, 0.95)
C.items.royaldagger.look, C.items.royalblade.look = "dagger", "royal"
for id, v in pairs(Loot.items) do
  C.items[id] = {name=v.name, type="loot", look=id, value=v.value, from=v.from}
end
C.items.leather = {name="Leather Armor", type="armor", def=5}
C.items.steelarmor = {name="Steel Armor", type="armor", def=10}
local MAXDEF = 10 -- every 2 DEF takes 1 off each blow that lands on you
for id, it in pairs(Wares.items) do C.items[id] = it end
C.items.arrows = {name="Arrow"}
C.items.parrows = {name="Poison Arrow"}
for i = 1, 10 do
  C.items["atk"..i] = {name="ATK Elixir +"..i, type="atk", n=i}
  C.items["sta"..i] = {name="Stamina Elixir +"..i, type="sta", n=i}
end
if C.items.potion.name == "[POTION]" then C.items.potion.name = "Health Elixir" end
local FIST = {power=2, sta=0}
local stock = {{"sword1",10},{"sword2",40},{"goldsword",150},{"crossbow",60},{"arrows",4},{"parrows",8},
  {"leather",25},{"steelarmor",120},{"potion",8},{"atk1",10},{"atk3",30},{"atk5",50},{"atk10",100},
  {"sta1",6},{"sta3",18},{"sta5",30},{"sta10",60}}

local T, COLS, ROWS, MAX = 32, 23, 15, 20
local Pace = require("pace")       -- frame timing
local START = {400, 852, -math.pi/2}
local state, sel, msg, pop = "title", 1, "", false
local p, map, floor, foe, talk, quitArmed
local place = "city"          -- "city", "dungeon" or a room in world.lua
local hx, hy, ang, back = START[1], START[2], START[3], "walk"
local beggars = {}
local D = {chests={}, t=0, heard={}} -- dungeon chests, the open-chest scene, smith talk
local pal, trail, asker = nil, {}, nil -- the peasant following you
local crime, arrest = nil, nil          -- you have been caught; the knight who did it
local jail = nil                        -- in the cell: {t = seconds left, open = door swung}
local wanted = nil                      -- crimes not yet answered for
local biteIn = 10                       -- seconds until a vampire may bite
local giver, doorId                     -- who is offering quests; which way you went down
local regen, foeIn, alert, last, stepT, eye, clock = 0, 0, 0, 0, 0, 0, 0

-- SOUND -----------------------------------------------------------
local snd, tune, playing, later = {}, nil, nil, {}
local function play(k) if snd[k] then snd[k]:stop(); snd[k]:play() end end
local function playIn(k, sec) later[#later+1] = {k=k, t=sec} end

local function loadSound()
  for _, k in ipairs({"step","gulp","heal","stam","dooropen","doorshut","fire","xload","xshot","hurt","alert","spider_hit","spider_die","goblin_hit","goblin_die","vampire_hit","vampire_die","chest","coins","dodge","poof","munch"}) do
    local ok, a = pcall(love.audio.newSource, k..".wav", "static")
    if ok then snd[k] = a end
  end
  if snd.fire then snd.fire:setLooping(true) end
  Voice.load()
  Weather.load()
end

-- only the music you can hear is loaded: each streaming song holds its file
-- open for as long as it exists, so the last one is let go first
local function dropMusic()
  if tune then
    tune:stop()
    if tune.release then tune:release() end
    tune = nil
  end
  playing = nil
end
local function startMusic(name)
  dropMusic()
  playing = name
  local ok, a = pcall(love.audio.newSource, name..".wav", "stream")
  if ok then a:setLooping(true); a:play(); tune = a end
end

local function updateSound(dt)
  local want = "city"
  if state == "title" then want = "theme"
  elseif place == "smithy" then want = "dwarf"
  elseif place == "palace" then want = "palace"
  elseif place == "curios" then want = "wizard"
  elseif place == "tavern" then want = Bard.now and "bard"..Bard.now or "tavern" end
  -- a song you paid for lasts until you leave; the bard strums along to it
  if place ~= "tavern" then Bard.now = nil end
  S.tempo = Bard.now and Bard.songs[Bard.now].bpm or 112
  if state == "encounter" then want = floor == 1 and "spider" or "battle"
  elseif state == "battle" or (state == "bag" and back == "battle") then
    want = foe.kind == "spider" and "spider" or "battle"
  end
  if want ~= playing then
    startMusic(want)
    if want == "theme" then A.t = 0 end
  end
  for i = #later, 1, -1 do
    later[i].t = later[i].t - dt
    if later[i].t <= 0 then play(later[i].k); table.remove(later, i) end
  end
  -- a campfire is only played from close by: it starts within three tiles and
  -- stops past four, so the rest of the time it is switched off altogether
  if snd.fire then
    local far -- distance to the nearest fire, squared
    if state ~= "title" then
      if place == "city" then
        local q = Wd.props[1]
        far = (hx-q[2])^2 + (hy-q[3])^2
        for i = 1, #Wd.camps do
          local c = Wd.camps[i]
          far = math.min(far, (hx-c[1])^2 + (hy-c[2])^2)
        end
      elseif place == "tavern" then far = (hx-9.3*32)^2 + (hy-1.6*32)^2 end
    end
    local on = snd.fire:isPlaying()
    local reach = on and 128 or 96
    if far and far < reach*reach then
      if not on then snd.fire:play() end
      -- after play(): the 3DS starts every sound at full volume
      snd.fire:setVolume(math.max(0.12, 1 - math.sqrt(far)/128))
    elseif on then snd.fire:stop() end
  end
  -- rain and thunder: full in the street, muffled indoors, silent underground
  Weather.sound((state == "title" or place == "dungeon") and 0 or place == "city" and 1 or 0.3)
end

-- PLAYER ----------------------------------------------------------
-- tavern drinks: drunk = seconds you stagger, quick = seconds you walk faster
for id, d in pairs({beer={"Beer", drunk=20}, mead={"Mead", drunk=30}, coffee={"Coffee", quick=60},
  ale={"Ale", drunk=20}, wine={"Wine", drunk=30}, cider={"Cider", drunk=20}}) do
  C.items[id] = {name=d[1], type="drink", cup=id, drunk=d.drunk, quick=d.quick}
end
local tavern = {{"beer",1},{"mead",2},{"coffee",3},{"ale",1},{"wine",5},{"cider",2}}
local QUICK = 1.5 -- how much faster coffee makes you
local RUN = 1.7   -- and holding D-pad Up to run

-- a level every 15 XP; stamina starts at 10 and grows by 5 a level
local XPLV = 15
local function defense()
  local a = p.armor and C.items[p.armor]
  return a and math.min(MAXDEF, a.def or 0) or 0
end
local function levelFor(xp) return 1 + math.floor(xp / XPLV) end
local function maxSta() return 10 + 5*(p.lvl - 1) end

local function newPlayer()
  p = {hp=30, max=30, sta=10, boost=0, gold=10, lvl=1, xp=0, inv={"potion"}, arrows=0, parrows=0, nuggets=0, hot={}, q={}, kills={}, met={},
    quests={}, stolen={}, house=false, drunk=0, quick=0}
end

-- only plain things go in the file, so it can always be read back
local PLAIN = {table=true, string=true, number=true, boolean=true}
local function ser(v)
  if type(v) == "table" then
    local s = {}
    for k, x in pairs(v) do
      if (type(k) == "string" or type(k) == "number") and PLAIN[type(x)] then
        local key = type(k) == "number" and "["..k.."]" or "["..string.format("%q", k).."]"
        s[#s+1] = key.."="..ser(x)..","
      end
    end
    return "{"..table.concat(s).."}"
  elseif type(v) == "string" then return string.format("%q", v)
  elseif type(v) == "number" and not (v > -math.huge and v < math.huge) then return "0" end
  return tostring(v)
end

-- empty the hold slot once none of that item are left
local function prune()
  local have = {}
  for _, v in ipairs(p.inv) do have[v] = true end
  for i = #p.hot, 1, -1 do if not have[p.hot[i]] then table.remove(p.hot, i) end end
end

-- a knight already on his way: which law, and was it royal blood
local function charge()
  if not wanted then return end
  for key, law in pairs(NEW.laws) do
    if law == wanted.law then return {law=key, royal=wanted.royal, who=wanted.who} end
  end
end

local function saveGame()
  p.charge, p.stamp = charge(), Save.stamp()
  local text = "return "..ser(p)
  local ok, why = Save.write(text)
  if not ok then dropMusic(); ok, why = Save.write(text) end -- once more, with the song shut
  if ok then return "Game saved." end
  if Save.spare(text) then return "Saved to a spare copy.\n"..why:sub(1, 90) end
  return "Save failed. Check the SD lock.\n"..why:sub(1, 90)
end

local function load_()
  local saved, ruined = Save.read()
  if not saved then return false, ruined end
  -- saves from older versions may lack newer things, and nothing of the wrong
  -- sort may get in: take those from a new player
  for k, v in pairs(p) do if type(saved[k]) ~= type(v) then saved[k] = v end end
  for k, want in pairs({weapon="string", armor="string", ammo="string", mate="table", charge="table",
      jail="number", wanted="number"}) do
    if type(saved[k]) ~= want then saved[k] = nil end
  end
  p = saved
  p.gold, p.nuggets = math.max(0, p.gold), math.max(0, p.nuggets)
  p.hp = math.max(1, math.min(p.max, p.hp))
  p.lvl = levelFor(p.xp)
  p.sta = math.max(0, math.min(p.sta, maxSta()))
  if p.ammo ~= "arrows" and p.ammo ~= "parrows" then p.ammo = nil end
  if p.jail then p.jail = math.max(0, math.min(Jail.TIME*10, p.jail)) end
  if p.mate and type(p.mate.name) ~= "string" then p.mate, p.follow = nil, false end
  if p.follow and not p.mate then p.mate = {name="Wat", female=false} end
  if p.mate then Mate.ready(p.mate, C.items) end
  -- and may hold items that no longer exist
  for _, t in ipairs({p.inv, p.hot}) do
    for i = #t, 1, -1 do if not C.items[t[i]] then table.remove(t, i) end end
  end
  if p.weapon and not C.items[p.weapon] then p.weapon = nil end
  if p.armor and not C.items[p.armor] then p.armor = nil end
  prune()
  return true
end

local function give(id)
  if #p.inv >= MAX then msg = "Backpack full." return false end
  table.insert(p.inv, id)
  msg = "Got "..C.items[id].name
  return true
end

-- use item at bag position i
local function use(i)
  local id = p.inv[i]
  if not id then return end
  local it = C.items[id]
  if it.type == "loot" then msg = it.name..": the Ork would buy this." return end
  if it.type == "weapon" or it.type == "armor" then
    local k = it.type
    if p[k] == id then p[k] = nil; msg = "Removed "..it.name
    else p[k] = id; msg = "Equipped "..it.name end
    if k == "armor" then msg = msg.."  (DEF "..defense()..")" end
    return
  end
  -- the sorcerer's wares that only work at the right moment
  local fighting = state == "battle" and not foe.won
  local no = it.type == "bomb" and not fighting and "Only good in a fight."
    or it.type == "cure" and not (fighting and foe.biter and foe.biter.hp > 0) and "You are not bleeding."
    or it.type == "oil" and p.lavender and "You already smell of lavender."
  if no then msg, D.note = no, no return end
  if fighting then foe.sure = nil end -- anything you use up spends the smoke
  msg = "Used "..it.name
  if it.type == "bomb" then
    Wares.throw(foe, id); X.slash(); playIn("poof", 0.3)
    msg = id == "stink" and "Stink Bomb! It chokes them." or "Smoke Bomb! Attack or Run is sure."
    table.remove(p.inv, i); prune()
    return true
  elseif it.type == "cure" then foe.biter = nil; msg = "Garlic Water stops the bleeding."
  elseif it.type == "oil" then p.lavender = true; msg = "Tarantulas will leave you be."
  elseif it.type == "food" then
    if it.hp then p.hp = math.min(p.max, p.hp + it.hp) else p.sta = math.min(maxSta(), p.sta + it.sta) end
    msg = "You eat the "..it.name..".  +"..(it.hp and it.hp.." health" or it.sta.." stamina")
  elseif it.quick then p.quick = it.quick; msg = "You drank the "..it.name..".\nYour legs feel quick!"
  elseif it.type == "drink" then p.drunk = math.min(60, (p.drunk or 0) + it.drunk); msg = "You drank the "..it.name
  elseif it.type == "heal" then p.hp = math.min(p.max, p.hp + it.power); playIn("heal", 0.5)
  elseif it.type == "sta" then p.sta = math.min(maxSta(), p.sta + 2 + it.n*2); playIn("stam", 0.5)
  else p.boost = math.max(p.boost, it.n) end
  if it.ware then D.note = msg end
  table.remove(p.inv, i)
  prune()
  X.drink(it); play(it.type == "food" and "munch" or "gulp")
  return true
end

local function find(id)
  for i, v in ipairs(p.inv) do if v == id then return i end end
end

-- XP from anywhere; true if it took you up a level
local function gainXP(n)
  p.xp = p.xp + n
  local lv = levelFor(p.xp)
  if lv <= p.lvl then return false end
  local gained = (lv - p.lvl)*5
  p.lvl = lv
  p.sta = math.min(maxSta(), p.sta + gained)
  return true
end

-- stolen goods in your bag: how many, and what the Ork will pay
local function goods()
  local n, v = 0, 0
  for _, id in ipairs(p.inv) do
    if C.items[id].type == "loot" then n, v = n + 1, v + C.items[id].value end
  end
  return n, v
end
local function dropGoods()
  for i = #p.inv, 1, -1 do if C.items[p.inv[i]].type == "loot" then table.remove(p.inv, i) end end
  prune()
end

-- PLACES ----------------------------------------------------------
local function room() return Wd.rooms[place] end

-- everyday names from medieval times
local MEN = {"Wat", "Piers", "Hob", "Giles", "Odo", "Perkin", "Jankin", "Hamo", "Rafe", "Gilbert"}
local WOMEN = {"Agnes", "Maud", "Alys", "Cecily", "Margery", "Isabel", "Edith", "Matilda", "Joan", "Emmot"}

local function spawnBeggars()
  beggars = {}
  local used = {}
  if p and p.follow and p.mate then used[p.mate.name] = true end
  local function freshName(list)
    local n = list[math.random(#list)]
    while used[n] do n = list[math.random(#list)] end
    used[n] = true
    return n
  end
  local tries = 0
  while #beggars < 6 and tries < 300 do
    tries = tries + 1
    local r = Wd.roads[({1, 2, 1, 2, 7})[math.random(5)]]
    local x = r[1] + math.random(4, r[3] - 4)
    local y = r[2] + math.random(4, r[4] - 4)
    local okay = y < 690 and y > 300
    for _, b in ipairs(beggars) do
      if math.abs(b[2]-x) + math.abs(b[3]-y) < 80 then okay = false end
    end
    if okay then
      local female = #beggars % 2 == 1
      beggars[#beggars+1] = {female and "peasant_f" or "peasant", x, y,
        female=female, name=freshName(female and WOMEN or MEN)}
    end
  end
  for i, q in ipairs(Wd.campfolk) do -- the ones at the camps carry no bowls
    local female = i % 2 == 0
    beggars[#beggars+1] = {female and "follower_f" or "follower", q[1], q[2],
      female=female, name=freshName(female and WOMEN or MEN), camp=true}
  end
end

local function toCity(x, y, a)
  place, hx, hy, ang, state = "city", x, y, a, "walk"
end

local function doorCell()
  for y, r in ipairs(room().map) do
    for x = 1, #r do if r[x] == "d" then return (x-0.5)*T, (y-0.5)*T end end
  end
end

-- a fresh maze (dungeon.lua), with its chests and where you start
local function genFloor()
  local chests
  map, chests, hx, hy, ang = Dg.build(floor)
  D.chests, D.lured = chests, false
  D.floorT, D.skip = 0, nil -- the five minutes start again on every level
end

local function schedule() foeIn = math.random(25, 55) end -- seconds until a monster finds you

local Deep = {STUCK=300} -- seconds on one level before the way down is offered
function Deep.down() -- one level deeper, by the stairs or the pause menu
  floor = floor + 1
  genFloor(); schedule()
  msg = Dg.name(floor)..(floor == Dg.MAX and "\nThe deepest level." or "")
  local need = B.DEEP.need[floor] -- a warning, if your weapon is not up to it
  if need and (p.weapon and C.items[p.weapon] or FIST).power < need then
    msg = Dg.name(floor).."\nWeak weapon: bring "..B.DEEP.bring[need].."!"
  end
end
function Deep.can() return D.skip and place == "dungeon" and floor < Dg.MAX end

local function enter(z)
  if z.id == "myhouse" and not p.house then
    msg = "Locked. The King sells it for "..Q.HOUSE.." gold coins."
    return
  end
  play("dooropen"); playIn("doorshut", 0.9)
  if z.kind == "crypt" then
    doorId, place, floor, state, msg = z.id, "dungeon", 1, "walk", ""
    genFloor(); schedule()
  else
    place, state, msg = z.id, "walk", ""
    local x, y = doorCell()
    hx, hy, ang = x, y - T, -math.pi/2
    Loot.enter()
  end
end

local function leave()
  local id = place
  if place == "dungeon" then
    id = doorId or "dungeon" -- back out the way you came
    Dg.forget()
    p.stolen = {} -- gone long enough for things to be replaced
    p.lavender = nil -- the oil has worn off
  end
  for _, z in ipairs(Wd.zones) do
    if z.id == id then
      play("dooropen"); playIn("doorshut", 0.9)
      toCity(Wd.doorPoint(z))
      msg = ""
      return
    end
  end
end

-- everything standing in the current place
local function people()
  if place == "city" then return Wd.people end
  if place == "dungeon" then return {} end
  local out = {}
  for _, o in ipairs(room().props) do
    if o.talk or o.post then out[#out+1] = o end
  end
  return out
end

local function solidAt(list, x, y)
  for i = 1, #list do
    local o = list[i]
    local r = o.solid or o[4] or 18 -- people
    if r > 0 and (o[2]-x)^2 + (o[3]-y)^2 < (r+6)^2 then return true end
  end
end

local function blocked(x, y)
  if place == "palace" and Jail.blocks(x, y) then return true end
  for dx = -8, 8, 16 do
    for dy = -8, 8, 16 do
      local a, b = x + dx, y + dy
      if place == "city" then
        if a < 0 or b < 0 or a > Wd.W or b > Wd.H then return true end
        for _, z in ipairs(Wd.zones) do
          if a > z.x and a < z.x+z.w and b > z.y and b < z.y+z.h then return true end
        end
      else
        local m = place == "dungeon" and map or room().map
        local row = m[math.floor(b/T)+1] -- off the map counts as wall
        local cell = row and row[math.floor(a/T)+1]
        if not (cell == "." or cell == "C" or cell == ">") then return true end
      end
    end
  end
  -- props and people (only blocks moving closer, so nobody gets stuck)
  local lists = place == "city" and {Wd.props, Wd.people} or place == "dungeon" and {D.chests} or {room().props}
  for _, list in ipairs(lists) do
    if solidAt(list, x, y) and not solidAt(list, hx, hy) then return true end
  end
end

-- can a peasant be nudged to this spot?
local function roomFor(x, y)
  if x < 8 or y < 8 or x > Wd.W-8 or y > Wd.H-8 then return false end
  for _, z in ipairs(Wd.zones) do
    if x > z.x-6 and x < z.x+z.w+6 and y > z.y-6 and y < z.y+z.h+6 then return false end
  end
  return not (solidAt(Wd.props, x, y) or solidAt(Wd.people, x, y))
end

-- walking into peasants shoves them aside instead of stopping you
local function shove(wx, wy) -- wx, wy: the way you are walking
  if place ~= "city" then return end
  for _, b in ipairs(beggars) do
    local dx, dy = b[2] - hx, b[3] - hy
    local d = math.sqrt(dx*dx + dy*dy)
    if d < 22 then
      if d < 0.1 then dx, dy, d = -wy, wx, 1 end
      local ux, uy = dx/d, dy/d
      local side = (wx*uy - wy*ux) >= 0 and 1 or -1 -- which side of your path they're on
      local ax, ay = ux - wy*side*1.3, uy + wx*side*1.3
      local an = math.sqrt(ax*ax + ay*ay)
      if an < 0.1 then ax, ay, an = ux, uy, 1 end
      local push = 22 - d + 1
      for _, w in ipairs({{ax/an, ay/an}, {ux, uy}, {-uy, ux}, {uy, -ux}}) do
        local x, y = b[2] + w[1]*push, b[3] + w[2]*push
        if roomFor(x, y) then b[2], b[3] = x, y break end
      end
    end
  end
end

-- what is A pointing at? returns label, kind, thing
local function near()
  local best, label, kind, thing = 1e9
  local function try(x, y, range, l, k, t)
    local d = math.sqrt((hx-x)^2 + (hy-y)^2)
    if d < range and d < best then best, label, kind, thing = d, l, k, t end
  end
  if place == "city" then
    for _, o in ipairs(Wd.people) do try(o[2], o[3], 46, o.name, "knight", o) end
    for _, o in ipairs(beggars) do try(o[2], o[3], 44, o.name, "beggar", o) end
    for _, z in ipairs(Wd.zones) do
      local x, y = Wd.doorPoint(z)
      try(x, y, 26, z.id == "myhouse" and p.house and "Your House" or z.name, "door", z)
    end
  elseif place == "dungeon" then
    for _, o in ipairs(D.chests) do -- only when you are looking at it
      local d = math.sqrt((hx-o[2])^2 + (hy-o[3])^2)
      if not (o.opened and #o.loot.items == 0) and ((o[2]-hx)*math.cos(ang) + (o[3]-hy)*math.sin(ang)) > d*0.6 then
        try(o[2], o[3], 44, "Chest", "chest", o)
      end
    end
  else
    for _, o in ipairs(people()) do
      if o.talk then
        local who = o.name or ({shop="Dwarf Smith", barkeep="Tavern Keeper", bard="Bard", ork="Ork", wizard="Morvane", mybed="Your Bed"})[o.talk]
        try(o[2], o[3], 66, who, o.talk, o)
      else try(o[2], o[3], o.post == "jailer" and 66 or 46, o.name, "knight", o) end
    end
    local x, y = doorCell()
    try(x, y, 40, "Door", "exit")
    for _, o in ipairs(room().props) do
      if o.loot and not p.stolen[o.key] then -- looking at it beats the door beside it
        local dx, dy = o[2] - hx, o[3] - hy
        local d = math.sqrt(dx*dx + dy*dy)
        if d < 46 and d - 20 < best and dx*math.cos(ang) + dy*math.sin(ang) > d*0.6 then
          best, label, kind, thing = d - 20, C.items[o.loot].name, "loot", o
        end
      end
    end
  end
  if p.follow and pal and pal.place == place then -- turn to face them and press A
    local dx, dy = pal.x - hx, pal.y - hy
    local d = math.sqrt(dx*dx + dy*dy)
    if d > 4 and d < 80 and (dx*math.cos(ang) + dy*math.sin(ang))/d > 0.8 and d + 12 < best then
      best, label, kind, thing = d + 12, p.mate.name, "buddy", pal
    end
  end
  return label, kind, thing
end

-- BATTLE ----------------------------------------------------------
local openBag
local function fight()
  foe = B.spawn(floor, TOWN.monsters, NEW.vamp, p.lavender)
  local first, n = foe.list[1].name, #foe.list
  msg = n > 1 and (({"", "Two", "Three", "Four"})[n].." monsters attack!\nLeft/Right: pick target") or ("A "..first.." attacks!")
  state, sel = "battle", 1
  schedule()
end

local function reload()
  local w = p.weapon and C.items[p.weapon]
  if not (w and w.bow) then msg = "No crossbow equipped." return end
  local want = (p.ammo == "arrows" or p.arrows == 0) and "parrows" or "arrows"
  if p[want] == 0 then msg = p.ammo and "Loaded." or "No arrows. Buy from the dwarves." return end
  if p.ammo then p[p.ammo] = p[p.ammo] + 1 end
  p[want], p.ammo = p[want] - 1, want
  play("xload")
  msg = C.items[want].name.." loaded."
end

local function attack()
  local w = p.weapon and C.items[p.weapon] or FIST
  if p.sta < w.sta then msg = "Too tired! Unequip to punch, drink a stamina elixir or wait." return false end
  if w.bow then
    local a = p.ammo
    if not a then msg = "Press X to reload." return false end
    p.ammo = nil; X.slash(); play("xshot")
    return a
  end
  p.sta = p.sta - w.sta
  X.slash()
  return true
end

local function reward(m) -- a dead monster drops a little XP and gold
  local xp = math.random(1, 3) + math.floor(m.lv/3)
  local gold = math.random(1, 3) + math.floor(m.lv/4)
  p.gold = p.gold + gold
  if gainXP(xp) then foe.levelled = true end
  foe.xp, foe.gold = foe.xp + xp, foe.gold + gold
  play(m.kind.."_die")
  for _, n in ipairs(C.npcs) do
    if p.q[n.id] == "active" then p.kills[n.id] = (p.kills[n.id] or 0) + 1 end
  end
  Q.kill(p, m.kind)
end

local function mend() if p.mate then p.mate.hp = Mate.HP end end

local function victory()
  foe.won, foe.bubble, p.boost = true, nil, 0
  msg = "Victory! +"..foe.xp.." XP\n+"..foe.gold.." gold coins"
  if foe.levelled then msg = msg.."\nLEVEL UP! You are LV "..p.lvl end
end

-- struck = the monster you just hit
local function enemyTurn(struck)
  local total, act, bit = 0, nil, false
  local mate, share = p.follow and p.mate, 0 -- your follower takes half of each blow
  local block = math.floor(defense()/2)
  local stunned = foe.stun -- a smoke bomb: they miss this turn
  foe.stun = nil
  local venom, reek = false, false
  for _, m in ipairs(foe.list) do
    if m.hp > 0 and m.poison and m.poison > 0 then
      m.poison, venom = m.poison - 1, true
      if B.damage(m, 3) then reward(m) end
    end
    if m.hp > 0 and m.stink and m.stink > 0 then
      m.stink, reek = m.stink - 1, true
      if B.damage(m, Wares.STINK) then reward(m) end
    end
    if m.hp > 0 and not stunned then
      m.lunge = 0.4
      local vamp = m.kind == "vampire"
      if vamp and biteIn <= 0 and not (foe.biter and foe.biter.hp > 0) then
        -- the bite: it holds on until that vampire dies
        foe.biter, biteIn, bit = m, 45, true
        act = NEW.vamp.bite[math.random(#NEW.vamp.bite)]
      else
        local hit = m.atk + (vamp and math.random(0, 2) or math.random(-1, 1))
        local blow = math.max(1, hit - block) -- a blow always stings a little
        local half = mate and Mate.share(mate, blow, share) or 0
        share, total = share + half, total + blow - half
        if vamp and not act then act = NEW.vamp.claws[math.random(#NEW.vamp.claws)] end
      end
    end
  end
  if venom then msg = msg.."\nPoison deals 3" end
  if reek then msg = msg..(venom and ", stink " or "\nStink deals ")..Wares.STINK end
  if not B.alive(foe) then return victory() end
  local bleed = foe.biter and foe.biter.hp > 0 and 2 or 0
  total = total + bleed
  p.hp = p.hp - total
  if total > 0 then playIn("hurt", 0.25) end
  local line = act and (act.." -"..total.." HP") or ("They hit you for "..total)
  if share > 0 then line = line..", "..mate.name.." for "..share end
  if bit then line = line..", bleeding" elseif bleed > 0 then line = line.." (bite 2)" end
  if stunned then line = bleed > 0 and "They reel. You bleed for "..bleed or "They reel in the smoke!" end
  msg = msg.."\n"..line
  if share > 0 then
    mate.hp = mate.hp - share
    if Mate.sip(mate, C.items) then msg = msg.."\n"..mate.name.." drinks an elixir!"; playIn("heal", 0.5)
    elseif mate.hp == 0 then msg = msg.."\n"..mate.name.." is down!" end
  end
  B.speak(foe)
  if struck then B.yelp(foe, struck) end
  B.target(foe)
  if p.hp <= 0 then
    p.hp, p.boost, p.gold = p.max, 0, math.floor(p.gold / 2)
    mend()
    p.stolen, p.lavender = {}, nil
    toCity(START[1], START[2], START[3])
    msg = "You fell... half your gold coins are lost."
  end
end

local function strike(m, dmg, who, power)
  local weak
  dmg, weak = B.hide(dmg, power, foe.floor)
  msg = who.." hit for "..dmg..(weak and ", weak weapon" or "")
  if B.damage(m, dmg) then
    reward(m)
    msg = msg..". "..m.name.." dies!"
  else play(m.kind.."_hit") end
  if not B.alive(foe) then return victory() end
  B.target(foe)
  enemyTurn(m)
end

local function battle(choice)
  if foe.won then return end
  local m = B.target(foe)
  local sure = foe.sure -- through the smoke you cannot miss
  if choice == "Attack" then
    local w = p.weapon and C.items[p.weapon] or FIST
    local used = attack()
    if not used then return end
    foe.sure = nil
    if not sure and math.random() < B.DODGE_CHANCE then
      B.dodge(m); play("dodge")
      msg = m.name.." dodges!"
      return enemyTurn()
    end
    if used == "parrows" then m.poison = 3 end
    strike(m, p.lvl + w.power + p.boost + math.random(0, 2), "You", w.power)
  elseif choice == "Buddy Atk" then -- your peasant stabs; costs you no stamina
    if p.mate.hp < 1 then msg = p.mate.name.." is too hurt to fight." return end
    foe.buddy, foe.sure = 0.45, nil
    local power = Mate.power(p.mate, C.items)
    strike(m, power + p.lvl + math.random(0, 2), p.mate.name, power)
  elseif choice == "Item" then
    openBag()
  elseif sure or math.random() < 0.6 then
    state, msg, p.boost = "walk", sure and "You slip away in the smoke." or "You escaped.", 0
    foe.sure = nil
  else
    msg = "Couldn't escape!"
    enemyTurn()
  end
end

-- TALKING ---------------------------------------------------------
local VOICE_OF = {barkeep="tavern", peasant="man", peasantf="woman"}
-- their welcome first, unless you have written your own first line
local function welcomed(lines, hello)
  local out = {}
  for i, line in ipairs(lines) do out[i] = line end
  if not out[1] or out[1]:sub(1,1) == "[" then out[1] = hello end
  return out
end

local function say(name, face, lines, done, voice)
  voice = voice or VOICE_OF[face] or face
  talk = {name=name, face=face, voice=voice, lines=lines, i=1, done=done, speech=Voice.new(lines[1], voice)}
  state, msg = "talk", ""
end

local function dwarfTalk(dt) -- speaks each new thing once per visit
  local line = D.ask or D.sale or (sel == 1 and TOWN.sell) or TOWN.dwarf[1]
  if not D.speech or D.speech.text ~= line then
    D.speech = Voice.new(line, "dwarf")
    if D.heard[line] then Voice.skip(D.speech) end
    D.heard[line] = true
  end
  Voice.update(D.speech, dt)
end

-- one random line, never the same one twice in a row
local lastPick = {}
local function pick(list)
  local i = math.random(#list)
  if i == lastPick[list] then i = i % #list + 1 end
  lastPick[list] = i
  return {list[i]}
end

-- what knights chat about once you have met them
local CHATTER = {}
for _, t in ipairs({NEW.knight, LINES.intro, LINES.after}) do
  for _, l in ipairs(t) do CHATTER[#CHATTER+1] = l end
end

local function speak(n, knight) -- quest knights from content.lua
  local q, lines, done = n.quest, n.intro, nil
  if q and p.q[n.id] == "active" then
    if (p.kills[n.id] or 0) >= q.kills then
      lines = n.complete
      done = function()
        if give(q.reward) then p.q[n.id] = "done"; p.gold = p.gold + q.gold end
      end
    else lines = n.waiting end
  elseif p.met[n.id] then
    lines = n.after
  else
    done = function()
      if n.gift and not give(n.gift) then return end
      p.met[n.id] = true
      if q then p.q[n.id] = "active"; msg = "New quest: "..q.name end
    end
  end
  if lines == n.after and lines[1]:sub(1,1) == "[" then lines = pick(CHATTER) end
  for k, v in pairs(LINES) do
    if lines == n[k] and lines[1]:sub(1,1) == "[" then lines = v break end
  end
  say(knight.name, "knight", lines, done)
end

local function openChest(c)
  local found = {}
  if not c.opened then
    c.loot = Chest.roll(floor, C.loot)
    c.opened, c[1] = true, "chest_open"
    p.nuggets = p.nuggets + c.loot.nuggets
    found[1] = {name="+"..c.loot.nuggets.." gold nugget"..(c.loot.nuggets > 1 and "s" or "")}
  end
  local left = c.loot.items
  for i = #left, 1, -1 do
    local id = left[i]
    if give(id) then
      found[#found+1] = {name=C.items[id].name, item=C.items[id]}
      table.remove(left, i)
    end
  end
  msg = #left > 0 and "Backpack full. It stays in the chest." or ""
  if #found == 0 then return end
  D.found, D.t, state = found, 0, "chest"
  play("chest")
end
-- QUESTS. the Ork and the King offer jobs from a list
local function openGiver(who)
  state, sel, msg, giver = "give", 1, "", who
end

local function giverList()
  local out = Q.open(p, giver)
  if giver == "ork" then
    local n, v = goods()
    if n > 0 then out[#out+1] = {sell=true, n=n, v=v} end
  elseif not p.house then out[#out+1] = {house=true} end
  out[#out+1] = {leave=true}
  return out
end

-- your own line for this moment, if you have written one
local function remark(q, which)
  local line = Q.line(q, which)
  if not line then return end
  local who, kept = q.giver, msg
  say(who == "king" and ROYALS.king.name or "Ork", who, {line}, function() openGiver(who); msg = kept end)
end

local function takeQuest(q)
  local s = p.quests[q.id]
  if not s then
    p.quests[q.id] = {n=0}
    if q.steal then p.stolen = {} end -- everything is back on its stand
    msg = "New quest: "..q.name
    remark(q, "give")
  elseif Q.ready(p, q, C.items) then
    if q.item and #p.inv >= MAX then msg = "Make room in your backpack first." return end
    if q.steal then table.remove(p.inv, Q.carried(p, q.steal, C.items)); prune() end
    if q.nuggets then p.nuggets = p.nuggets + q.nuggets end
    if q.xp then gainXP(q.xp) end
    if q.item then give(q.item) end
    s.done, sel = true, 1
    msg = "Quest done! "..Q.reward(q)
    play("coins")
    remark(q, "done")
  elseif q.goal then msg = "Not yet: "..s.n.." of "..q.goal
  else msg = "You have nothing from there yet." end
end

local function giverPick()
  local e = giverList()[sel]
  if not e or e.leave then state, sel, msg = "walk", 1, ""
  elseif e.sell then
    dropGoods()
    p.gold = p.gold + e.v
    msg, sel = "Sold for "..e.v.." gold coins.", 1
    play("coins")
  elseif e.house then
    if p.gold < Q.HOUSE then msg = "The house costs "..Q.HOUSE.." gold coins."
    else
      p.gold, p.house = p.gold - Q.HOUSE, true
      msg, sel = "The house is yours!", 1
      play("coins")
    end
  else takeQuest(e) end
end

local commit -- the law, further down

local function interact(kind, thing)
  if kind == "door" then enter(thing)
  elseif kind == "chest" then openChest(thing)
  elseif kind == "exit" then leave()
  elseif kind == "knight" then
    if thing.post == "jailer" then say(thing.name, "knight", {jail and NEW.jailed or NEW.jailer})
    elseif thing.quest and C.npcs[thing.quest] then speak(C.npcs[thing.quest], thing)
    else
      local key = "met "..thing.name
      if p.met[key] then say(thing.name, "knight", pick(CHATTER))
      else
        p.met[key] = true
        say(thing.name, "knight", LINES[thing.post or "after"])
      end
    end
  elseif kind == "beggar" then
    local face = thing.female and "peasantf" or "peasant"
    asker = thing
    if not p.follow and math.random() < 0.5 then -- test quest
      say(thing.name, face, pick(TOWN.follow), function() state, sel = "follow", 1 end)
    else
      say(thing.name, face, pick(TOWN.beg), function() state, sel = "beg", 1 end)
    end
  elseif kind == "buddy" then
    say(p.mate.name, p.mate.female and "peasantf" or "peasant", pick(TOWN.need), function() state, sel = "need", 1 end)
  elseif kind == "shop" then
    state, sel, msg, D.sale, D.ask = "shop", 2, "", nil, nil -- row 1 sells nuggets
    D.speech, D.heard = nil, {}
  elseif kind == "barkeep" then -- his welcome, then what is new
    D.ask = nil
    local lines = {}
    for i, l in ipairs(TOWN.barkeep) do lines[i] = l end
    lines[#lines+1] = NEW.drinks
    say("Tavern Keeper", "barkeep", lines, function() state, sel = "tavern", 1 end)
  elseif kind == "wizard" then -- a different ware to tell you about each visit
    state, sel, msg, D.ask = "wizard", 1, "", nil
    D.speech = Voice.new(Wares.greeting(NEW.wizard.greet), "wizard")
  elseif kind == "bard" then
    D.hello = pick(Bard.greet)
    say("Bard", "bard", D.hello, function() state, sel = "bard", 1 end)
  elseif kind == "ork" then say("Ork", "ork", welcomed(TOWN.ork, NEW.welcome.ork), function() openGiver("ork") end)
  elseif kind == "king" then say(ROYALS.king.name, "king", welcomed(ROYALS.king.lines, NEW.welcome.king), function() openGiver("king") end)
  elseif kind == "mybed" then
    p.hp, p.sta, p.drunk = p.max, maxSta(), 0
    mend()
    msg = "You sleep in your own bed.\nYou feel rested."
  elseif kind == "loot" then -- theft: fine if nobody is looking
    if #p.inv >= MAX then msg = "Backpack full." return end
    local seen = Loot.watched()
    give(thing.loot)
    p.stolen[thing.key] = true
    play("coins")
    if seen then commit(NEW.laws.theft)
    else msg = "Nobody saw you take the\n"..C.items[thing.loot].name.."." end
  elseif kind == "royal" then
    local r = ROYALS[thing.who]
    local lines = r.lines
    if not lines or lines[1]:sub(1,1) == "[" then lines = pick(NEW.home) end -- yours win, if written
    say(r.name, "royal"..thing.who:sub(-1), lines, nil, r.female and "lady" or "royal")
  elseif kind == "folk" then
    say(thing.name, thing.who, pick(NEW.home), nil, thing.female and "woman" or "man")
  end
end

-- THE LAW ---------------------------------------------------------
-- is there open floor here? (for the knight who comes to arrest you)
local function open(x, y)
  if place == "city" then return roomFor(x, y) end
  local m = place == "dungeon" and map or room().map
  local row = m[math.floor(y/T)+1]
  return row and row[math.floor(x/T)+1] == "."
end

-- every knight who can see what you just did
local function witnesses()
  local out = {}
  if place == "dungeon" then return out end
  for _, o in ipairs(place == "city" and Wd.people or room().props) do
    if (o.post or o.quest) and (o[2]-hx)^2 + (o[3]-hy)^2 < 170^2 then out[#out+1] = o end
  end
  return out
end

-- off to the cell in the palace
local function goJail(seconds)
  place, state, arrest = "palace", "walk", nil
  jail, p.jail = {t=seconds}, seconds
  hx, hy, ang = Jail.CELL[1], Jail.CELL[2], Jail.CELL[3]
  play("doorshut")
end

local function release()
  jail, p.jail = nil, nil
  hx, hy, ang = Jail.OUT[1], Jail.OUT[2], Jail.OUT[3]
  msg = "You are free to go."
  play("dooropen"); playIn("doorshut", 0.9)
end

-- the worst thing you have done is what the knight talks about
local RANK = {[NEW.laws.peace]=1, [NEW.laws.theft]=2, [NEW.laws.assault]=3, [NEW.laws.knight]=4}
local GUARDS = {"Sir Roland", "Sir Gareth", "Sir Bertram", "Sir Godwin", "Sir Hamond", "Sir Oswin"}
local MOST = 10 -- the longest spree that counts: five minutes in the cell

-- a knight comes a few seconds after your last crime. keep at it and they
-- add up: each one is another fine and another stretch in the cell
commit = function(law, royal, knight)
  if not wanted then
    wanted = {n=0, t=0, law=law}
    playIn("alert", 0.25)
  end
  if wanted.n < MOST then wanted.n, wanted.t = wanted.n + 1, 5 end
  if royal then wanted.royal = true end
  if knight then wanted.who = knight.name end
  if RANK[law] > RANK[wanted.law] then wanted.law = law end
  p.wanted = wanted.n
  msg = wanted.n == 1 and "A knight is coming!" or ("Crimes: "..wanted.n..". A knight is coming!")
end

-- he has caught up with you: he says his piece, you pay, and you sit in the cell
local function nab()
  local n, law = wanted.n, wanted.law
  local who = wanted.who or GUARDS[math.random(#GUARDS)]
  arrest = nil
  for _, try in ipairs({{0.4, 62}, {-0.4, 62}, {0.7, 46}, {-0.7, 46}, {0, 40}}) do
    local x, y = hx + math.cos(ang + try[1])*try[2], hy + math.sin(ang + try[1])*try[2]
    if open(x, y) then arrest = {x, y, "knight", who} break end
  end
  local lines = {pick(law.lines)[1]}
  if wanted.royal then lines[#lines+1] = pick(NEW.royalblood)[1] end
  local fine = law.fine*n
  lines[#lines+1] = (n == 1 and ("The charge is "..law.name..".")
    or ("The charges: "..law.name.." and "..(n-1).." more.")).." The fine is "..fine.." gold coins."
  if goods() > 0 then lines[#lines+1] = NEW.confiscate end
  if p.gold < fine then lines[#lines+1] = NEW.broke end
  lines[#lines+1] = pick(n >= 3 and NEW.spree or NEW.sentence)[1]
  crime = {t=0, who=who, lines=lines, done=function()
    local paid = math.min(p.gold, fine) -- never below nothing
    p.gold = p.gold - paid
    if paid > 0 then play("coins") end
    dropGoods()
    wanted, p.wanted = nil, nil
    goJail(Jail.TIME*n)
    msg = paid > 0 and "You paid "..paid.." gold coins." or "Your purse is empty."
  end}
  state, msg = "caught", ""
  playIn("alert", 0.25)
end

-- swinging a weapon near a knight breaks the King's Peace
local function disturbance()
  if not p.weapon or wanted then return end
  local seen = witnesses()
  if #seen == 0 then return end
  commit(NEW.laws.peace, false, seen[1])
end

-- is there a wall or building between you and that spot?
local function clear(x, y)
  for i = 1, 9 do
    local a, b = hx + (x-hx)*i/10, hy + (y-hy)*i/10
    if place == "city" then
      for _, z in ipairs(Wd.zones) do
        if a > z.x and a < z.x+z.w and b > z.y and b < z.y+z.h then return false end
      end
    else
      local row = room().map[math.floor(b/T)+1]
      if not row or row[math.floor(a/T)+1] ~= "." then return false end
    end
  end
  return true
end

-- who is right in front of you, close enough to hit (or to shoot)?
local function target()
  local best, found = 1e9
  local w = p.weapon and C.items[p.weapon]
  local bow = w and w.bow and place ~= "dungeon"
  local function try(x, y, reach, kind, thing)
    local dx, dy = x - hx, y - hy
    local d = math.sqrt(dx*dx + dy*dy)
    local aim, far = 0.8, false
    if bow and d >= reach then reach, aim, far = 190, 0.96, true end -- a long shot needs a true aim
    if d < reach and d < best and d > 1 and (dx*math.cos(ang) + dy*math.sin(ang))/d > aim
      and (not far or clear(x, y)) then
      best, found = d, {kind=kind, thing=thing}
    end
  end
  if place == "city" then
    for _, o in ipairs(Wd.people) do try(o[2], o[3], 52, "knight", o) end
    for _, o in ipairs(beggars) do try(o[2], o[3], 50, "peasant", o) end
  elseif place ~= "dungeon" then
    for _, o in ipairs(people()) do
      local kind = o.talk or "knight"
      local reach = (kind == "shop" or kind == "barkeep" or kind == "wizard") and 68 or (o[4] or 18) + 34
      if kind ~= "mybed" then try(o[2], o[3], reach, kind, o) end
    end
  end
  if p.follow and pal and pal.place == place then try(pal.x, pal.y, 50, "buddy", pal) end
  return found
end

local function assault(v)
  local o, kind = v.thing, v.kind
  local seen = witnesses()[1]
  play("hurt")
  if kind == "buddy" then
    local name, female = p.mate.name, p.mate.female
    for _, id in ipairs(Mate.pockets(p.mate)) do
      if #p.inv < MAX then p.inv[#p.inv+1] = id end
    end
    p.follow, pal, p.mate = false, nil, nil
    if place == "city" then -- back to being just another peasant
      beggars[#beggars+1] = {female and "peasant_f" or "peasant", o.x, o.y, female=female, name=name, hurt=0.8}
    end
    if place == "dungeon" then msg = name.." storms off and leaves you." return end
    commit(NEW.laws.assault, false, seen)
    return
  end
  o.hurt = 0.8
  if kind == "peasant" then -- knocked back
    local x, y = o[2] + math.cos(ang)*14, o[3] + math.sin(ang)*14
    if roomFor(x, y) then o[2], o[3] = x, y end
  end
  if kind == "knight" then commit(NEW.laws.knight, false, o)
  else commit(NEW.laws.assault, kind == "king" or kind == "royal", seen) end
end

-- X: punch, slash or shoot whoever is in front of you
local function strikeButton()
  if jail then msg = "You are in a cell. Behave." return end
  local w = p.weapon and C.items[p.weapon]
  if w and w.bow and not p.ammo then reload() return end
  local v = target()
  if v and (v.kind == "shop" or v.kind == "barkeep" or v.kind == "bard" or v.kind == "wizard") then msg = "You can't strike a seller." return end
  if not v and w and w.bow then reload() return end -- swap arrows, as before
  if not attack() then return end
  if v then assault(v) else disturbance() end
end

-- the struck one stops flinching
local function healBruises(dt)
  local function tick(o)
    if o.hurt then o.hurt = o.hurt - dt; if o.hurt <= 0 then o.hurt = nil end end
  end
  for _, o in ipairs(beggars) do tick(o) end
  for _, o in ipairs(Wd.people) do tick(o) end
  if place ~= "city" and place ~= "dungeon" then
    for _, o in ipairs(room().props) do tick(o) end
  end
end

-- MENUS -----------------------------------------------------------
local function options()
  local o = {}
  if state == "title" then o = {"New Game", "Continue"}
  elseif state == "pause" then
    o = {"Resume", "Leave", "Save", "Quests"}
    if Deep.can() then o[5] = "Next Dungeon" end
  elseif state == "bard" then o = {"Request a song  1 gold coin", "Hear a story  free", "Leave"}
  elseif state == "songs" or state == "tales" then
    for i, song in ipairs(Bard.songs) do
      o[#o+1] = song.name..((state == "songs" and Bard.now == i) and "  (playing)" or "")
    end
    o[#o+1] = "Back"
  elseif state == "give" then
    for _, e in ipairs(giverList()) do
      o[#o+1] = e.leave and "Leave" or e.sell and ("Sell loot: "..e.v.." gold")
        or e.house and ("Buy a house  "..Q.HOUSE.."g") or Q.label(p, e, C.items)
    end
  elseif state == "battle" then
    o = p.follow and {"Attack", "Buddy Atk", "Item", "Run"} or {"Attack", "Item", "Run"}
  elseif state == "beg" then o = {"Give 1 gold coin", "Walk away"}
  elseif state == "follow" then o = {"Yes", "No"}
  elseif state == "need" then o = {"Yes", "Give weapon", "Give "..C.items[Mate.ELIXIR].name, "No"}
  elseif state == "arm" then
    for _, id in ipairs(D.blades) do o[#o+1] = C.items[id].name.."  ATK "..C.items[id].power end
    o[#o+1] = "Back"
  elseif state == "tavern" then
    for _, s in ipairs(tavern) do table.insert(o, C.items[s[1]].name.."  "..s[2]..(s[2] == 1 and " gold coin" or " gold coins")) end
    table.insert(o, "Leave")
  elseif state == "wizard" then
    for _, s in ipairs(Wares.stock) do o[#o+1] = C.items[s[1]].name.."  "..s[2].."g" end
    o[#o+1] = "Leave"
  elseif state == "shop" then
    o = {"Sell nuggets ("..p.nuggets..")"}
    for _, s in ipairs(stock) do table.insert(o, C.items[s[1]].name.."  "..s[2].."g") end
  end
  return o
end

-- the health bars and quick slots make way for the talk box
local HUD = {walk=true, battle=true, encounter=true, caught=true, chest=true}

local function row(i)
  if state == "title" then return 60, 56 + (i-1)*42, 200, 34 end
  if state == "pause" then
    if Deep.can() then return 60, 24 + (i-1)*32, 200, 28 end -- five buttons sit closer
    return 60, 30 + (i-1)*40, 200, 32
  end
  if state == "battle" then -- wide rows, the icon sits in front (message box above)
    if p.follow then return 14, 61 + (i-1)*18, 292, 16 end
    return 14, 62 + (i-1)*25, 292, 20
  end
  local first = math.max(1, sel - 3)
  if i < first or i > first + 3 then return end
  return 80, 56 + (i-first)*22, 224, 20
end

-- handing things to your follower
local function giveElixir()
  local m, i = p.mate, find(Mate.ELIXIR)
  if m.elixirs >= Mate.CARRY then msg = m.name.." can't carry more."
  elseif not i then msg = "You have no "..C.items[Mate.ELIXIR].name.."."
  else
    table.remove(p.inv, i); prune()
    m.elixirs = m.elixirs + 1
    if Mate.sip(m, C.items) then msg = m.name.." drinks it at once."; playIn("heal", 0.3)
    else msg = m.name.." keeps it for later." end
  end
end

local function giveBlade(id)
  if id then
    local m = p.mate
    table.remove(p.inv, find(id))
    if m.weapon then p.inv[#p.inv+1] = m.weapon end
    m.weapon = id
    if p.weapon == id and not find(id) then p.weapon = nil end
    prune()
    msg = m.name.." takes the "..C.items[id].name.."."
  else msg = "" end
  state, sel = "need", 2
end

-- send them home, taking back what is yours. false = no room for it
local function dismiss()
  local back = Mate.pockets(p.mate)
  if #p.inv + #back > MAX then return false end
  for _, id in ipairs(back) do p.inv[#p.inv+1] = id end
  p.follow, pal = false, nil
  p.mate = nil
  return true
end

local function choose()
  if state == "title" then
    newPlayer()
    pal, crime, arrest, jail, wanted, doorId = nil, nil, nil, nil, nil, nil
    biteIn = 10
    Dg.forget()
    King.reset()
    if sel == 2 then
      local ok, ruined = load_()
      if not ok then msg = ruined and "The save file is damaged." or "No save found." return end
    end
    spawnBeggars()
    toCity(START[1], START[2], START[3])
    msg = ""
    if p.jail then goJail(p.jail) end -- saved while locked up
    if p.wanted then -- a knight was on his way when you saved
      local c = p.charge or {}
      wanted = {n=math.max(1, math.min(MOST, p.wanted)), t=5, law=NEW.laws[c.law] or NEW.laws.assault,
        royal=c.royal, who=c.who}
    end
  elseif state == "pause" then
    local sure = D.leaving
    D.leaving = nil
    if sel == 1 then state, msg = "walk", ""
    elseif sel == 2 then
      if sure then
        state, sel, msg, pop = "title", 1, "", false
        Bard.now = nil
      else D.leaving, msg = true, "Press Leave again for the title screen.\nUnsaved progress is lost." end
    elseif sel == 3 then msg = saveGame()
    elseif sel == 5 then state, sel = "walk", 1; Deep.down()
    else state, msg = "journal", "" end
  elseif state == "give" then giverPick()
  elseif state == "shop" and sel == 1 then -- 5 nuggets = 1 gold coin
    local coins = math.floor(p.nuggets/5)
    D.speech, D.ask = nil, nil
    if coins < 1 then D.sale, msg = TOWN.nonuggets, "You need 5 nuggets."
    else
      p.nuggets, p.gold = p.nuggets - coins*5, p.gold + coins
      D.sale, msg = pick(TOWN.sold)[1], "Sold "..(coins*5).." nuggets for "..coins.." gold."
      play("coins")
    end
    D.heard[D.sale] = nil
  elseif state == "shop" then
    local s = stock[sel-1]
    D.sale, D.ask = nil, nil
    if p.gold < s[2] then msg = "Not enough gold."
    elseif s[1] == "arrows" or s[1] == "parrows" then
      p[s[1]], p.gold = p[s[1]] + 1, p.gold - s[2]
      msg = "Bought 1 "..C.items[s[1]].name
    elseif give(s[1]) then
      p.gold = p.gold - s[2]
      if s[1] == "crossbow" then msg = "Got Crossbow. Equip it, X loads." end
    end
  elseif state == "tavern" then
    local s = tavern[sel]
    if not s then state, sel, msg = "walk", 1, ""
    elseif p.gold < s[2] then msg = "Not enough gold."
    elseif give(s[1]) then p.gold, D.ask = p.gold - s[2], nil end
  elseif state == "wizard" then
    local s = Wares.stock[sel]
    if not s then state, sel, msg = "walk", 1, ""
    elseif p.gold < s[2] then msg = "Not enough gold."
    elseif give(s[1]) then
      p.gold = p.gold - s[2]
      play("coins")
      D.ask, D.speech = nil, Voice.new(pick(NEW.wizard.thanks)[1], "wizard")
    end
  elseif state == "bard" then
    if sel == 1 then -- sometimes he has a song in mind
      D.speech, sel = nil, 1
      if math.random() < 0.6 then
        local i = math.random(#Bard.songs)
        if i == Bard.now then i = i % #Bard.songs + 1 end
        sel, D.speech = i, Voice.new(Bard.songs[i].suggest, "bard")
      end
      state, msg = "songs", ""
    elseif sel == 2 then state, sel, msg = "tales", 1, ""
    else state, sel, msg = "walk", 1, "" end
  elseif state == "songs" then
    local song = Bard.songs[sel]
    if not song then state, sel, msg = "bard", 1, ""
    elseif Bard.now == sel then msg = "He is already playing that one."
    elseif p.gold < 1 then msg = "Not enough gold."
    else
      p.gold, Bard.now = p.gold - 1, sel
      play("coins")
      say("Bard", "bard", pick(Bard.thanks), function() msg = "Now playing:\n"..song.name end)
    end
  elseif state == "tales" then
    local song, i = Bard.songs[sel], sel
    if not song then state, sel, msg = "bard", 2, ""
    else say("Bard", "bard", song.story, function() state, sel = "tales", i end) end
  elseif state == "follow" then
    local face = asker.female and "peasantf" or "peasant"
    if sel == 1 then
      p.follow, trail, p.mate = true, {}, Mate.ready({name=asker.name, female=asker.female}, C.items)
      pal = {x=asker[2], y=asker[3], place=place, floor=floor}
      for i = #beggars, 1, -1 do if beggars[i] == asker then table.remove(beggars, i) end end
      say(asker.name, face, pick(TOWN.followyes))
    else
      say(asker.name, face, pick(TOWN.followno))
    end
  elseif state == "need" then
    local who, face = p.mate.name, p.mate.female and "peasantf" or "peasant"
    if sel == 1 then say(who, face, pick(TOWN.needyes))
    elseif sel == 2 then
      D.blades = Mate.better(p.mate, p.inv, C.items)
      if #D.blades == 0 then msg = "You have no better blade."
      else state, sel, msg = "arm", 1, "" end
    elseif sel == 3 then giveElixir()
    elseif dismiss() then say(who, face, pick(TOWN.needno))
    else msg = "Make room in your bag first.\n"..who.." is holding your things." end
  elseif state == "arm" then giveBlade(D.blades[sel])
  elseif state == "beg" then
    if sel == 2 then state, msg = "walk", ""
    elseif p.gold < 1 then state, msg = "walk", "You have no gold."
    else
      p.gold = p.gold - 1
      say(asker.name, asker.female and "peasantf" or "peasant", pick(TOWN.thanks))
    end
  elseif state == "battle" then battle(options()[sel]) end
end

openBag = function()
  if state == "battle" and foe.won then return end
  if state == "walk" or state == "battle" or state == "shop" or state == "tavern" or state == "wizard" then
    back, state, sel, msg, D.note = state, "bag", 1, "", nil
  end
end

-- use from bag or hold slot; costs a turn in battle
local function useItem(i, where)
  if where == "battle" and foe.won then return end
  local it = p.inv[i] and C.items[p.inv[i]]
  if use(i) and where == "battle" then
    state = "battle"; enemyTurn()
    -- a bomb: the monsters left standing have something to say about it
    if it.type == "bomb" and state == "battle" and not foe.won then B.react(foe, NEW.bombs[it.ware]) end
  end
end

local function equipped(id) return p.weapon == id or p.armor == id end

-- what you HOLD sits in your three hand slots, not in the bag as well
-- (kept in tables: Lua only allows so many local names in one file)
local Bag, Shop = {}, {}
function Bag.inHand(id) return p.hot[1] == id or p.hot[2] == id or p.hot[3] == id end
function Bag.count(id) -- how many of one thing you have
  local n = 0
  for _, v in ipairs(p.inv) do if v == id then n = n + 1 end end
  return n
end
function Bag.shown() -- the bag places of everything not in a hand slot
  local out = {}
  for i, id in ipairs(p.inv) do if not Bag.inHand(id) then out[#out+1] = i end end
  return out
end
-- the bag place under the cursor. 1 to MAX is the grid, above that the hands
function Bag.picked()
  if sel > MAX then
    local id = p.hot[sel-MAX]
    return id and find(id)
  end
  return Bag.shown()[sel]
end

-- ASKING IN A SHOP ------------------------------------------------
Shop.keeper = {shop="dwarf", tavern="tavern", wizard="wizard"}
-- what row i of a shop's list is selling, and its price
function Shop.ware(i)
  if state == "tavern" then
    local s = tavern[i]
    if s then return s[1], s[2] end
  elseif state == "wizard" then
    local s = Wares.stock[i]
    if s then return s[1], s[2] end
  elseif state == "shop" then
    if i == 1 then return "nugget", 1 end
    local s = stock[i-1]
    if s then return s[1], s[2] end
  end
end
function Shop.ask() -- Y: the shopkeeper tells you about what you point at
  local id, price = Shop.ware(sel)
  local line = id and Ask.line(id, Ask.facts(id, price, stock, QUICK))
  if not line then return end
  D.ask, D.sale, msg = line, nil, ""
  D.speech = Voice.new(line, Shop.keeper[state])
end

-- option buttons beside the selected bag slot
local function popup()
  local at = pop and Bag.picked()
  local id = at and p.inv[at]
  if not id then return end
  local t = C.items[id].type
  local main = t == "weapon" and (equipped(id) and "UNEQUIP" or "EQUIP")
    or t == "armor" and (equipped(id) and "TAKE OFF" or "WEAR") or t == "loot" and "LOOK" or "USE"
  if sel > MAX then return 50, math.min(22 + (sel-MAX-1)*44, 112), {main, "PUT AWAY", "DROP"} end
  local sx, sy = 50 + (sel-1)%5*44, 8 + math.floor((sel-1)/5)*44
  return sx < 180 and sx + 42 or sx - 76, math.min(sy, 130), {main, "HOLD", "DROP"}
end

local function bagAct(a)
  local at = Bag.picked()
  local id = at and p.inv[at]
  if a == "use" and id then
    local b = back
    pop = false
    if b == "battle" then state = "battle" end
    local t = C.items[id].type
    useItem(at, b)
    if b == "battle" and (t == "weapon" or t == "armor") then state = "bag" end
  elseif a == "hold" and id then
    local was = Bag.inHand(id)
    for i = #p.hot, 1, -1 do if p.hot[i] == id then table.remove(p.hot, i) end end
    if not was then table.insert(p.hot, 1, id); p.hot[4] = nil end
    pop, msg = false, (was and "Put away: " or "Held: ")..C.items[id].name
    D.note = msg
  elseif a == "drop" and id then
    table.remove(p.inv, at)
    prune()
    if not find(id) then
      if p.weapon == id then p.weapon = nil end
      if p.armor == id then p.armor = nil end
      if C.items[id].bow and p.ammo then p[p.ammo], p.ammo = p[p.ammo] + 1, nil end -- keep the arrow
    end
    pop, msg = false, "Dropped "..C.items[id].name
  elseif a == "close" then state, sel, msg, pop = back, 1, "", false end
end

-- LOOP ------------------------------------------------------------
function love.load()
  math.randomseed(os.time())
  -- soft-edged lines cost four times the corners of plain ones on the 3DS
  pcall(love.graphics.setLineStyle, "rough")
  Weather.start()
  newPlayer()
  spawnBeggars()
  loadSound()
end

-- FOLLOWER: the peasant walks in your footsteps
local function updateFollower(dt)
  if not p.follow then pal = nil return end
  if jail then -- they wait outside the bars
    pal, trail = {x=Jail.WAIT[1], y=Jail.WAIT[2], place=place, floor=floor}, {}
    return
  end
  local far = pal and (pal.x-hx)^2 + (pal.y-hy)^2 > 220^2
  if not pal or far or pal.place ~= place or pal.floor ~= floor then
    -- new area: stand just behind you
    local x, y = hx - math.cos(ang)*30, hy - math.sin(ang)*30
    if blocked(x, y) then x, y = hx, hy end
    pal, trail = {x=x, y=y, place=place, floor=floor}, {}
  end
  local last = trail[#trail]
  if not last or (last[1]-hx)^2 + (last[2]-hy)^2 > 64 then trail[#trail+1] = {hx, hy} end
  local d = math.sqrt((pal.x-hx)^2 + (pal.y-hy)^2)
  if d <= 40 then trail = {{hx, hy}} end
  if d <= 52 then return end
  local step = 95*dt*math.max(1, D.pace or 1)
  while step > 0 and trail[1] do
    local dx, dy = trail[1][1] - pal.x, trail[1][2] - pal.y
    local n = math.sqrt(dx*dx + dy*dy)
    if n <= step then
      pal.x, pal.y, step = trail[1][1], trail[1][2], step - n
      table.remove(trail, 1)
    else
      pal.x, pal.y, step = pal.x + dx/n*step, pal.y + dy/n*step, 0
    end
  end
end

local function walk(dt)
  local pad = love.joystick.getJoysticks()[1]
  if not pad then return end
  local function held(b) return pad:isGamepadDown(b) and 1 or 0 end
  local run = held("dpup") == 1 and RUN or 1 -- on its own it also walks you forward
  local x, y = pad:getGamepadAxis("leftx"), -pad:getGamepadAxis("lefty") -- 3DS axis is flipped
  if x*x + y*y < 0.06 then
    x, y = held("dpright") - held("dpleft"), held("dpdown") - held("dpup")
  end
  local len = math.max(1, math.sqrt(x*x + y*y))
  local turn = held("rightshoulder") - held("leftshoulder")
  D.turn = turn ~= 0
  Pace.moving = D.turn
  ang = ang + turn*((p.drunk or 0) > 0 and 1.5 or 2.2)*dt
  local quick = ((p.quick or 0) > 0 and QUICK or 1)*run
  D.pace = quick -- your follower keeps up
  local c, sn, sp = math.cos(ang), math.sin(ang), ((p.drunk or 0) > 0 and 40 or 80)*quick*dt/len
  local mx, my = (-c*y - sn*x)*sp, (-sn*y + c*x)*sp
  local ox, oy = hx, hy
  local bits = math.max(1, math.ceil(math.sqrt(mx*mx + my*my)/7))
  for _ = 1, bits do
    if not blocked(hx + mx/bits, hy) then hx = hx + mx/bits end
    if not blocked(hx, hy + my/bits) then hy = hy + my/bits end
  end
  local wl = math.sqrt(mx*mx + my*my)
  if wl > 0.01 then shove(mx/wl, my/wl) end
  if math.abs(hx-ox) + math.abs(hy-oy) <= 0.3 then return end
  Pace.moving = true
  X.step(dt*math.min(2, quick))
  stepT = stepT - dt
  if stepT <= 0 then stepT = math.max(0.22, ((p.drunk or 0) > 0 and 0.7 or 0.42)/quick); play("step") end
  if place ~= "dungeon" then return end
  Dg.reveal(map, hx, hy)
  local cx, cy = math.floor(hx/T)+1, math.floor(hy/T)+1
  if map[cy] and map[cy][cx] == ">" then Deep.down() return end
  local lured = Chest.lure(D.chests, hx, hy) >= 2
  if lured and not D.lured then msg = "Monsters smell the treasure!" end
  D.lured = lured
end
function love.update(dt)
  D.turn, Pace.moving = false, false -- walking sets these
  Pace.wait() -- rest until the next frame is due
  local real = math.min(dt, 0.25) -- true seconds, even if the game is running slow
  dt = math.min(dt, 0.125)        -- so you still walk full speed in a heavy scene
  clock = clock + dt
  if state == "title" then A.update(dt) end
  X.update(dt)
  local resting = state == "title" or state == "pause" or state == "journal" or state == "alert"
  if state == "alert" then D.alertT = D.alertT + real end
  if p and place == "dungeon" and not resting and not D.skip and floor < Dg.MAX then
    D.floorT = (D.floorT or 0) + real
    if D.floorT >= Deep.STUCK and state == "walk" then
      D.skip, D.alertT = true, 0
      state, msg = "alert", ""
      play("alert")
    end
  end
  if not resting then
    Weather.update(real)
    local exposed = place == "city" and Weather.harsh()
    if exposed then p.sta = math.max(0, p.sta - Weather.chill(real)) end
    if exposed and Weather.felt() then
      regen = 0 -- out in a storm or the snow: once the cold bites there is no resting
    else
      regen = regen + dt
      if regen >= 5 then regen, p.sta = regen - 5, math.min(maxSta(), p.sta + 1) end
    end
  end
  -- out walking, a message stays a few seconds and then the controls come back
  if state == "walk" and msg ~= "" then
    if msg ~= D.msg then D.msg, D.msgT = msg, 6 end
    D.msgT = D.msgT - real
    if D.msgT <= 0 then msg, D.msg, quitArmed = "", nil, false end
  else D.msg = nil end
  if state == "talk" then Voice.update(talk.speech, real) end
  if state == "shop" then dwarfTalk(real) end
  if state == "chest" then D.t = D.t + dt end
  if state == "walk" then
    if place == "palace" then King.update(dt, hx, hy) else King.update(dt) end
  else King.halt() end
  if state == "walk" or state == "talk" or state == "caught" then healBruises(dt) end
  if jail and (state == "walk" or state == "talk" or state == "bag") and not jail.open then
    jail.t = math.max(0, jail.t - real)
    p.jail = jail.t
    if jail.t == 0 and state == "walk" then -- the knight unlocks the door
      jail.open = true
      play("dooropen")
      say("Sir Percival", "knight", pick(NEW.release), release)
    end
  end
  if state == "caught" then
    crime.t = crime.t + dt
    if crime.t >= 1 then say(crime.who, "knight", crime.lines, crime.done) end
  end
  if p and not resting then
    p.drunk, p.quick = math.max(0, (p.drunk or 0) - real), math.max(0, (p.quick or 0) - real)
  end
  if (state == "songs" or state == "wizard" or state == "tavern") and D.speech then Voice.update(D.speech, real) end
  -- the vampires' 45 second thirst runs while you fight them or walk their levels
  local fighting = state == "battle" or (state == "bag" and back == "battle")
  if (fighting and B.vampire(foe)) or (state == "walk" and place == "dungeon" and floor >= 3) then
    biteIn = math.max(0, biteIn - real)
  end
  if state == "walk" and place ~= "city" and place ~= "dungeon" then Loot.tick(real) end
  if state == "encounter" then
    alert = alert - dt
    if alert <= 0 then fight() end
  end
  if state == "battle" or (state == "bag" and back == "battle") then
    if B.update(foe, dt) and state == "battle" then state = "walk" end
  end
  updateSound(dt)
  if state == "walk" then walk(dt); updateFollower(dt) end
  if wanted and state == "walk" and not jail then -- the knight is on his way
    wanted.t = wanted.t - real
    if wanted.t <= 0 then nab() end
  end
  -- random encounter: counts down the whole time you are exploring a dungeon
  if state == "walk" and place == "dungeon" then
    local hoard = Chest.lure(D.chests, hx, hy) -- more chests close by, sooner fights
    foeIn = foeIn - real*(1 + 0.5*math.max(0, hoard - 1))
    if foeIn <= 0 and p.lavender and floor == 1 then -- only tarantulas live up here
      schedule(); msg = "A tarantula smells the lavender\nand scuttles away."
    elseif foeIn <= 0 then state, alert, msg = "encounter", 1, ""; play("alert") end
  end
  Pace.done()
end

function love.gamepadpressed(_, b)
  if state == "encounter" or state == "caught" then return end
  if b == "x" and state == "battle" then reload() return end
  if b == "start" then
    if state == "title" or quitArmed then love.event.quit()
    else quitArmed, msg = true, "START again to quit (unsaved is lost)" end
    return
  end
  quitArmed = false
  if b ~= "a" then D.leaving = nil end
  if b == "x" and state == "walk" then strikeButton() return end
  if state == "alert" then -- read it first, then A
    if (b == "a" or b == "b") and D.alertT > 0.6 then state = "walk" end
  elseif state == "chest" then
    if b == "a" or b == "b" then
      if D.t < 1.3 then D.t = 1.3 else state = "walk" end -- first press skips the animation
    end
  elseif state == "talk" then
    if b == "a" then
      if not Voice.done(talk.speech) then Voice.skip(talk.speech) return end
      talk.i = talk.i + 1
      if talk.i > #talk.lines then
        state = "walk"
        if talk.done then talk.done() end
      else talk.speech = Voice.new(talk.lines[talk.i], talk.voice) end
    end
  elseif state == "walk" then
    local _, kind, thing = near()
    if b == "back" then state, sel, msg, D.leaving = "pause", 1, "", nil
    elseif b == "y" then openBag()
    elseif b == "a" and kind then interact(kind, thing)
    elseif b == "a" and p.weapon then
      if jail then msg = "You are in a cell. Behave."
      elseif C.items[p.weapon].bow then msg = "Press X to load and shoot."
      elseif attack() then disturbance() end
    elseif b == "b" and jail then msg = "The cell is locked."
    elseif b == "b" and place ~= "city" then leave()
    end
  elseif state == "bag" then
    local d = ({dpleft=-1, dpright=1, dpup=-5, dpdown=5})[b]
    if d then
      if sel > MAX then -- in the hand slots, down the left side
        local n = sel - MAX
        if b == "dpup" then sel = MAX + (n - 2) % 3 + 1
        elseif b == "dpdown" then sel = MAX + n % 3 + 1
        else sel = (n-1)*5 + (b == "dpright" and 1 or 5) end
      elseif b == "dpleft" and (sel-1) % 5 == 0 then sel = MAX + math.min(3, math.floor((sel-1)/5) + 1)
      else sel = (sel - 1 + d) % MAX + 1 end
      pop, D.note = true, nil
    elseif b == "a" then bagAct("use")
    elseif b == "y" then bagAct("hold")
    elseif b == "x" then bagAct("drop")
    elseif b == "b" then bagAct("close") end
  elseif state == "journal" then
    if b == "a" or b == "b" then state, sel = "pause", 4 end
  else
    local n = #options()
    if state == "battle" and (b == "dpleft" or b == "dpright") then B.target(foe, b == "dpleft" and -1 or 1)
    elseif b == "dpup" then sel = (sel - 2) % n + 1
    elseif b == "dpdown" then sel = sel % n + 1
    elseif b == "a" then choose()
    elseif b == "y" and Shop.keeper[state] then Shop.ask()
    elseif b == "b" and state == "arm" then state, sel, msg = "need", 2, ""
    elseif b == "b" and state == "songs" then state, sel, msg = "bard", 1, ""
    elseif b == "b" and state == "tales" then state, sel, msg = "bard", 2, ""
    elseif b == "b" and state == "bard" then state, sel, msg = "walk", 1, ""
    elseif b == "b" and (state == "pause" or state == "shop" or state == "beg" or state == "follow" or state == "need" or state == "tavern" or state == "wizard" or state == "give") then state, sel, msg = "walk", 1, "" end
  end
end

local function hit(x, y, rx, ry, w, h) return rx and x >= rx and x < rx+w and y >= ry and y < ry+h end

function love.touchpressed(_, x, y)
  if state == "alert" then
    if D.alertT > 0.6 and hit(x, y, 40, 142, 240, 40) then state = "walk" end
    return
  end
  if state == "encounter" or state == "chest" or state == "caught" or state == "journal" then return end
  if state == "bag" then
    local px, py = popup()
    if px then
      for i, a in ipairs({"use", "hold", "drop"}) do
        if hit(x, y, px, py + (i-1)*24, 74, 22) then bagAct(a) return end
      end
    end
    pop = false
    for i = 1, MAX do
      if hit(x, y, 50 + (i-1)%5*44, 8 + math.floor((i-1)/5)*44, 42, 42) then sel, pop, D.note = i, true, nil end
    end
    for i = 1, 3 do
      if hit(x, y, 4, 22 + (i-1)*44, 42, 42) then sel, pop, D.note = MAX + i, true, nil end
    end
    if hit(x, y, 127, 206, 66, 26) then bagAct("close") end
    return
  end
  if state ~= "title" and state ~= "pause" then
    if state ~= "battle" and hit(x, y, 4, 4, 42, 42) then openBag() return end
    for i = 1, 3 do
      if p.hot[i] and HUD[state] and hit(x, y, 6 + (i-1)*44, 136, 42, 42) then
        local at = find(p.hot[i])
        if at then useItem(at, state) else msg = "None left." end
        return
      end
    end
  end
  if Shop.keeper[state] and Shop.ware(sel) and hit(x, y, 4, 58, 64, 34) then Shop.ask() return end
  for i = 1, #options() do
    local rx, ry, w, h = row(i)
    if hit(x, y, rx, ry, w, h) then sel = i; choose() return end
  end
end

-- DRAWING ---------------------------------------------------------
local function text(s, x, y, w, align) g.printf(s, x, y, w, align or "left") end
local function white() g.setColor(0.93, 0.9, 0.82) end

-- scene and sprites for the current place
-- the list and its small tables are kept and refilled: making hundreds of new
-- ones every frame gave the 3DS a lot of tidying up to do
local things = {list={}, slot=setmetatable({}, {__mode="k"})}
local function put(of, x, y, kind, name, hurt)
  local e = things.slot[of]
  if not e then e = {}; things.slot[of] = e end
  e[1], e[2], e[3], e[4], e[5] = x, y, kind, name, hurt
  things.list[#things.list+1] = e
end
local function scene()
  local list, sc = things.list, nil
  for i = #list, 1, -1 do list[i] = nil end
  if place == "city" then
    for _, o in ipairs(Wd.props) do put(o, o[2], o[3], o[1], o[5]) end
    for _, o in ipairs(Wd.people) do put(o, o[2], o[3], o[1], o.name, o.hurt) end
    for _, o in ipairs(beggars) do put(o, o[2], o[3], o[1], o.name, o.hurt) end
  elseif place == "dungeon" then
    sc = {map=map, height=32, cave=true, web=floor == 1, goblin=floor >= 2}
    for y, r in ipairs(map) do
      for x, cell in ipairs(r) do
        if cell == ">" then put(r, (x-0.5)*T, (y-0.5)*T, "stairsdown") end
      end
    end
    for _, o in ipairs(D.chests) do put(o, o[2], o[3], o[1]) end
  else
    local r = room()
    sc = {map=r.map, floor=r.floor, wall=r.wall, rects=r.rects,
      height=place == "palace" and 54 or place == "curios" and 46 or place == "tavern" and 38 or 34}
    for _, o in ipairs(r.props) do
      local kind = o[1]
      if o.loot and p.stolen[o.key] then kind = "stand" end -- taken
      put(o, o[2], o[3], kind, o.name, o.hurt)
    end
    if place == "palace" then Jail.posts(list, jail and jail.open) end
  end
  if arrest then list[#list+1] = arrest end
  if p.follow and pal and pal.place == place then
    local kind = p.mate.female and "follower_f" or "follower"
    list[#list+1] = {pal.x, pal.y, place == "dungeon" and kind.."_armed" or kind, p.mate.name}
  end
  return sc, list
end

local sc, list
local function drawWorld()
  if eye <= 0 then sc, list = scene() end -- the right eye reuses it
  local drunk = math.min(1, (p.drunk or 0)/4) -- fades out at the end
  -- a portrait is heavy to draw too, so people behind it get a smaller share
  local busy = state ~= "walk" and state ~= "caught" -- talk box, bag or menu open
  -- (drunk AND talking is the heaviest moment there is, so trim more then)
  -- (the drunk cap is set here, so the weather's share comes off it too)
  local budget = not busy and (drunk > 0 and 3000 or 4400) or drunk > 0 and 2000 or 3000
  local out = place == "city"
  Weather.busy(busy)
  if out then budget = budget - Weather.cost() end -- the rain has to be paid for
  V.snow = out and Weather.snow or 0
  V.clouds = out and Weather.clouds or nil
  V.ground = out and Weather.ground or nil
  V.turning = D.turn
  V.draw(sc, hx, hy, ang + drunk*0.06*math.sin(clock*1.4), list, eye, clock, drunk, budget)
end

local function held() return p.weapon and C.items[p.weapon] end
-- the newest held item you still have (and aren't already swinging)
local function offhand()
  for i = 1, 3 do
    local id, n = p.hot[i], 0
    for _, v in ipairs(p.inv) do if v == id then n = n + 1 end end
    if id and n > (p.weapon == id and 1 or 0) then return C.items[id] end
  end
end

-- title screen: a slow glide up the main road, drawn like the game itself
local function drawTitle()
  local list = {}
  for _, t in ipairs({Wd.props, Wd.people}) do
    for _, o in ipairs(t) do list[#list+1] = {o[2], o[3], o[1]} end
  end
  V.snow, V.clouds, V.ground = 0, nil, nil -- the title screen has a storm of its own
  V.turning = false
  V.draw(nil, 400, 510 + 170*math.cos(clock*0.08), -math.pi/2 + 0.1*math.sin(clock*0.13), list, eye, clock)
  A.title()
end

-- a guard's task from content.lua, for the notebook
local function knightTask()
  for _, n in ipairs(C.npcs) do
    if n.quest and p.q[n.id] == "active" then
      local who = n.name:sub(1, 1) == "[" and "Sir Roland" or n.name
      return {name=who, have=math.min(p.kills[n.id] or 0, n.quest.kills), goal=n.quest.kills}
    end
  end
end

-- what the list on screen says about the choice you are on
local function giverText()
  local e = giverList()[sel]
  if not e or e.leave then return "Leave." end
  if e.sell then return "Sell your "..e.n.." stolen goods for "..e.v.." gold coins." end
  if e.house then return "A house in the housing district: "..Q.HOUSE.." gold coins. You have "..p.gold.."." end
  local back = e.steal and " Bring one thing back here." or ""
  return e.task..". Reward: "..Q.reward(e).."."..back
end

local KEYS = {{"Circle Pad or D-Pad", "move"}, {"Hold D-Pad Up", "run"}, {"L / R", "turn"},
  {"A", "talk, enter, open, attack"}, {"X", "strike, or load and shoot"}, {"B", "leave, or go back"},
  {"Y", "your bag; in a shop, ask"}, {"SELECT", "this menu"}, {"START twice", "quit the game"}}
local function drawControls()
  g.setColor(0.08, 0.06, 0.08); g.rectangle("fill", 0, 0, 400, 240)
  A.frame(22, 8, 356, 224)
  g.setColor(1, 0.85, 0.3); text("CONTROLS", 22, 14, 356, "center")
  for i, k in ipairs(KEYS) do
    local y = 18 + i*17
    g.setColor(1, 0.85, 0.3); g.print(k[1], 40, y)
    white(); g.print(k[2], 196, y)
  end
  g.setColor(0.72, 0.68, 0.6)
  text("In a fight: D-Pad picks, Left and Right aim, X loads.", 30, 193, 340, "center")
  text("In your bag: A use, Y hold or put away, X drop.", 30, 209, 340, "center")
end

local function drawTop()
  if state == "title" then return drawTitle() end
  if state == "pause" then return drawControls() end
  if state == "journal" then return Q.book(p, knightTask(), C.items) end
  if state == "battle" or (state == "bag" and back == "battle") then
    B.draw(foe, eye)
    if p.follow then -- your peasant fights beside you, lunging when they strike
      local jab = math.sin(foe.buddy/0.45*math.pi)
      local stab = p.mate.female and S.follower_f_armed or S.follower_armed
      local tight = #foe.list == 4 -- with four of them they stand smaller, at the edge
      g.push(); g.translate((tight and 15 or 28) + jab*70 + eye*3, 204 - jab*14); g.scale(tight and 1.8 or 2.5, tight and 1.8 or 2.5); stab(clock); g.pop()
    end
    -- (not behind the open bag: nothing to see, and a full bag is heavy enough)
    if state == "battle" then X.hands(eye, held(), p.ammo, offhand(), #foe.list) end
    B.labels(foe)
    return
  end
  drawWorld()
  if place == "city" then Weather.draw(eye) end
  if state == "chest" then return Chest.scene(D.t, eye, D.found, X.icon) end
  if state == "caught" and crime.t > 0.25 then -- you were seen
    g.setColor(0.08, 0.02, 0.02); g.rectangle("fill", 176, 30, 48, 64)
    g.setColor(0.82, 0.08, 0.08); g.rectangle("fill", 180, 34, 40, 56)
    g.setColor(1, 1, 1); g.rectangle("fill", 196, 42, 8, 28); g.rectangle("fill", 196, 76, 8, 8)
  end
  if state == "encounter" then
    if alert < 0.5 and math.floor(alert*12) % 2 == 0 then
      g.setColor(0, 0, 0); g.rectangle("fill", 0, 0, 400, 240)
    else
      g.setColor(0.08, 0.02, 0.02); g.rectangle("fill", 176, 46, 48, 64)
      g.setColor(0.82, 0.08, 0.08); g.rectangle("fill", 180, 50, 40, 56)
      g.setColor(1, 1, 1); g.rectangle("fill", 196, 58, 8, 28); g.rectangle("fill", 196, 92, 8, 8)
    end
  end
  if state == "walk" or state == "bag" or state == "caught" then X.hands(eye, held(), p.ammo, offhand()) end
  if wanted and state == "walk" then -- wanted: a red mark, and how many crimes
    g.setColor(0.04, 0.02, 0.03, 0.8); g.rectangle("fill", 6, 6, 52, 30)
    g.setColor(0.82, 0.08, 0.08); g.rectangle("fill", 10, 9, 16, 24)
    g.setColor(1, 1, 1); g.rectangle("fill", 16, 12, 4, 11); g.rectangle("fill", 16, 26, 4, 4)
    g.print("x"..wanted.n, 32, 14)
  end
  if state == "walk" and place ~= "city" and place ~= "dungeon" then
    local _, kind = near()
    if kind == "loot" then Loot.eye(200, 26) end -- is anyone looking?
  end
  if place == "city" and state ~= "caught" then Weather.warn() end
end

local function shopIcon(id, x, y, on)
  if on then g.setColor(1, 0.85, 0.3) else g.setColor(0.55, 0.43, 0.14) end
  g.rectangle("fill", x - 1, y - 1, 22, 22)
  g.setColor(0.08, 0.06, 0.08); g.rectangle("fill", x, y, 20, 20)
  g.push(); g.translate(x + 10, y + 10); g.scale(0.56, 0.56)
  local it = C.items[id]
  if Wares.has(id) then Wares.icon(id, 0, 0) else X.icon(it, 0, 0) end
  g.pop()
end

-- a framed box for anything written on the bottom screen
local function textBox(s, x, y, w, h, dim)
  A.frame(x, y, w, h)
  if dim then g.setColor(0.72, 0.68, 0.6) else white() end
  text(s, x + 4, y + (h < 20 and 1 or h < 30 and 2 or 4), w - 8, "center")
end

-- the lower half while someone is talking or waiting for your answer
local function talkBox()
  if state == "talk" then
    X.talk(talk.name, Voice.shown(talk.speech), talk.face, Voice.beat(talk.speech), 124, 108)
    g.setColor(0.72, 0.68, 0.6); text("A: next", 90, 214, 216, "right")
  elseif state == "shop" then
    local s = D.speech
    X.talk("Dwarf Smith", s and Voice.shown(s) or "", "dwarf", s and Voice.beat(s), 148, 84)
  elseif state == "tavern" then
    local s = D.ask and D.speech
    X.talk("Tavern Keeper", s and Voice.shown(s) or NEW.drinks, "barkeep", s and Voice.beat(s), 148, 84)
  elseif state == "wizard" then
    local s = D.speech
    X.talk("Morvane", s and Voice.shown(s) or "", "wizard", s and Voice.beat(s), 148, 84)
  elseif state == "bard" then
    X.talk("Bard", D.hello[1], "bard", nil, 148, 84)
  elseif state == "songs" then
    local s = D.speech -- his suggestion, if he made one
    X.talk("Bard", s and Voice.shown(s) or "Now playing: "..(Bard.now and Bard.songs[Bard.now].name or "the usual tavern tune"),
      "bard", s and Voice.beat(s), 148, 84)
  elseif state == "tales" then
    X.talk("Bard", "Stories are free. Which one?", "bard", nil, 148, 84)
  elseif state == "give" then
    X.talk(giver == "king" and ROYALS.king.name or "Ork", giverText(), giver, nil, 148, 84)
  elseif state == "beg" or state == "follow" then -- what you are answering
    X.talk(talk.name, Voice.shown(talk.speech), talk.face, nil, 148, 84)
  elseif state == "need" or state == "arm" then -- how your follower is doing
    local m = p.mate
    X.talk(m.name, "Health: "..m.hp.."/"..Mate.HP.."\nBlade: "..(m.weapon and C.items[m.weapon].name or "a small knife")
      .."  (ATK "..Mate.power(m, C.items)..")\nElixirs: "..m.elixirs.." of "..Mate.CARRY, m.female and "peasantf" or "peasant", nil, 148, 84)
  end
end

local CHOICE = {beg=true, follow=true, need=true, arm=true, tavern=true, shop=true, give=true,
  bard=true, songs=true, tales=true, wizard=true}
local function heading()
  if state == "tavern" then return "For sale      Gold: "..p.gold end
  if state == "wizard" then return "Item Shop      Gold: "..p.gold end
  if state == "shop" then return "Gold: "..p.gold.."      Nuggets: "..p.nuggets end
  if state == "bard" then return "The Bard      Gold: "..p.gold end
  if state == "songs" then return "1 gold coin a song      Gold: "..p.gold end
  if state == "tales" then return "Stories" end
  if state == "beg" then return "Gold: "..p.gold end
  if state == "arm" then return "Which blade?" end
  if state == "need" then return "Your follower" end
  if state == "follow" then return "Your answer" end
  return "What will it be?"
end

-- the box while you walk: your active quests
local function questBox()
  local list = Q.active(p, knightTask(), C.items)
  A.frame(8, 76, 304, 58)
  if #list == 0 then
    g.setColor(0.72, 0.68, 0.6)
    text("No active quests.\nSELECT shows the controls.", 12, 92, 296, "center")
    return
  end
  local shown = #list > 4 and 3 or #list
  for i = 1, shown do
    local q, y = list[i], 66 + i*13
    white(); g.print(q[1], 18, y)
    if q[3] then g.setColor(0.55, 0.85, 0.45) else g.setColor(1, 0.85, 0.3) end
    text(q[2], 202, y, 100, "right")
  end
  if #list > shown then
    g.setColor(0.72, 0.68, 0.6); text("+"..(#list - shown).." more: SELECT, then Quests", 12, 118, 296, "center")
  end
end

local function drawWalkInfo()
  local label, kind = near()
  local title, warn
  if jail then title = label or "The Cell"
  elseif kind == "loot" then
    title = label
    warn = Loot.watched() and "They are watching you!" or "Nobody is looking."
  elseif place == "city" then title = label or "Streets"
  elseif place == "dungeon" then title = Dg.name(floor)
  else title = label or room().name end
  g.setColor(1, 0.85, 0.3); text(title, 46, 16, 180, "center")
  if p.lavender and (p.quick or 0) <= 0 then
    g.setColor(0.76, 0.6, 0.95); text("Lavender Oil on", 46, 34, 180, "center")
  end
  if (p.quick or 0) > 0 then -- the coffee is still working
    g.setColor(0.93, 0.72, 0.45); text("Quick legs "..math.ceil(p.quick).."s", 46, 34, 180, "center")
  end
  if msg ~= "" then textBox(msg, 8, 76, 304, 58)
  elseif warn then textBox(warn, 8, 76, 304, 58)
  else questBox() end
  local sc
  if place == "dungeon" then sc = {map=map, known=Dg.known, chests=D.chests}
  elseif place ~= "city" then sc = room() end
  V.minimap(sc, hx, hy, ang, 230, 6, pal)
end

local function drawBottom()
  if state == "bag" then
    A.leather()
    local marked = {}
    -- what you hold, down the left side
    g.setColor(1, 0.85, 0.3); text("HELD", 4, 6, 42, "center")
    for i = 1, 3 do
      local y = 22 + (i-1)*44
      A.frame(5, y+1, 40, 40)
      local id = p.hot[i]
      if id then
        X.icon(C.items[id], 25, y+21)
        if equipped(id) then
          marked[id] = true
          g.setColor(0.35, 0.23, 0.13, 0.6); g.rectangle("fill", 6, y+2, 38, 38)
          white(); g.print("E", 8, y+2)
        end
        local n = Bag.count(id)
        if n > 1 then white(); g.print("x"..n, 27, y+26) end
      end
      if sel == MAX + i then g.setColor(1, 0.85, 0.3); g.rectangle("line", 6, y+2, 38, 38) end
    end
    g.setColor(0.72, 0.68, 0.6); text(#p.inv.."/"..MAX, 4, 158, 42, "center")
    local places = Bag.shown()
    for i = 1, MAX do
      local x, y = 50 + (i-1)%5*44, 8 + math.floor((i-1)/5)*44
      A.frame(x+1, y+1, 40, 40)
      local id = places[i] and p.inv[places[i]]
      if id then
        X.icon(C.items[id], x+21, y+21)
        if equipped(id) and not marked[id] then
          marked[id] = true
          g.setColor(0.35, 0.23, 0.13, 0.6); g.rectangle("fill", x+2, y+2, 38, 38)
          white(); g.print("E", x+4, y+2)
        end
      end
      if i == sel then g.setColor(1, 0.85, 0.3); g.rectangle("line", x+2, y+2, 38, 38) end
    end
    A.frame(127, 209, 66, 21); white(); text("CLOSE (B)", 127, 213, 66, "center")
    local at = Bag.picked()
    textBox(D.note or at and C.items[p.inv[at]].name or msg, 30, 186, 260, 17)
    local px, py, btn = popup()
    if px then
      for i, label in ipairs(btn) do
        A.frame(px, py + (i-1)*24, 74, 20); white(); text(label, px, py + (i-1)*24 + 3, 74, "center")
      end
    end
    return
  end
  if state == "journal" then
    A.wood()
    textBox("Your notebook is on the top screen.\n\nB: back", 20, 86, 280, 52)
    return
  end
  if state == "alert" then
    A.wood()
    A.frame(22, 34, 276, 154)
    g.setColor(1, 0.85, 0.3); text("ALERT!", 22, 46, 276, "center")
    white()
    text("You have been down here for five minutes.\nThe NEXT DUNGEON button is now in the pause menu (SELECT).", 36, 72, 248, "center")
    A.frame(40, 142, 240, 40); g.setColor(1, 0.85, 0.3)
    text("Press A to continue exploring\n"..Dg.called(floor), 40, 148, 240, "center")
    return
  end
  local menu = state == "title" or state == "pause"
  if menu then A.wood()
  else g.setColor(0.1, 0.08, 0.1); g.rectangle("fill", 0, 0, 320, 240) end
  if CHOICE[state] then -- choice box
    A.frame(72, 36, 240, 106); g.setColor(1, 0.85, 0.3)
    text(heading(), 72, 40, 240, "center")
  end
  if Shop.keeper[state] and Shop.ware(sel) then
    A.frame(4, 58, 64, 34); g.setColor(1, 0.85, 0.3); text("ASK (Y)", 4, 68, 64, "center")
  end
  for i, o in ipairs(options()) do
    local x, y, w, h = row(i)
    if x then
      if state == "battle" then -- icon tile, then the button
        if i == sel then g.setColor(1, 0.85, 0.3) else g.setColor(0.55, 0.43, 0.14) end
        g.rectangle("fill", x - 1, y - 1, h + 2, h + 2)
        g.setColor(0.08, 0.06, 0.08); g.rectangle("fill", x, y, h, h)
        Icons.draw(o, x + h/2, y + h/2)
        x, w = x + h + 5, w - h - 5
      else
        local id = Shop.ware(i)
        if id then
          shopIcon(id, x, y, i == sel)
          x, w = x + 25, w - 25
        end
      end
      A.frame(x, y, w, h)
      if i == sel then
        if state == "battle" then g.setColor(0.36, 0.08, 0.08); g.rectangle("fill", x+2, y+2, w-4, h-4) end
        g.setColor(1, 0.85, 0.3)
      else white() end
      text(o, x, y + h/2 - 7, w, "center")
      if o == "Buddy Atk" then text(p.mate.hp < 1 and "DOWN" or "HP "..p.mate.hp.."/"..Mate.HP, x, y + h/2 - 7, w - 8, "right") end
    end
  end
  if not menu and state ~= "battle" then A.backpack() end
  if HUD[state] then
    for i = 1, 3 do
      local x = 6 + (i-1)*44
      A.frame(x+1, 137, 40, 40)
      if p.hot[i] then
        X.icon(C.items[p.hot[i]], x+21, 157)
        local n = Bag.count(p.hot[i])
        if n > 1 then white(); g.print("x"..n, x+23, 163) end
      end
    end
    A.bars(p.hp, p.max, p.sta, maxSta())
    A.frame(208, 150, 106, 87)
    white()
    for k, line in ipairs({"LV "..p.lvl, "XP: "..(p.xp % XPLV).."/"..XPLV, "Gold: "..p.gold, "Nuggets: "..p.nuggets, "Arrows: "..p.arrows, "Poison: "..p.parrows}) do
      g.print(line, 214, 140 + k*14)
    end
    g.setColor(0.62, 0.82, 0.95); text("DEF "..defense(), 208, 154, 100, "right")
  end
  talkBox()
  if state == "walk" then drawWalkInfo()
  elseif state == "chest" then textBox(msg ~= "" and msg or "A: close", 8, 82, 304, 50)
  elseif state == "battle" then
    local lines = {}
    for l in (msg.."\n"):gmatch("(.-)\n") do lines[#lines+1] = l end
    local gap = math.min(14, math.floor(52 / math.max(1, #lines - 1))) -- keep clear of the buttons
    A.frame(8, 3, 304, 55); white()
    for i, l in ipairs(lines) do
      local y, wide = 3 + (i-1)*gap, g.getFont():getWidth(l)
      if wide > 292 then -- squeeze it, so it never wraps onto the next line
        g.push(); g.translate(14, y); g.scale(292/wide, 1); g.print(l, 0, 0); g.pop()
      else text(l, 14, y, 292) end
    end
  elseif msg ~= "" then
    if menu and #msg > 70 then textBox(msg, 12, 188, 296, 46) -- room for a long reason
    elseif menu and msg:find("\n") then textBox(msg, 20, 192, 280, 36)
    elseif menu then textBox(msg, 20, 196, 280, 24)
    else textBox(msg, 52, 4, 258, 28) end
  end
end

function love.draw(screen)
  -- 3D slider all the way down: the right eye is never seen, so don't draw it
  local flat = g.getDepth and g.getDepth() == 0
  if flat and screen == "right" then return end
  eye = screen == "left" and (flat and 0 or -1) or screen == "right" and 1 or 0
  if screen == "bottom" then drawBottom() else drawTop() end
  g.setColor(1, 1, 1)
end
