-- the jail cell in the empty room on the right of the King's palace
local Wd = require("world")
local J = {}
J.TIME = 30                    -- seconds you serve
J.CELL = {592, 218, math.pi/2} -- where you wake up, facing the bars
J.OUT = {572, 292, math.pi}    -- where the knight puts you out
J.WAIT = {556, 310}            -- where your follower waits for you
local X1, X2, Y = 544, 640, 256 -- the line of bars

-- bars stop you (and everyone else) walking through
function J.blocks(x, y) return x > X1 - 8 and x < X2 + 8 and y > Y - 9 and y < Y + 9 end

-- one post = {x, y, "bar", nil, nil, next x, next y, lock}
local function chain(out, pts, lock)
  for i, q in ipairs(pts) do
    local n = pts[i+1]
    out[#out+1] = {q[1], q[2], "bar", nil, nil, n and n[1], n and n[2], lock == i}
  end
end

local shut, open = {}, {}
do
  local row, door, swung = {}, {}, {}
  for i = 0, 15 do row[#row+1] = {546 + 6*i, Y} end
  chain(shut, row, 8)
  local left, right = {}, {}
  for i = 1, 5 do left[#left+1], right[#right+1] = row[i], row[11+i] end
  for k = 0, 5 do swung[#swung+1] = {576, Y + 6*k} end
  chain(open, left); chain(open, right); chain(open, swung, 4)
end

function J.posts(list, isOpen)
  for _, b in ipairs(isOpen and open or shut) do list[#list+1] = b end
end

-- things inside the cell, and the knight who keeps it
local props = Wd.rooms.palace.props
local function add(kind, x, y, r, extra)
  local o = {kind, x, y, r}
  for k, v in pairs(extra or {}) do o[k] = v end
  props[#props+1] = o
end
add("straw", 620, 206, 9)
add("bucket", 556, 204, 4)
add("lantern", 630, 314, 3)
add("knight", 612, 298, 9, {post="jailer", name="Sir Percival"})

return J
