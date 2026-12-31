-- flames, lanterns and campfires: one new flicker for all of them
local g = love.graphics
local Fire = {}
local function c(r, gr, b, a) g.setColor(r/255, gr/255, b/255, a or 1) end
local function Q(...) g.polygon("fill", ...) end
local function B(x, y, w, h) g.rectangle("fill", x, y, w, h) end

-- a steady stream of random numbers, eased from one to the next
local function hash(n) local v = math.sin(n*12.9898)*43758.5453; return v - math.floor(v) end
local function flick(t, seed, rate)
  local u = t*(rate or 9) + seed*17.3
  local i = math.floor(u)
  local f = u - i
  f = f*f*(3 - 2*f)
  return hash(i) + (hash(i + 1) - hash(i))*f
end
Fire.flick = flick

-- a warm eight-sided glow (a circle would cost three times as much)
local function glow(x, y, rx, ry, a)
  c(255,176,72, a)
  Q(x-rx,y, x-rx*0.7,y-ry*0.7, x,y-ry, x+rx*0.7,y-ry*0.7, x+rx,y, x+rx*0.7,y+ry*0.7, x,y+ry, x-rx*0.7,y+ry*0.7)
end

-- one tongue of flame standing on (x, y): its tip wanders and its height jumps
local function tongue(x, y, w, h, t, seed)
  local tall = h*(0.7 + 0.5*flick(t, seed))
  local lean = (flick(t, seed + 3, 6) - 0.5)*w*1.6
  Q(x - w, y, x - w*0.75 + lean*0.25, y - tall*0.45, x + lean, y - tall, x + w*0.65 + lean*0.35, y - tall*0.42, x + w, y)
end

-- a small three-colour fire, w wide each side and h tall
function Fire.flame(x, y, w, h, t, seed, small)
  seed = seed or 0
  c(166,52,16); tongue(x - w*0.45, y, w*0.6, h*0.72, t, seed + 1); tongue(x + w*0.45, y, w*0.6, h*0.66, t, seed + 2)
  c(230,112,30); tongue(x, y, w*0.72, h, t, seed + 3)
  if small then return end
  c(255,206,96); tongue(x, y, w*0.4, h*0.56, t, seed + 4)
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
    c(44,46,52); B(-1,-13, 2, 25); B(-14,12, 28, 6)
    g.pop()
    return
  end
  c(96,100,110); Q(-6,-22, -3,-29, 3,-29, 6,-22)           -- ring
  c(30,30,36); Q(-2.5,-23, -1,-26, 1,-26, 2.5,-23)
  Fire.flame(0, 9, 6, 17, t, seed)
  c(70,73,80); B(-11,-13, 3, 25); B(-1,-13, 2, 25); B(8,-13, 3, 25)
  c(150,118,44); B(-11,-2, 22, 2.5)
  c(110,114,122); B(-15,-15, 30, 3); B(-14,12, 28, 4)
  c(70,73,80); B(-10,16, 20, 5)
  c(181,148,58); B(-3,21, 6, 4)
  g.pop()
end

-- THE CAMPFIRE: ring of stones, crossed logs, ashy coals, tongues of flame,
-- embers going up and a little smoke. stands on the origin, about 30 wide
local STONES = {{-13,-1}, {-9,1.5}, {-3,2.5}, {4,2.5}, {10,1.5}, {13,-1}}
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
  Fire.flame(0, -2, 8.5, 17, t, 2)
  c(128,124,120); Q(-7,0, -4,-4, 0,-5.5, 4,-4, 7,0)        -- ash
  for i = 0, 3 do
    c(200 + flick(t, i, 5)*55, 70 + flick(t, i + 8, 5)*70, 24); B(-5 + i*3, -2 - (i%2)*2, 2, 1.5)
  end
  for i = 1, #STONES do
    local s = STONES[i]
    local x, y = s[1], s[2]
    c(98,100,104); Q(x-3,y, x-2,y-3, x+2,y-3.4, x+3.2,y-0.5, x+1,y+1.5, x-1.8,y+1.4)
  end
  for i = 0, 4 do -- embers
    local u = (t*0.8 + i*0.21) % 1
    c(255, 150 + i*18, 60, 1 - u)
    B(math.sin(i*2.1 + u*6)*(3 + u*7), -12 - u*30, 1.2, 1.2)
  end
  for i = 0, 2 do -- smoke
    local u = (t*0.32 + i/3) % 1
    c(120,112,116, 0.22*(1 - u))
    local x, y, r = math.sin(t + i*2)*3 + u*6, -24 - u*24, 2 + u*4
    Q(x-r,y, x-r*0.5,y-r*0.8, x+r*0.5,y-r*0.8, x+r,y, x+r*0.5,y+r*0.8, x-r*0.5,y+r*0.8)
  end
end

return Fire
