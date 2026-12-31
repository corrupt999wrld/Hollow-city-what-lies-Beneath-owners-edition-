-- draws the pixel art kept in pixels.lua
local g = love.graphics
local D = require("pixels")
local Pix = {}

-- one picture with its top-left corner at x, y; s = size of one of its pixels
function Pix.blit(name, x, y, s, over)
  local q, pal, last = D[name].blocks, D.pal, 0
  over = over or 0 -- a sliver of overlap hides seams when scaled up
  for i = 1, #q, 5 do
    local c = q[i+4]
    if c ~= last then
      last = c
      local k = pal[c]
      g.setColor(k[1], k[2], k[3])
    end
    g.rectangle("fill", x + q[i]*s, y + q[i+1]*s, q[i+2]*s + over, q[i+3]*s + over)
  end
end

function Pix.has(name) return D[name] ~= nil end

-- a figure standing at the origin. s = units per pixel
function Pix.stand(name, s, dx, dy, over)
  local a = D[name]
  Pix.blit(name, -a.ox*s + (dx or 0), -a.base*s + (dy or 0), s, over or 0.04)
end

return Pix
