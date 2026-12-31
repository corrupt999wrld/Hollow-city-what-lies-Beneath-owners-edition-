-- draws the pixel art kept in pixels.lua
local g = love.graphics
local D = require("pixels")
local unpack = unpack or table.unpack
local Pix = {}

-- rectangles can simply be drawn a touch bigger to close hairline seams; a
-- polygon has to have its right and bottom edges moved instead (they are all
-- upright or level and go clockwise). worked out once, then remembered
local grown = {[0.05] = {}, [0.25] = {}}
local function swell(list, d)
  local out = {}
  for i = 1, #list do
    local q = list[i]
    if #q == 5 then out[i] = q
    else
      local p, n = {q[1], q[2], q[3]}, (#q - 5)/2 -- colour, fan centre, corners
      for k = 0, n - 1 do
        local x, y = q[4 + k*2], q[5 + k*2]
        local a, b = (k - 1)%n, (k + 1)%n
        local ax, ay = q[4 + a*2], q[5 + a*2]
        local bx, by = q[4 + b*2], q[5 + b*2]
        local right = (x == ax and y > ay) or (x == bx and by > y) -- runs down
        local under = (y == ay and x < ax) or (y == by and bx < x) -- runs left
        p[#p+1] = right and x + d or x
        p[#p+1] = under and y + d or y
      end
      p[#p+1] = p[4]; p[#p+1] = p[5]
      out[i] = p
    end
  end
  return out
end

-- one picture with its top-left corner at x, y; s = size of one of its pixels.
-- the 3DS draws every shape on its own, so each picture is kept as a few big
-- ones: a shape is {x, y, w, h, colour} or {colour, x1, y1, x2, y2, ...}
function Pix.blit(name, x, y, s, over)
  local list, pal, last = D[name].shapes, D.pal, 0
  local grow = (over or 0)/s -- a sliver of overlap hides seams when scaled up
  if grow > 0 then
    local d = over >= 0.2 and 0.25 or 0.05
    local made = grown[d][name]
    if not made then made = swell(list, d); grown[d][name] = made end
    list = made
  end
  g.push(); g.translate(x, y); g.scale(s, s)
  for i = 1, #list do
    local q = list[i]
    local rect = #q == 5
    local c = rect and q[5] or q[1]
    if c ~= last then
      last = c
      local k = pal[c]
      g.setColor(k[1], k[2], k[3])
    end
    if rect then g.rectangle("fill", q[1], q[2], q[3] + grow, q[4] + grow)
    else g.polygon("fill", unpack(q, 2)) end
  end
  g.pop()
end

function Pix.has(name) return D[name] ~= nil end

-- a figure standing at the origin. s = units per pixel
function Pix.stand(name, s, dx, dy, over)
  local a = D[name]
  Pix.blit(name, -a.ox*s + (dx or 0), -a.base*s + (dy or 0), s, over or 0.04)
end

return Pix
