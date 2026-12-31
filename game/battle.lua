-- monsters in a fight: spawning, levels, drawing, speech bubbles, deaths
local Art = require("monsterart")
local Lite = require("monsterlite")
local Voice = require("voice")
local Wares = require("wares")
local g = love.graphics
local B = {}
local DIE = 1.1 -- seconds the death animation lasts
local DODGE = 0.5 -- and a sidestep
local HOLD = 1.4 -- a pause before the next one speaks
B.DODGE_CHANCE = 0.35 -- how often your blow or bolt finds only air
local BASE = 180 -- where monsters stand on screen

-- health for the weaker and the stronger one of each kind
local HP = {spider={8, 15}, goblin={12, 20}, vampire={17, 25}}
local NAME = {spider={"Tarantula", "Great Tarantula"}, goblin={"Goblin", "Goblin Brute"},
  vampire={"Vampire", "Vampire Lord"}}

-- level 1 is spiders, level 2 goblins, and from level 3 the vampires join them
local function species(floor, lavender)
  if floor == 1 then return "spider" end
  if floor == 2 then return "goblin" end
  local r = math.random()
  -- lavender oil: no tarantulas among them
  return r < 0.55 and "vampire" or (r < 0.85 or lavender) and "goblin" or "spider"
end

-- past the 2nd level every monster is a high one. their claws rise slowly,
-- and in a crowd each hits softer, or four of them could not be beaten
B.DEEP = {
  from = 3,           -- the first level of high monsters
  lv = {8, 12},       -- this much above the level number
  hp = 0.4,           -- extra health for each monster level
  atk = {spider=2, goblin=3, vampire=4},
  crowd = {-1, 0, 1, 2}, -- taken off each blow, by how many (a lone one hits harder)
  step = 4,           -- claws grow by 1 every this many levels
  -- the deeper the level, the stronger the weapon it takes to cut them
  -- properly. steel 5, bronze 8, royal blade 12, gold 15
  need = {[3]=5, [4]=5, [5]=8, [6]=8, [7]=12, [8]=12, [9]=15, [10]=15},
  bring = {[5]="a Steel Sword", [8]="a Bronze Sword", [12]="a Crossbow", [15]="a Gold Sword"},
  sharp = 1.5,        -- how sharply a weak weapon falls off
  tough = 3,          -- extra health for each dungeon level past the 4th
}

-- what your blow really does down there. a weak weapon only bites part of the
-- way, however strong your arm has grown
function B.hide(dmg, power, floor)
  local need = B.DEEP.need[floor]
  if not need or power >= need then return dmg, false end
  return math.max(1, math.floor(dmg*(power/need)^B.DEEP.sharp + 0.5)), true
end

-- one or two on the first two levels, anything from one to four below
local function howMany(floor)
  if floor >= B.DEEP.from then return math.random(1, 4) end
  return math.random() < 0.5 and 2 or 1
end

-- where they stand, and how wide each may be, for a crowd of 1 to 4
local SPOTS = {{200}, {112, 252}, {72, 200, 328}, {50, 150, 250, 350}}
local ROOM = {nil, 134, 112, 96}
local LIGHT = 3 -- in this big a crowd, only one keeps the full-detail art
-- no two of a group look quite alike: a shade of their own, every other one
-- turned around, and not all the same size
local SHADE = {{1, 1, 1}, {0.74, 0.82, 0.8}, {1.16, 0.94, 0.8}, {0.86, 0.9, 1.2}}
local SIZE = {1, 0.9, 0.95, 0.86}

local function make(floor, count, kind, detail)
  local m = {hurt=0, lunge=0, kind=kind}
  -- stronger ones get more common further down
  local big = math.random() < math.min(0.85, 0.3 + 0.06*floor)
  local i = big and 2 or 1
  m.name, m.max = NAME[kind][i], HP[kind][i]
  local deep = floor >= B.DEEP.from and B.DEEP
  if deep then
    m.lv = floor + math.random(deep.lv[1], deep.lv[2]) + (big and 2 or 0)
    m.max = m.max + math.floor(m.lv*deep.hp + math.max(0, floor - 4)*deep.tough)
  else
    m.lv = floor + (big and math.random(3, 5) or math.random(0, 2))
  end
  local art = (count < LIGHT or detail) and Art or Lite
  if kind == "spider" then
    m.art = big and art.spider_big or art.spider_small -- the small one is mauve
    m.wide = (big and 80 or 62) + math.min(6, m.lv)*10
    m.px = m.wide / m.art.w
    m.atk = 1 + math.floor(m.lv/3)
  elseif kind == "goblin" then
    m.art = big and art.goblin_brute or art.goblin
    m.px = math.min(116, 62 + m.lv*6) / m.art.h
    m.wide = m.art.w * m.px
    m.atk = 2 + math.floor(m.lv/3)
  else
    m.art = art.vampire
    m.px = (big and 128 or 112) / m.art.h
    m.wide = m.art.w * m.px
    m.atk = 5 -- claws
  end
  if deep then
    m.atk = math.max(1, deep.atk[kind] + (big and 1 or 0) + math.floor((floor - deep.from)/deep.step) - deep.crowd[count])
  end
  local room = ROOM[count]
  if room and m.wide > room then m.px, m.wide = room / m.art.w, room end
  m.hp = m.max
  m.tag = m.name.."  LV "..m.lv -- the words under it, put together once
  return m
end

local function vary(list)
  if #list < 2 then return end
  local deck = {1, 2, 3, 4}
  for i, m in ipairs(list) do
    local v = table.remove(deck, math.random(#deck))
    m.flip = v % 2 == 0
    m.px, m.wide = m.px*SIZE[v], m.wide*SIZE[v]
    local pal = {}
    for c, k in ipairs(m.art.pal) do
      local s = SHADE[v]
      pal[c] = {math.min(1, k[1]*s[1]), math.min(1, k[2]*s[2]), math.min(1, k[3]*s[3])}
    end
    m.pal = pal
  end
end

-- lines = spider and goblin speech, vamp = the vampire's
function B.spawn(floor, lines, vamp, lavender)
  local count = howMany(floor)
  local foe = {list={}, sel=1, t=0, xp=0, gold=0, buddy=0, floor=floor,
    kind=floor == 1 and "spider" or "goblin", lines=lines, vamp=vamp}
  local kinds, may = {}, {}
  for i = 1, count do
    kinds[i] = species(floor, lavender)
    -- in a crowd of four a goblin is too much to draw in full detail
    if count < 4 or kinds[i] ~= "goblin" then may[#may+1] = i end
  end
  local sharp = may[math.random(math.max(1, #may))] -- the one in full detail
  for i = 1, count do
    local m = make(floor, count, kinds[i], i == sharp)
    m.x = SPOTS[count][i]
    foe.list[i] = m
  end
  vary(foe.list)
  B.speak(foe)
  return foe
end

local function alive(m) return m.hp > 0 end

function B.alive(foe)
  for _, m in ipairs(foe.list) do if alive(m) then return true end end
  return false
end

-- keep the arrow on a living monster; d = -1 / 1 moves it
function B.target(foe, d)
  local n = #foe.list
  if d then foe.sel = (foe.sel - 1 + d) % n + 1 end
  for _ = 1, n do -- step on past the dead, the same way you were going
    if alive(foe.list[foe.sel]) then break end
    foe.sel = (foe.sel - 1 + (d or 1)) % n + 1
  end
  return foe.list[foe.sel]
end

local function bubbleFor(foe, m, list)
  local i = math.random(#list)
  if list[i] == foe.last then i = i % #list + 1 end
  foe.last = list[i]
  return {m=m, text=list[i], speech=Voice.new(list[i], m.kind)}
end

-- one living monster says something
function B.speak(foe)
  local who = {}
  for _, m in ipairs(foe.list) do if alive(m) then who[#who+1] = m end end
  foe.after, foe.queue, foe.wait = nil, nil, nil
  if #who == 0 then foe.bubble = nil return end
  local m = who[math.random(#who)]
  local list
  if m.kind == "vampire" then list = foe.vamp and foe.vamp.attack
  else list = foe.lines and foe.lines[m.kind] end
  foe.bubble = list and bubbleFor(foe, m, list) or nil
end

-- a struck vampire cries out first; whatever was to be said follows it
function B.yelp(foe, m)
  if not (m.kind == "vampire" and alive(m) and foe.vamp) then return end
  local next_ = foe.bubble
  foe.bubble, foe.after, foe.hold = bubbleFor(foe, m, foe.vamp.hurt), next_, HOLD
end

-- a bomb goes off: every monster still standing has its say, one after
-- another, and no two of them say the same thing. sets = lines for each kind
function B.react(foe, sets)
  local chain, used = {}, {}
  for _, m in ipairs(foe.list) do
    local list = sets and sets[m.kind]
    if list and m.hp > 0 then
      local i = math.random(#list)
      for _ = 1, #list do
        if not used[list[i]] then break end
        i = i % #list + 1
      end
      used[list[i]] = true
      chain[#chain+1] = {m=m, text=list[i], speech=Voice.new(list[i], m.kind)}
    end
  end
  if #chain == 0 then return end
  foe.bubble, foe.after = table.remove(chain, 1), table.remove(chain, 1)
  foe.queue, foe.hold, foe.wait = chain, HOLD, 0.35 -- the bomb lands first
end

function B.vampire(foe)
  for _, m in ipairs(foe.list) do if m.kind == "vampire" and alive(m) then return m end end
end

-- returns true if this blow killed it
function B.damage(m, dmg)
  m.hp = m.hp - dmg
  m.hurt = 0.35
  if m.hp <= 0 then m.dying = 0 return true end
  return false
end

-- your blow misses: it sidesteps
function B.dodge(m) m.dodge = DODGE end

-- returns true once everything is dead and has finished falling apart
function B.update(foe, dt)
  foe.t = foe.t + dt
  foe.buddy = math.max(0, foe.buddy - dt)
  if foe.wait then
    foe.wait = foe.wait > dt and foe.wait - dt or nil
  elseif foe.bubble then
    Voice.update(foe.bubble.speech, dt)
    if foe.after and Voice.done(foe.bubble.speech) then
      foe.hold = foe.hold - dt
      if foe.hold <= 0 then
        foe.bubble, foe.after = foe.after, foe.queue and table.remove(foe.queue, 1)
        foe.hold = HOLD
      end
    end
  end
  local done = not Wares.update(foe, dt) -- let the cloud finish
  for _, m in ipairs(foe.list) do
    if m.dodge then m.dodge = m.dodge - dt; if m.dodge <= 0 then m.dodge = nil end end
    m.hurt = math.max(0, m.hurt - dt)
    m.lunge = math.max(0, m.lunge - dt)
    if m.dying then m.dying = math.min(DIE, m.dying + dt) end
    if alive(m) or (m.dying or 0) < DIE then done = false end
  end
  return done
end

local function drawArt(a, cx, base, px, white, alpha, burst, pal, flip)
  local q, last = a.blocks, 0
  pal = pal or a.pal
  local left, top = cx - a.w*px/2, base - a.h*px
  for i = 1, #q, 5 do
    local c = q[i+4]
    if c ~= last then
      last = c
      if white then g.setColor(1, 1, 1, alpha)
      else local k = pal[c]; g.setColor(k[1], k[2], k[3], alpha) end
    end
    local bx = flip and a.w - q[i] - q[i+2] or q[i]
    local x, y = left + bx*px, top + q[i+1]*px
    if burst > 0 then -- the pieces fly apart and fall
      x = x + (bx + q[i+2]/2 - a.w/2)*px*burst*1.8
      y = y + (q[i+1] + q[i+3]/2 - a.h/2)*px*burst*0.9 + 110*burst*burst
    end
    g.rectangle("fill", x, y, q[i+2]*px + 0.6, q[i+3]*px + 0.6)
  end
end

local function backdrop(kind, crypt)
  local s = kind == "spider"
  g.setColor(s and 0.07 or 0.06, s and 0.05 or 0.08, s and 0.09 or 0.04)
  if crypt then g.setColor(0.09, 0.04, 0.07) end
  g.rectangle("fill", 0, 0, 400, 240)
  g.setColor(s and 0.13 or 0.14, s and 0.10 or 0.12, s and 0.15 or 0.07)
  if crypt then g.setColor(0.17, 0.11, 0.14) end
  g.rectangle("fill", 0, 150, 400, 90)
  g.setColor(s and 0.10 or 0.11, s and 0.08 or 0.09, s and 0.12 or 0.05)
  if crypt then g.setColor(0.13, 0.07, 0.11) end
  for i = 0, 7 do
    local x = i*57
    g.polygon("fill", x, 0, x + 34, 0, x + 17, 26 + (i*37) % 40) -- stalactites
  end
  if s then
    g.setColor(0.45, 0.45, 0.52, 0.5)
    for i = 0, 4 do g.line(0, 0, 90 - i*20, i*22 + 8); g.line(400, 0, 310 + i*20, i*22 + 8) end
  else
    for _, x in ipairs({24, 376}) do -- torches
      g.setColor(0.35, 0.2, 0.1); g.rectangle("fill", x - 3, 84, 6, 30)
      g.setColor(0.9, 0.45, 0.1); g.circle("fill", x, 80, 8)
      g.setColor(1, 0.8, 0.3); g.circle("fill", x, 82, 4)
    end
  end
end

function B.draw(foe, eye)
  backdrop(foe.kind, foe.floor >= 3)
  for i, m in ipairs(foe.list) do
    local d = m.dying
    if not d or d < DIE then
      local bob = math.sin(foe.t*2.5 + i*2)*2
      local shake = m.hurt > 0 and math.sin(m.hurt*60)*5 or 0
      local lunge = math.sin(m.lunge/0.4*math.pi)
      local burst = d and math.max(0, d - 0.2) or 0
      local beat = foe.bubble and foe.bubble.m == m and Voice.beat(foe.bubble.speech)
      if beat then bob = bob - math.sin(beat*math.pi)*5 end -- bouncing as it talks
      -- dodging: a quick hop to the side and back
      local hop = m.dodge and math.sin((1 - m.dodge/DODGE)*math.pi) or 0
      local side = hop*42*(m.x > 200 and -1 or 1)
      g.setColor(0, 0, 0, d and 0.2 or 0.45)
      g.rectangle("fill", m.x + side - m.wide*0.36, BASE - 4, m.wide*0.72, 7)
      drawArt(m.art, m.x + eye*2 + shake + side, BASE + bob + lunge*14 - hop*16, m.px*(1 + lunge*0.12),
        d and d < 0.2, d and 1 - burst/(DIE - 0.2) or m.dodge and 0.6 or 1, burst, m.pal, m.flip)
    end
  end
  Wares.linger(foe)
  Wares.draw(foe)
end

-- names, health bars, target arrow and the speech bubble, drawn on top
-- one line of text, squeezed if need be so it never wraps onto the bar
local widths = {} -- measuring text every frame costs time on the 3DS
local function fit(text, cx, y, wide)
  local w = widths[text]
  if not w then w = g.getFont():getWidth(text); widths[text] = w end
  local s = math.min(1, wide/w)
  g.push(); g.translate(math.floor(cx - w*s/2), y); g.scale(s, 1)
  g.print(text, 0, 0)
  g.pop()
end

function B.labels(foe)
  local n = #foe.list
  local half = n > 3 and 48 or n > 2 and 61 or 66
  local bar = n > 3 and 78 or n > 2 and 92 or 100
  local tip = n > 3 and 8 or 11 -- the target arrow
  for i, m in ipairs(foe.list) do
    if alive(m) then
      g.setColor(0.03, 0.02, 0.04, 0.8); g.rectangle("fill", m.x - half, 182, half*2, 32)
      g.setColor(0.93, 0.9, 0.82)
      fit(m.tag, m.x, 182, half*2 - 4)
      g.setColor(0.25, 0.05, 0.05); g.rectangle("fill", m.x - bar/2, 198, bar, 14)
      g.setColor(0.72, 0.1, 0.09); g.rectangle("fill", m.x - bar/2, 198, bar*math.max(0, m.hp)/m.max, 14)
      g.setColor(1, 1, 1); g.printf(math.max(0, m.hp).." / "..m.max, m.x - bar/2, 198, bar, "center")
      if #foe.list > 1 and i == foe.sel then
        g.setColor(1, 0.88, 0.2); g.polygon("fill", m.x - half, 199, m.x - half + tip, 205, m.x - half, 211)
      end
    end
  end
  for _, m in ipairs(foe.list) do
    if m.dodge then
      g.setColor(0.03, 0.02, 0.04, 0.8); g.rectangle("fill", m.x - 34, 162, 68, 18)
      g.setColor(1, 0.88, 0.2); g.printf("DODGED!", m.x - 34, 164, 68, "center")
    end
  end
  local b = foe.bubble
  if b and alive(b.m) and not foe.wait then
    local x = math.max(4, math.min(176, b.m.x - 110))
    local tip = math.max(x + 20, math.min(x + 200, b.m.x))
    g.setColor(1, 1, 1)
    g.rectangle("fill", x + 4, 3, 212, 52); g.rectangle("fill", x, 7, 220, 44)
    g.polygon("fill", tip - 8, 54, tip + 8, 54, tip, 66)
    g.setColor(0.05, 0.03, 0.06); g.printf(Voice.shown(b.speech), x + 6, 8, 208, "center")
  end
end

return B
