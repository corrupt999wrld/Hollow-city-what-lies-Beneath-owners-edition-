-- Wall textures rebuilt as 16x16 patterns using colours from your pictures.
-- Each column is stored as runs {top, height, r, g, b} so it draws fast on 3DS.
local Tex = {}
local function rgb(h)
  return tonumber(h:sub(1,2),16)/255, tonumber(h:sub(3,4),16)/255, tonumber(h:sub(5,6),16)/255
end
Tex.rgb = rgb

local function build(fn)
  local t = {}
  for u = 0, 15 do
    local col, last = {}, nil
    for v = 0, 15 do
      local h = fn(u, v)
      if h == last then col[#col][2] = col[#col][2] + 1/16
      else
        local r, g, b = rgb(h)
        col[#col+1] = {v/16, 1/16, r, g, b}
        last = h
      end
    end
    t[u] = col
  end
  return t
end

local function bricks(u, v, shades, mortar, moss)
  local course = math.floor(math.min(v, 14)/5)  -- three courses per tile
  local shift = (course % 2)*4
  if v % 5 == 4 or v == 15 or (u + shift) % 8 == 0 then
    if moss and (u*7 + v*3) % 11 < 4 then return moss end
    return mortar
  end
  local stone = math.floor((u + shift)/8) % 2
  return shades[(course*2 + stone) % #shades + 1]
end

-- cobblestone (walls)
Tex.wall = build(function(u, v) return bricks(u, v, {"4E4E48","5B5B55","454641","52524C","4A4944"}, "2A2B28") end)
-- mossy cobblestone (buildings by the road)
Tex.mossy = build(function(u, v) return bricks(u, v, {"53555A","424342","606268","4C4E54"}, "2E2F2C", "566724") end)
-- thatch (roofs): vertical straw with darker layers
local straw = {"A48573","81604F","907363","AF9181","9B7864","BCA192"}
Tex.thatch = build(function(u, v)
  if v % 8 == 7 then return "5E4536" end
  return straw[(math.floor(u/2)*5 + math.floor(v/8)*3) % 6 + 1]
end)
-- dungeon cave rock
Tex.cave = build(function(u, v) return bricks(u, v, {"6E5C4C","5F4F42","776454"}, "332A24") end)
-- level 2: damp mossy goblin rock
Tex.goblin = build(function(u, v) return bricks(u, v, {"4A5232","3D4529","565C38"}, "221E14", "6E7E2A") end)
-- wooden planks (tavern)
Tex.wood = build(function(u, v)
  if u % 4 == 0 then return "2E1C10" end
  if v == 2 or v == 13 then return "3A2414" end
  return ({"6B4526","5C3A20","75502E","63401F"})[math.floor(u/4) % 4 + 1]
end)

-- floors: colour at a world point
local road = {"353636","424342","4C4E54","53555A","606268"}
local side = {"828061","676847","9D9881","566724","525931","6D7244"}
local function cache(list) local t = {} for i, h in ipairs(list) do t[i] = {rgb(h)} end return t end
local roadC, sideC = cache(road), cache(side)
local mossC, seamC, dirtC = {rgb("3F4A26")}, {rgb("26282A")}, {rgb("2A241F")}
local plankA, plankB = {rgb("4A2F1B")}, {rgb("3D2716")}
local flagA, flagB = {rgb("4A474C")}, {rgb("3C3A40")}
local carpet, trim = {rgb("7A0D12")}, {rgb("B5943A")}
local stepA, stepB = {rgb("75727A")}, {rgb("403E45")}

local function hash(x, y) return (x*37 + y*91 + x*y*13) % 101 end

function Tex.floor(kind, x, y)
  if kind == "road" then -- mossy cobblestone
    local row = math.floor(y/9)
    local xx = x + (row % 2)*7
    if y % 9 < 2 or xx % 14 < 2 then return hash(math.floor(xx/14), row) % 3 == 0 and mossC or seamC end
    return roadC[hash(math.floor(xx/14), row) % 5 + 1]
  elseif kind == "side" then -- mossy stone
    return sideC[hash(math.floor(x/6), math.floor(y/6)) % 6 + 1]
  elseif kind == "dirt" then return dirtC
  elseif kind == "plank" then return math.floor(x/10) % 2 == 0 and plankA or plankB
  elseif kind == "carpet" then
    if x % 64 < 4 or x % 64 > 60 then return trim end
    return carpet
  elseif kind == "stair" then return math.floor(y/7) % 2 == 0 and stepA or stepB
  end
  return (math.floor(x/16) + math.floor(y/16)) % 2 == 0 and flagA or flagB
end
return Tex
