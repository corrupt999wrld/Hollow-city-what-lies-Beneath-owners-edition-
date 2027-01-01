-- weather over the city: clear, rain, thunder, storm and snow. each turns up at
-- random and lasts a random while. nothing here is saved
local g = love.graphics
local V = require("view")
local Wd = require("world")
local unpack = unpack or table.unpack
local W = {kind="clear", left=0, age=0, level=0, snow=0, wet=0, flash=0, clock=0}

-- shortest and longest each one can last, in seconds
W.LAST = {clear={90, 360}, rain={60, 300}, thunder={60, 300}, storm={45, 300}, snow={90, 360}}
W.CAP = 300 -- no storm runs longer than five minutes
W.NORMAL = 0.55 -- after any spell of weather, the chance it simply clears up
local CHANCE = {{"rain", 36}, {"thunder", 20}, {"storm", 18}, {"snow", 26}} -- the rest
local LOUD = {thunder=true, storm=true} -- never one straight after the other

-- thunder, storms and snow are weather to get out of
local HARSH = {thunder=true, storm=true, snow=true}
W.DRAIN = 5 -- seconds out in it for each point of stamina lost
W.cold = 0
W.LAG = {4, 12} -- seconds out in it before the cold is felt, picked anew each time
W.notice = 0

-- is it bad enough to seek shelter?
function W.harsh() return HARSH[W.kind] == true and W.level > 0 end

-- has the cold got to you yet?
function W.felt() return W.harsh() and W.notice <= 0 end

-- time spent under the open sky in harsh weather. returns the stamina it costs
function W.chill(dt)
  if W.level < 0.5 then return 0 end
  if W.notice > 0 then
    W.notice = W.notice - dt
    return 0
  end
  W.cold = W.cold + dt
  if W.cold < W.DRAIN then return 0 end
  W.cold = W.cold - W.DRAIN
  return 1
end

-- the Thor asks for finer and thicker weather than the 3DS
local thin = rawget(_G, "PORT_WEATHER_LINE")
local dense = rawget(_G, "PORT_WEATHER_DENSITY") or 1

-- three depths of rain and snow: far, middle and near
local COUNT = {rain=56, thunder=46, storm=70, snow=52}
local SHARE = {0.45, 0.35, 0.2}
local FALL = {rain=330, thunder=330, storm=430, snow=34}
local SLIDE = {rain=-80, thunder=-80, storm=-240, snow=-12}
local SPEED = {0.7, 1, 1.35}
local LENGTH = {5, 9, 15}
local ALPHA = {0.36, 0.58, 0.82}
local WIDTH = {0.7, 1, 1.7}
local SPLASH = {rain=9, thunder=7, storm=12}
local DARK = {rain={0.05, 0.08, 0.16, 0.1}, thunder={0.04, 0.05, 0.12, 0.15},
  storm={0.02, 0.03, 0.08, 0.22}, snow={0.7, 0.76, 0.9, 0.05}}
local MIST = {rain=0.07, thunder=0.09, storm=0.15, snow=0.1}
-- cloud colour, and how fast they blow
local SKY = {rain={0.15, 0.16, 0.22, 3}, thunder={0.12, 0.12, 0.19, 7},
  storm={0.08, 0.08, 0.14, 26}, snow={0.3, 0.32, 0.4, 2}}

local layers = {{}, {}, {}} -- each drop is {x, y, its own variation}
for k = 1, 3 do
  for i = 1, math.ceil(78*SHARE[k]*dense) do
    layers[k][i] = {math.random(0, 439), math.random(0, 239), math.random()}
  end
end

-- puddles lie in the same places every time, out on the roads
local puddles, splashes = {}, {}
do
  local seed = 977
  local function rnd() seed = (seed*75 + 74) % 65537; return seed/65537 end
  for _, r in ipairs(Wd.roads) do
    for _ = 1, math.floor(r[3]*r[4]/2600) do
      puddles[#puddles+1] = {r[1] + 8 + rnd()*math.max(1, r[3] - 16),
        r[2] + 8 + rnd()*math.max(1, r[4] - 16), 8 + rnd()*10, rnd()*3}
    end
  end
end

function W.set(kind, secs)
  local r = W.LAST[kind]
  W.kind, W.age, W.level = kind, 0, 0
  W.left = secs or math.random(r[1], r[2])
  if LOUD[kind] then W.left = math.min(W.left, W.CAP) end
  W.strike = math.random(3, 8)
  W.boom = nil
  W.cold = 0
  W.notice = math.random(W.LAG[1], W.LAG[2])
end

function W.pick(was)
  if was ~= "clear" and math.random() < W.NORMAL then return "clear" end
  local total, list = 0, {}
  for _, c in ipairs(CHANCE) do
    if c[1] ~= was and not (LOUD[c[1]] and LOUD[was]) then
      list[#list+1] = c
      total = total + c[2]
    end
  end
  local r = math.random(total)
  for _, c in ipairs(list) do
    r = r - c[2]
    if r <= 0 then return c[1] end
  end
  return "clear"
end

-- when the game is switched on: sometimes dry for a little, sometimes not
function W.start()
  W.snow, W.wet, W.flash = 0, 0, 0
  if math.random(2) == 1 then W.set("clear", math.random(20, 90))
  else W.set(W.pick("clear")) end
end

local function toward(v, want, up, down, dt)
  return v + math.max(-dt/down, math.min(dt/up, want - v))
end

-- a forked bolt, a new shape for every strike
local function fork()
  local x, y = math.random(50, 350), -4
  local main, sides = {x, y}, {}
  for i = 1, 7 do
    x, y = x + math.random(-13, 13), y + math.random(11, 17)
    main[#main+1], main[#main+2] = x, y
    if i == 2 or i == 4 then
      local bx, by, way = x, y, math.random(2) == 1 and 1 or -1
      local b = {bx, by}
      for _ = 1, 3 do
        bx, by = bx + way*math.random(6, 15), by + math.random(4, 12)
        b[#b+1], b[#b+2] = bx, by
      end
      sides[#sides+1] = b
    end
  end
  return {main=main, sides=sides}
end

function W.update(dt)
  W.clock = W.clock + dt
  W.age, W.left = W.age + dt, W.left - dt
  if W.left <= 0 then W.set(W.pick(W.kind)) end
  -- it builds up, and dies away, over six seconds
  W.level = W.kind == "clear" and 0 or math.max(0, math.min(1, W.age/6, W.left/6))
  -- snow settles slowly and melts slowly. rain leaves puddles that dry out
  W.snow = toward(W.snow, W.kind == "snow" and 1 or 0, 40, 40, dt)
  local raining = W.kind == "rain" or LOUD[W.kind]
  W.wet = toward(W.wet, raining and 1 or 0, 30, W.kind == "snow" and 10 or 90, dt)
  local fall, slide = FALL[W.kind], SLIDE[W.kind]
  if fall then
    -- a storm blows in gusts
    W.gust = W.kind == "storm" and 1 + 0.35*math.sin(W.clock*0.9) + 0.15*math.sin(W.clock*2.3) or 1
    local step = math.min(dt, 0.1)
    for k = 1, 3 do
      local list, speed = layers[k], SPEED[k]*step
      for i = 1, #list do
        local p = list[i]
        local v = speed*(0.85 + p[3]*0.3)
        p[1], p[2] = (p[1] + slide*W.gust*v) % 440, (p[2] + fall*v) % 240
      end
    end
  end
  for _, s in ipairs(splashes) do s.age = s.age + dt end
  if LOUD[W.kind] and W.level >= 0.5 then
    W.strike = W.strike - dt
    if W.strike <= 0 then
      local storm = W.kind == "storm"
      W.strike = storm and math.random(4, 12) or math.random(9, 24)
      W.flash, W.bolt = 0.45, storm and fork() or nil
      W.boom = {t=math.random(3, 18)/10, name=storm and "thunder" or "rumble"}
    end
  end
  W.flash = math.max(0, W.flash - dt)
  if W.boom then
    W.boom.t = W.boom.t - dt
    if W.boom.t <= 0 then W.clap, W.boom = W.boom.name, nil end
  end
end

-- SOUND ------------------------------------------------------------
local snd = {}
function W.load()
  for _, k in ipairs({"rain", "roof", "wind", "thunder", "rumble"}) do
    local ok, a = pcall(love.audio.newSource, k..".wav", "static")
    if ok then snd[k] = a end
  end
  for _, k in ipairs({"rain", "roof", "wind"}) do
    if snd[k] then snd[k]:setLooping(true) end
  end
end
local function bed(s, vol)
  if not s then return end
  if vol > 0.02 then
    if not s:isPlaying() then s:play() end
    s:setVolume(vol) -- after play(): the 3DS starts every sound at full volume
  elseif s:isPlaying() then s:stop() end
end
local RAIN = {rain=0.65, thunder=0.6, storm=1}
local WIND = {storm=0.85, snow=0.4}
-- near: 1 out of doors, less through a roof, 0 underground
function W.sound(near)
  local rain = (RAIN[W.kind] or 0)*W.level
  local out = near >= 1
  -- under a roof you hear it drumming overhead instead
  bed(snd.rain, out and rain or 0)
  bed(snd.roof, (not out and near > 0) and rain*0.8 or 0)
  bed(snd.wind, (WIND[W.kind] or 0)*W.level*(out and 1 or near*0.6))
  if W.clap then
    local s = snd[W.clap]
    W.clap = nil
    if s and near > 0 then s:stop(); s:play(); s:setVolume(out and 1 or 0.45) end
  end
end

-- DRAWING ----------------------------------------------------------
-- with a menu, the bag or a face up on the screens there is less room to draw,
-- so the weather thins out (the Thor has room to spare)
function W.busy(yes) W.lite = yes and not thin end

-- on the Thor's sharp screen lines are drawn finer. 1 is the game's usual width
local function fine(k)
  if thin then g.setLineWidth(k and thin*k or 1) end
end
local function amount(k) -- how many of layer k are falling now
  local n = math.floor((COUNT[W.kind] or 0)*SHARE[k]*dense*W.level*(W.lite and 0.5 or 1) + 0.5)
  return math.min(n, #layers[k])
end
local function splashCount()
  if W.lite then return 0 end
  return math.floor((SPLASH[W.kind] or 0)*dense*W.level + 0.5)
end

-- roughly what the weather takes out of the drawing allowance, per eye
function W.cost()
  local n = amount(1) + amount(2) + amount(3)
  local c = W.kind == "snow" and (4*n + 10*amount(3)) or 8*n
  c = c + 36*splashCount() + (W.wet > 0.05 and 180 or 0) + (W.level > 0 and 140 or 0) + (W.felt() and 200 or 0)
  return math.floor(c*0.6)
end

-- storm clouds rolling over, drawn into the sky behind the mountains
function W.clouds(turn, t)
  local c = SKY[W.kind]
  local n = W.level
  if not c or n <= 0 then return end
  g.setColor(c[1], c[2], c[3], 0.6*n) -- the overcast that hides the moon
  g.rectangle("fill", 0, 0, 400, 122)
  for i = 0, 7 do
    local x = (i*271 - turn + t*c[4]*(1 + (i % 3)*0.2)) % 2167 - 130
    if x > -130 and x < 530 then
      local y, w = 8 + (i*31) % 46, 56 + (i*17) % 30
      g.setColor(c[1]*0.7, c[2]*0.7, c[3]*0.75, 0.85*n) -- dark belly
      g.polygon("fill", x-w, y+6, x-w*0.6, y-3, x+w*0.5, y-4, x+w, y+5, x+w*0.55, y+13, x-w*0.5, y+14)
      if not W.lite then
        g.setColor(c[1]*1.35, c[2]*1.35, c[3]*1.35, 0.6*n) -- billows on top, one shape
        g.polygon("fill", x, y-2, x-w*0.6, y-2, x-w*0.35, y-11, x-w*0.02, y-13, x+w*0.1, y-6,
          x+w*0.2, y-9, x+w*0.45, y-8, x+w*0.6, y-1, x-w*0.6, y-2)
      end
    end
  end
end

-- puddles, and the rings where drops hit, lying flat on the street
local ring = {}
function W.ground(eye)
  local wet = W.wet
  local camX, camY, camC, camS = V.cam()
  fine(1.3)
  if wet > 0.05 then
    local shown = 0
    for i = 1, #puddles do
      local p = puddles[i]
      local rx, ry = p[1] - camX, p[2] - camY
      local d = rx*camC + ry*camS
      if d > p[3] + 10 and d < 210 and math.abs(-rx*camS + ry*camC) < d*0.75 then
        local r, n = p[3]*(0.4 + 0.6*wet), 0
        for a = 0, 7 do
          local ang = a*math.pi/4 + p[4]
          local x, y = V.spot(p[1] + math.cos(ang)*r, p[2] + math.sin(ang)*r, eye)
          if not x then n = 0 break end
          ring[n+1], ring[n+2], n = x, y, n + 2
        end
        if n == 16 then
          for j = #ring, 17, -1 do ring[j] = nil end
          g.setColor(0.3, 0.4, 0.66, 0.6*wet)
          g.polygon("fill", unpack(ring))
          g.setColor(0.05, 0.06, 0.12, 0.45*wet) -- the dark lip of the water
          g.line(ring[1], ring[2], ring[3], ring[4], ring[5], ring[6], ring[7], ring[8], ring[9], ring[10])
          local sx, sy, k = V.spot(p[1], p[2], eye)
          if sx then -- the sky shining off the water
            g.setColor(0.68, 0.76, 0.98, (W.flash > 0.1 and 0.95 or 0.55)*wet)
            local half = r*k*0.55
            g.line(sx - half, sy - 1, sx + half*0.4, sy - 1)
          end
          shown = shown + 1
          if shown == (W.lite and 3 or 6) then break end
        end
      end
    end
  end
  local want = splashCount()
  if eye <= 0 then -- a used-up splash starts again somewhere in front of you
    for i = 1, want do
      local s = splashes[i]
      if not s then s = {age=1, life=0}; splashes[i] = s end
      if s.age >= s.life then
        local far = 24 + math.random()*150
        local side = (math.random() - 0.5)*1.3*far
        s.x, s.y = camX + camC*far - camS*side, camY + camS*far + camC*side
        s.age, s.life = math.random()*0.1, 0.25 + math.random()*0.2
      end
    end
  end
  for i = 1, math.min(want, #splashes) do
    local s = splashes[i]
    local t = s.age/s.life
    local sx, sy, k = V.spot(s.x, s.y, eye)
    if sx and t < 1 and sx > -20 and sx < 420 then
      local rx = math.min(14, (0.5 + 2.2*t)*k)
      local ry = math.max(0.6, rx*0.3)
      g.setColor(0.72, 0.78, 0.95, 0.75*(1 - t))
      g.line(sx-rx, sy, sx-rx*0.5, sy-ry, sx+rx*0.5, sy-ry, sx+rx, sy,
        sx+rx*0.5, sy+ry, sx-rx*0.5, sy+ry, sx-rx, sy)
      if t < 0.5 then -- two droplets jump up
        local h, q = math.min(9, math.sin(t*2*math.pi)*1.3*k), math.max(1, math.min(3, k*0.22))
        g.rectangle("fill", sx - rx*0.6, sy - h, q, q)
        g.rectangle("fill", sx + rx*0.5, sy - h*0.7, q, q)
      end
    end
  end
  fine()
end

-- a near flake is one six-pointed star: its middle, then round the edge
local CORNER, star = {}, {}
for j = 0, 11 do
  local r = j % 2 == 0 and 1.15 or 0.36
  CORNER[j*2+1], CORNER[j*2+2] = math.cos(j*math.pi/6)*r, math.sin(j*math.pi/6)*r
end
local function flake(x, y, r, a)
  local ca, sa = math.cos(a)*r, math.sin(a)*r
  star[1], star[2] = x, y
  for j = 1, 23, 2 do
    local u, v = CORNER[j], CORNER[j+1]
    star[j+2], star[j+3] = x + u*ca - v*sa, y + u*sa + v*ca
  end
  star[27], star[28] = star[3], star[4]
  g.polygon("fill", unpack(star))
end

local function snowfall(eye)
  local clock = W.clock
  local small = thin and 0.65 or 1
  for k = 1, 3 do
    local list, n = layers[k], amount(k)
    g.setColor(0.93, 0.95, 1, k == 1 and 0.6 or k == 2 and 0.85 or 0.97)
    local depth = eye*(2 - k)*1.5
    for i = 1, n do
      local p = list[i]
      local x = p[1] - 20 + math.sin(clock*(0.9 + p[3]) + i)*(2 + k*2) + depth
      local y = p[2]
      if k == 3 and not W.lite then -- near flakes show their six arms, turning as they fall
        flake(x, y, (2 + p[3]*1.8)*(thin and 0.8 or 1), clock*(p[3] - 0.5)*2 + i)
      else
        local s = (k == 1 and 1 or 1.6 + p[3])*small
        g.rectangle("fill", x, y, s, s)
      end
    end
  end
end

local function rainfall(eye)
  local lean = (W.kind == "storm" and 0.6 or 0.24)*(W.gust or 1)
  local stretch = W.kind == "storm" and 1.3 or 1
  for k = 1, 3 do
    local list, n = layers[k], amount(k)
    fine(WIDTH[k])
    g.setColor(0.66, 0.73, 0.94, ALPHA[k])
    local len = LENGTH[k]*stretch
    local depth = eye*(2 - k)*1.5
    for i = 1, n do
      local p = list[i]
      local x, y, s = p[1] - 20 + depth, p[2], 0.8 + p[3]*0.4
      g.line(x, y, x - len*s*lean, y + len*s)
    end
  end
  fine()
end

local function bolt(eye)
  local b = W.bolt
  if not b then return end
  local function stroke(pts) -- a soft glow either side of a white core
    g.setColor(0.6, 0.66, 1, 0.4)
    g.push(); g.translate(-1.6, 0); g.line(unpack(pts)); g.translate(3.2, 0); g.line(unpack(pts)); g.pop()
    g.setColor(0.97, 0.98, 1)
    g.line(unpack(pts))
  end
  g.push(); g.translate(eye*4, 0) -- as far off as the mountains
  stroke(b.main)
  for _, side in ipairs(b.sides) do stroke(side) end
  g.pop()
end

-- everything in the air, drawn over the view
function W.draw(eye)
  local k = W.kind
  if W.level > 0 then
    local mist = MIST[k]
    if mist then -- haze lying along the far end of the street, thickest at eye level
      local m = mist*W.level*0.3
      g.setColor(k == "snow" and 0.8 or 0.45, k == "snow" and 0.84 or 0.52, k == "snow" and 0.95 or 0.72, m*1.6)
      for i = 1, 5, 2 do g.rectangle("fill", 0, 121 - i*6, 400, i*10) end
    end
    local d = DARK[k]
    if d then
      g.setColor(d[1], d[2], d[3], d[4]*W.level)
      g.rectangle("fill", 0, 0, 400, 240)
    end
    if k == "snow" then snowfall(eye) else rainfall(eye) end
  end
  -- lightning: two quick flickers, brightest at the top of the sky
  local f = W.flash
  if f > 0.3 or (f > 0.08 and f < 0.18) then
    g.setColor(0.72, 0.76, 1, 0.24)
    g.rectangle("fill", 0, 0, 400, 240)
    g.setColor(0.72, 0.76, 1, 0.2)
    g.rectangle("fill", 0, 0, 400, 118)
    if not W.lite then bolt(eye) end
  end
end

-- the warning on the top screen: an iron plaque with icicles hanging off it
local ICE = {{12, 8}, {40, 6}, {70, 10}, {102, 7}, {133, 11}, {165, 6}}
-- the frost mark at each end of the plaque, one six-pointed star
local frost = {}
local function mark(x, y)
  frost[1], frost[2] = x, y
  for j = 0, 12 do
    local r, a = j % 2 == 0 and 7.5 or 1.8, j*math.pi/6 - math.pi/2
    frost[j*2+3], frost[j*2+4] = x + math.cos(a)*r, y + math.sin(a)*r
  end
  g.polygon("fill", unpack(frost))
end
function W.warn()
  if not W.felt() then return end
  local x, y, w, h = 112, 5, 176, 34
  local glow = 0.5 + 0.5*math.sin(W.clock*4)
  g.setColor(0.03, 0.03, 0.04); g.rectangle("fill", x - 2, y - 2, w + 4, h + 4)
  g.setColor(0.55, 0.43, 0.14); g.rectangle("fill", x - 1, y - 1, w + 2, h + 2)
  g.setColor(0.11, 0.09, 0.11); g.rectangle("fill", x + 1, y + 1, w - 2, h - 2)
  g.setColor(0.35 + 0.35*glow, 0.07, 0.09) -- a blood red trim that smoulders
  g.rectangle("fill", x + 3, y + 3, w - 6, 1); g.rectangle("fill", x + 3, y + h - 4, w - 6, 1)
  g.setColor(0.71, 0.58, 0.23) -- studs
  g.rectangle("fill", x - 2, y - 2, 4, 4); g.rectangle("fill", x + w - 2, y - 2, 4, 4)
  g.rectangle("fill", x - 2, y + h - 2, 4, 4); g.rectangle("fill", x + w - 2, y + h - 2, 4, 4)
  if not W.lite then
    g.setColor(0.6, 0.76, 0.93, 0.95)
    for i = 1, #ICE do
      local ix, d = x + ICE[i][1], ICE[i][2]
      g.polygon("fill", ix - 3, y + h + 1, ix + 3, y + h + 1, ix, y + h + 1 + d)
    end
    g.setColor(0.66, 0.82, 0.98, 0.7 + 0.3*glow)
    mark(x + 16, y + h/2); mark(x + w - 16, y + h/2)
  end
  g.setColor(0.9, 0.75, 0.29); g.printf("YOU ARE COLD!", x, y + 4, w, "center")
  g.setColor(0.86, 0.34, 0.3); g.printf("Seek shelter.", x, y + 18, w, "center")
end

return W
