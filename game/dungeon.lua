-- the maze under the city: carving it, and the map that fills in as you walk
local Chest = require("chest")
local Dg = {MAX = 10}
local COLS, ROWS, T = 23, 15, 32
local MW, MH = 11, 7 -- maze cells sit on even squares with a wall between each pair
local WAYS = {{1,0},{-1,0},{0,1},{0,-1}}
local map

local function carve()
  map = {}
  for y = 1, ROWS do
    map[y] = {}
    for x = 1, COLS do map[y][x] = "#" end
  end
  local todo, seen = {{1, 1}}, {[1] = true}
  map[2][2] = "."
  while #todo > 0 do
    -- mostly keep going from the newest end (long winding halls), sometimes branch
    local at = math.random() < 0.65 and #todo or math.random(#todo)
    local c, ways = todo[at], {}
    for _, d in ipairs(WAYS) do
      local x, y = c[1] + d[1], c[2] + d[2]
      if x >= 1 and x <= MW and y >= 1 and y <= MH and not seen[(y-1)*MW + x] then ways[#ways+1] = {x, y} end
    end
    if #ways == 0 then table.remove(todo, at)
    else
      local n = ways[math.random(#ways)]
      seen[(n[2]-1)*MW + n[1]] = true
      map[c[2] + n[2]][c[1] + n[1]] = "."
      map[n[2]*2][n[1]*2] = "."
      todo[#todo+1] = n
    end
  end
end

-- the dead ends of the maze (not the start), furthest from the start first
local function deadEnds()
  local far, out, todo, i = {["2,2"] = 0}, {}, {{2, 2}}, 1
  while todo[i] do
    local c, ways = todo[i], 0
    for _, d in ipairs(WAYS) do
      local x, y = c[1] + d[1], c[2] + d[2]
      if map[y][x] ~= "#" then
        ways = ways + 1
        local k = x..","..y
        if not far[k] then far[k] = far[c[1]..","..c[2]] + 1; todo[#todo+1] = {x, y} end
      end
    end
    if ways == 1 and not (c[1] == 2 and c[2] == 2) then out[#out+1] = {c[1], c[2], far[c[1]..","..c[2]]} end
    i = i + 1
  end
  table.sort(out, function(a, b) return a[3] > b[3] end)
  return out
end

-- level 1 holds 2 or 3 chests; each level down holds one more, up to 8
local function chestCount(floor)
  local most = math.min(8, 2 + floor)
  return math.random(most - 1, most)
end

-- THE MAP you have drawn so far: squares you have seen
Dg.seen = {}
local lastCell
function Dg.forget() Dg.seen, lastCell = {}, nil end

-- you see the squares around you, and down each straight hall
function Dg.reveal(m, px, py)
  local cx, cy = math.floor(px/T)+1, math.floor(py/T)+1
  local here = (cy-1)*COLS + cx
  if here == lastCell then return end
  lastCell = here
  local seen = Dg.seen
  local function mark(x, y) if m[y] and m[y][x] then seen[(y-1)*COLS + x] = true end end
  for dy = -1, 1 do for dx = -1, 1 do mark(cx+dx, cy+dy) end end
  for _, d in ipairs(WAYS) do
    local x, y = cx, cy
    for _ = 1, 4 do
      x, y = x + d[1], y + d[2]
      if not (m[y] and m[y][x]) or m[y][x] == "#" then break end
      mark(x, y)
    end
  end
end
function Dg.known(x, y) return Dg.seen[(y-1)*COLS + x] end

-- a new level: returns the maze, its chests, and where you start
function Dg.build(floor)
  local ends, want = nil, chestCount(floor)
  repeat
    carve()
    ends = deadEnds()
  until #ends > want + 1
  local stairs = table.remove(ends, 1) -- the longest walk away
  if floor < Dg.MAX then map[stairs[2]][stairs[1]] = ">" end -- nothing lies below the last
  Dg.forget()
  Dg.reveal(map, 48, 48)
  return map, Chest.place(ends, want), 48, 48, map[2][3] == "." and 0 or math.pi/2
end

function Dg.name(n)
  if n == 1 then return "Level 1: Spider Caves" end
  if n == 2 then return "Level 2: Cave of Goblins" end
  return "Level "..n..": Dungeon"
end

-- the same place as you would say it in a sentence
function Dg.called(n)
  if n == 1 then return "the Spider Caves" end
  if n == 2 then return "the Cave of Goblins" end
  return "dungeon level "..n
end

return Dg
