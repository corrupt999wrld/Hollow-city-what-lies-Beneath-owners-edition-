local g = love.graphics
local Flasks = require("flasks")
local Fire = require("fire")
local A = {}
local function hex(h)
  local function q(i) return tonumber(h:sub(i,i+1),16)/255 end
  g.setColor(q(1), q(3), q(5))
end
local function rect(c, x, y, w, h) hex(c); g.rectangle("fill", x, y, w, h) end
local function circ(c, x, y, r) hex(c); g.circle("fill", x, y, r) end
local function poly(c, ...) hex(c); g.polygon("fill", ...) end

local rain = {}
for i = 1, 70 do rain[i] = {math.random(400), math.random(240)} end
A.t = 0
function A.update(dt)
  A.t = A.t + dt
  for _, r in ipairs(rain) do
    r[1], r[2] = (r[1] - 90*dt) % 400, (r[2] + 320*dt) % 240
  end
end

-- title overlay: storm and lettering on top of the real city view
function A.title()
  local c = A.t % 24
  local flash = (c > 5 and c < 5.15) or (c > 5.3 and c < 5.4) or (c > 16 and c < 16.2)
  if flash then
    g.setColor(0.7, 0.74, 0.95, 0.28); g.rectangle("fill", 0, 0, 400, 240)
  end
  g.setColor(0.5, 0.54, 0.68, 0.6)
  for _, r in ipairs(rain) do g.line(r[1], r[2], r[1]-3, r[2]+9) end
  g.setColor(0.03, 0.02, 0.05, 0.7); g.rectangle("fill", 0, 6, 400, 50)
  rect("8C6D23", 40, 6, 320, 1); rect("8C6D23", 40, 55, 320, 1)
  g.push(); g.scale(2, 2)
  hex("000000"); g.printf("THE HOLLOW CITY", 1, 6, 200, "center")
  hex("C7A96B"); g.printf("THE HOLLOW CITY", 0, 5, 200, "center")
  g.pop()
  hex("B8332A"); g.printf("~ What Lies Beneath ~", 0, 37, 400, "center")
  hex("000000"); g.printf("Owner's Edition", 1, 61, 400, "center")
  hex("E6BE4A"); g.printf("Owner's Edition", 0, 60, 400, "center")
end

-- ELIXIRS: level 1-10 (flasks.lua)
local function flask(kind, n, x, y, s)
  g.push(); g.translate(x, y); g.scale(s, s); Flasks.draw(kind, n, 1, false, A.t); g.pop()
end

function A.icons()
  rect("15121A", 0, 0, 400, 240)
  hex("FFFFFF"); g.print("ATK elixirs", 6, 2); g.print("Stamina elixirs", 6, 80)
  for i = 1, 10 do
    local x = i*40 - 20
    flask("atk", i, x, 45, 1)
    flask("sta", i, x, 117, 0.85)
    hex("FFFFFF"); g.printf("+"..i, x-20, 64, 40, "center"); g.printf("+"..i, x-20, 137, 40, "center")
  end
  Fire.lantern(120, 192, 1.05, A.t, 1)
  g.push(); g.translate(280, 214); g.scale(1.8, 1.8); Fire.campfire(A.t); g.pop()
  hex("FFFFFF")
  g.printf("Lantern", 80, 225, 80, "center")
  g.printf("Campfire", 240, 225, 80, "center")
end

function A.icon(it, x, y) -- potions and elixirs in the bag
  if it.type == "atk" or it.type == "sta" then
    flask(it.type, it.n or 1, x, y + (it.type == "sta" and 1 or 0), 0.62)
  else -- healing potion
    rect("8C4A1C", x-2, y-13, 4, 4); rect("C9D2D8", x-3, y-9, 6, 6)
    circ("C9D2D8", x, y+3, 10); circ("8A0707", x, y+3, 8); rect("FFFFFF", x-4, y, 2, 3)
  end
  if it.n then hex("FFFFFF"); g.print(it.n, x+3, y+2) end
end
function A.frame(x, y, w, h)
  rect("08070A", x-2, y-2, w+4, h+4); rect("8C6D23", x-1, y-1, w+2, h+2)
  rect("1C181B", x+1, y+1, w-2, h-2)
  rect("B5943A", x-2, y-2, 4, 4); rect("B5943A", x+w-2, y-2, 4, 4)
  rect("B5943A", x-2, y+h-2, 4, 4); rect("B5943A", x+w-2, y+h-2, 4, 4)
end
function A.wood()
  rect("D2B48C", 0, 0, 320, 240)
  for y = 0, 239, 40 do
    rect("6E5232", 0, y, 320, 2)
    for i = 0, 5 do rect("B89668", (i*71 + y) % 300, y+7+i*5, 45 + i*7, 1) end
    circ("9C7A50", (y*7+50) % 320, y+22, 4)
  end
  rect("2A0D10", 0, 0, 320, 8); rect("2A0D10", 0, 232, 320, 8)
  rect("2A0D10", 0, 0, 8, 240); rect("2A0D10", 312, 0, 8, 240)
end
function A.leather()
  rect("5A3A22", 0, 0, 320, 240)
  for i = 1, 150 do rect("4A2E1A", (i*97)%320, (i*53)%240, 3, 2) end
  for x = 6, 310, 12 do rect("C7A96B", x, 3, 6, 1); rect("C7A96B", x, 236, 6, 1) end
end
function A.backpack()
  A.frame(5, 5, 38, 38)
  rect("6E3A16", 11, 17, 26, 22)                       -- body
  rect("8C4A1C", 13, 15, 22, 24)
  rect("C7A96B", 12, 8, 24, 6); rect("8C6D23", 16, 8, 2, 6); rect("8C6D23", 30, 8, 2, 6) -- bedroll
  poly("A63E14", 12, 14, 36, 14, 36, 24, 30, 28, 18, 28, 12, 24)  -- flap
  for x = 14, 33, 4 do rect("E8CF8A", x, 16, 2, 1) end -- stitching
  rect("4A2410", 17, 16, 3, 18); rect("4A2410", 28, 16, 3, 18)   -- straps
  rect("B5943A", 16, 26, 5, 5); rect("B5943A", 27, 26, 5, 5)     -- buckles
  rect("4A2410", 17.5, 27.5, 2, 2); rect("4A2410", 28.5, 27.5, 2, 2)
  rect("5C3218", 22, 30, 4, 8); rect("7A3E18", 8, 24, 4, 12); rect("7A3E18", 36, 24, 4, 12) -- pockets
  rect("B5943A", 9, 27, 2, 2); rect("B5943A", 37, 27, 2, 2)
end
function A.bars(hp, max, st, full)
  A.frame(6, 182, 196, 50)
  circ("B8332A", 20, 200, 6); circ("B8332A", 30, 200, 6); poly("B8332A", 14, 203, 36, 203, 25, 216)
  rect("000000", 44, 191, 150, 13); rect("8A0707", 45, 192, 148*math.max(0, hp)/max, 11)
  rect("000000", 44, 212, 150, 11); rect("FFE11A", 45, 213, 148*math.min(1, st/full), 9)
  hex("000000"); g.print(math.floor(st).."/"..full, 100, 210)
  hex("FFFFFF"); g.print(math.floor(hp).."/"..max, 100, 191)
end
return A
