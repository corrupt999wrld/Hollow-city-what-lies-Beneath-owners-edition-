-- flames, lanterns and campfires: one new flicker for all of them
local g = love.graphics
local unpack = unpack or table.unpack
local Fire = {}
local function c(r, gr, b, a) g.setColor(r/255, gr/255, b/255, a or 1) end
local function Q(...) g.polygon("fill", ...) end
local function B(x, y, w, h) g.rectangle("fill", x, y, w, h) end

-- a steady stream of random numbers, eased from one to the next. rolled once
-- and looked up after that
local NOISE = {}
for i = 0, 63 do local v = math.sin(i*12.9898)*43758.5453; NOISE[i] = v - math.floor(v) end
local function flick(t, seed, rate)
  local u = t*(rate or 9) + seed*17.3
  local i = math.floor(u)
  local f = u - i
  f = f*f*(3 - 2*f)
  local a = NOISE[i % 64]
  return a + (NOISE[(i + 1) % 64] - a)*f
end
Fire.flick = flick

-- a warm eight-sided glow (a circle would cost three times as much)
local function glow(x, y, rx, ry, a)
  c(255,176,72, a)
  Q(x-rx,y, x-rx*0.7,y-ry*0.7, x,y-ry, x+rx*0.7,y-ry*0.7, x+rx,y, x+rx*0.7,y+ry*0.7, x,y+ry, x-rx*0.7,y+ry*0.7)
end

-- FLAMES. the 3DS pays for each shape far more than for its corners, so each
-- layer is one shape with plenty of curve: a point inside, then round the edge

-- the back of the fire: a crown of three licking tips
local function crown(x, y, w, h, t, seed)
  local a = h*(0.5 + 0.2*flick(t, seed))
  local b = h*(0.74 + 0.26*flick(t, seed + 1, 7))
  local d = h*(0.46 + 0.2*flick(t, seed + 2))
  local s = (flick(t, seed + 3, 6) - 0.5)*w*0.32 -- they sway together
  Q(x, y - h*0.05,
    x - w*0.7, y, x - w*1.08, y - h*0.17, x - w*1.06, y - h*0.33,
    x - w*1.12 + s, y - a, -- left tip
    x - w*0.42 + s*0.7, y - h*0.34, x - w*0.24 + s*0.8, y - h*0.54,
    x + w*0.06 + s, y - b, -- the tall one
    x + w*0.16 + s*0.8, y - h*0.54, x + w*0.5 + s*0.7, y - h*0.34,
    x + w*1.2 + s, y - d, -- right tip
    x + w*1.08, y - h*0.3, x + w*1.08, y - h*0.16, x + w*0.7, y,
    x - w*0.7, y)
end

-- the orange body: an S-shaped tongue with a smaller lick off its side
local function tongue(x, y, w, h, t, seed)
  local tall = h*(0.86 + 0.34*flick(t, seed))
  local s = (flick(t, seed + 3, 6) - 0.5)*w*0.7
  local side = h*(0.62 + 0.14*flick(t, seed + 5, 8))
  Q(x, y - h*0.05,
    x - w*0.45, y, x - w*0.7, y - h*0.14, x - w*0.66, y - h*0.3,
    x - w*0.4, y - tall*0.48, x - w*0.2 + s*0.5, y - tall*0.68,
    x + s, y - tall, -- the tip
    x + w*0.04 + s*0.6, y - tall*0.7, x + w*0.22 + s*0.3, y - tall*0.4,
    x + w*0.76 + s*0.4, y - side, -- the lick
    x + w*0.66, y - h*0.32, x + w*0.72, y - h*0.18, x + w*0.48, y,
    x - w*0.45, y)
end

-- the bright heart of it, curling the other way
local function heart(x, y, w, h, t, seed)
  local tall = h*(0.5 + 0.2*flick(t, seed, 11))
  local s = (flick(t, seed + 7, 7) - 0.5)*w*0.5
  Q(x, y - h*0.12,
    x - w*0.24, y, x - w*0.42, y - h*0.12, x - w*0.34, y - h*0.24,
    x - w*0.14 + s*0.4, y - tall*0.66,
    x + s, y - tall,
    x + w*0.1 + s*0.4, y - tall*0.62,
    x + w*0.36, y - h*0.22, x + w*0.42, y - h*0.12, x + w*0.24, y,
    x - w*0.24, y)
end

-- a fire w wide each side and h tall, in layers from deep red to white hot.
-- small ones are only two layers, a lamp's is three
function Fire.flame(x, y, w, h, t, seed, small)
  seed = seed or 0
  c(166,52,16); crown(x, y, w, h, t, seed + 1)
  c(236,116,30); tongue(x, y, w*0.92, h, t, seed + 3)
  if small == true then return end
  c(255,200,82); heart(x, y, w, h, t, seed + 4)
  if small == "lamp" then return end
  local f = flick(t, seed + 11, 13)
  c(255,246,200); Q(x - w*0.17, y - h*0.07, x + (f - 0.5)*w*0.2, y - h*(0.2 + 0.1*f), x + w*0.17, y - h*0.07, x, y)
end

-- a scrap of flame that tears off the top, curls up and goes out
local function wisp(x, y, w, h, t, seed)
  local u = (t*1.3 + seed*0.37) % 1
  local px = x + math.sin(u*5 + seed)*w*0.3
  local py = y - h*(0.9 + u*0.5)
  local r = w*0.17*(1 - u*0.65)
  local bend = math.sin(u*9)*r*0.9
  c(246, 138 - u*70, 34, 0.9*(1 - u))
  Q(px, py, px - r, py, px - r*0.6, py + r*0.8, px + r*0.6, py + r*0.8, px + r, py,
    px + r*0.4 + bend*0.4, py - r*1.6, px + bend, py - r*3.6, px - r*0.4 + bend*0.3, py - r*1.5, px - r, py)
end

-- THE LANTERN: peaked iron cap and ring, barred glass, brass band. drawn
-- about the middle of its glass, about 30 wide and 52 tall at size 1
function Fire.lantern(x, y, s, t, seed, far)
  seed = seed or 0
  local lit = flick(t, seed, 7)
  g.push(); g.translate(x, y); g.scale(s, s)
  glow(0, 2, 27 + lit*4, 27 + lit*4, 0.13 + lit*0.06)
  c(44,46,52); Q(-15,-13, -7,-22, 7,-22, 15,-13)          -- cap
  c(240 + lit*15, 196 + lit*30, 104 + lit*30); B(-10,-13, 20, 25) -- glass
  if far then
    c(44,46,52); Q(-14,12, 14,12, 14,18, -14,18)
    g.pop()
    return
  end
  c(96,100,110); Q(-6,-22, -3,-29, 3,-29, 6,-22)           -- ring
  Fire.flame(0, 9, 6, 17, t, seed, "lamp")
  c(70,73,80); B(-11,-13, 3, 25); B(8,-13, 3, 25)
  c(150,118,44); B(-11,-2, 22, 2.5)
  c(110,114,122); B(-15,-15, 30, 3)
  c(92,96,104); Q(-14,12, 14,12, 14,16, 10,21, -10,21, -14,16) -- base
  g.pop()
end

-- THE CAMPFIRE: ring of stones, crossed logs, ashy coals, tongues of flame,
-- embers going up and a little smoke. stands on the origin, about 30 wide
-- the front stones, three to a shape: a point inside, then round the edge
local STONES = {-9,1.2, -16,-1, -14.5,-3.8, -11.5,-3.6, -10,-1, -7,-1.4, -5,-0.4, -2,-1.2, 0.3,0.6,
  -0.5,3.2, -4,4, -6.5,2.7, -10,3, -12.5,1, -15.5,0.7, -16,-1}
local MIRROR = {}
for i = 1, #STONES, 2 do MIRROR[i], MIRROR[i+1] = -STONES[i], STONES[i+1] end
function Fire.campfire(t, far)
  local lit = flick(t, 9, 7)
  glow(0, -3, 22 + lit*4, 9 + lit*2, 0.16 + lit*0.06)
  if far then
    c(84,86,90); B(-14,-2, 28, 4)
    Fire.flame(0, -1, 8, 15, t, 2, true)
    return
  end
  c(74,76,80); Q(-12,-5, -7,-7, 7,-7, 12,-5, 8,-2, -8,-2)  -- the back of the ring
  c(104,62,30); Q(-11,-5, -9,-8, 10,-1, 8,1)
  c(86,50,24); Q(9,-7, 11,-4, -8,1, -10,-2)
  Fire.flame(0, -2, 8.5, 18, t, 2)
  wisp(0, -2, 8.5, 18, t, 1)
  c(128,124,120); Q(-7,0, -4,-4, 0,-5.5, 4,-4, 7,0)        -- ash
  c(200 + flick(t, 1, 5)*55, 70 + flick(t, 9, 5)*70, 24); B(-4, -3, 2.5, 1.5); B(2, -2, 2.5, 1.5) -- coals
  c(98,100,104); Q(unpack(STONES)); Q(unpack(MIRROR))
  for i = 0, 2 do -- embers
    local u = (t*0.8 + i*0.34) % 1
    c(255, 150 + i*36, 60, 1 - u)
    B(math.sin(i*2.1 + u*6)*(3 + u*7), -12 - u*30, 1.4, 1.4)
  end
  for i = 0, 1 do -- smoke
    local u = (t*0.32 + i/2) % 1
    c(120,112,116, 0.24*(1 - u))
    local x, y, r = math.sin(t + i*2)*3 + u*6, -24 - u*24, 2.4 + u*4
    Q(x-r,y, x-r*0.5,y-r*0.8, x+r*0.5,y-r*0.8, x+r,y, x+r*0.5,y+r*0.8, x-r*0.5,y+r*0.8)
  end
end

return Fire
