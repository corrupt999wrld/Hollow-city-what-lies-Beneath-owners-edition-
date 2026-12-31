-- hands, talk box and portrait
local g = love.graphics
local unpack = unpack or table.unpack
local A = require("art")
local Swords = require("swords")
local Pix = require("pix")
local Loot = require("loot")
local Art = require("pixels")
local Wares = require("wares")
local Flasks = require("flasks")
local X = {}
local sl, dr, time, bob = 0, 0, 0, 0
local drink = nil -- what is going down, while it goes down
local DRINK_TIME = 1.6
local function c(r, gr, b, a) g.setColor(r/255, gr/255, b/255, a or 1) end
function X.slash() if sl <= 0 then sl = 0.35 end end
function X.drink(it) dr, drink = 1, it end
function X.update(dt) time, sl, dr = time + dt, sl - dt, dr - dt/DRINK_TIME end
function X.step(dt) bob = bob + dt*9 end

-- YOUR HANDS -------------------------------------------------------
local HS = 1.25 -- screen size of one pixel of the hand art
local function stamp(name) Pix.stand(name, HS, 0, 0, 0.3) end
local function Q(...) g.polygon("fill", ...) end
local function B(x, y, w, h) g.rectangle("fill", x, y, w, h) end

-- the buckled leather sleeve: smooth shapes, so it costs almost nothing
local function sleeve()
  c(14,10,11); Q(-15,9, 19,8, 47,78, -12,78, -17,22)
  c(62,43,29); Q(-13,11, 17,10, 44,76, -10,76, -15,22)
  c(92,66,44); Q(-12,14, -4,14, 6,76, -7,76, -14,23)
  c(42,28,18); Q(9,11, 17,10, 44,76, 26,76)
  for i, v in ipairs({27, 46}) do
    local a, z = -13 - i, 25 + i*7
    c(34,22,14); Q(a,v-1, z,v-5, z+3,v+4, a+1,v+7)
    c(122,86,50); Q(a,v, z,v-4, z+1,v-2, a,v+2)
    c(188,150,64); B(-3, v-4, 11, 11)
    c(34,22,14); B(0, v-1, 5, 5)
  end
  c(240,206,104)
  for _, v in ipairs({20, 37, 61}) do B(-10 + v*0.12, v, 3, 3); B(9 + v*0.33, v-3, 3, 3) end
  c(106,80,32); Q(-15,8, 19,7, 21,16, -16,17)
  c(176,138,56); Q(-15,8, 19,7, 20,12, -15,13)
  c(240,206,104); B(-12, 9, 3, 3); B(0, 9, 3, 3); B(12, 9, 3, 3)
end
local function fist() sleeve(); stamp("h_fist") end
local function openHand() sleeve(); stamp("h_open") end

-- CUPS AND BOTTLES -------------------------------------------------
local CUP = {coffee="c_mug", beer="c_tankard", mead="c_tankard", ale="c_horn", wine="c_goblet", cider="c_cider"}
local GLASS = {heal="c_flask", sta="f_sta", atk="f_atk", cure="c_flask", oil="c_vial"}
local function vessel(it) return GLASS[it.type] or (it.type == "drink" and CUP[it.cup]) end
-- how far up out of the fist each one stands, so you can see what you hold
local LIFT = {c_mug=14, c_tankard=14, c_horn=10, c_goblet=12, c_cider=13, c_flask=16, c_vial=15, f_sta=19, f_atk=18}
local function isElixir(it) return it.type == "atk" or it.type == "sta" end
local function lift(it) return LIFT[vessel(it)] or 0 end

-- the inside of each bottle, so the liquid can drain out of it
local round = {}
for i = 0, 11 do
  local a = i*math.pi/6
  round[#round+1], round[#round+2] = math.cos(a)*14.5, -2 + math.sin(a)*14.5
end
local INSIDE = {
  heal = {round, 12.5, -16.5, {168,14,24}},
  oil = {{-5.5,-26, 5.5,-26, 5.5,10, 3.5,14, 0,15, -3.5,14, -5.5,10}, 15, -26, {142,94,190}},
}
INSIDE.cure = {round, 12.5, -16.5, {206,226,200}}
-- the part of a shape below the line y = top
local function below(shape, top)
  local out, n = {}, #shape/2
  for i = 1, n do
    local ax, ay = shape[i*2-1], shape[i*2]
    local j = i % n + 1
    local bx, by = shape[j*2-1], shape[j*2]
    if ay >= top then out[#out+1], out[#out+2] = ax, ay end
    if (ay >= top) ~= (by >= top) then
      out[#out+1], out[#out+2] = ax + (bx - ax)*(top - ay)/(by - ay), top
    end
  end
  return out
end
-- a cup or bottle with its grip point at the origin. full = 1 to 0
local function drawVessel(it, full, open)
  if isElixir(it) then
    g.push(); g.translate(0, -lift(it)); g.scale(1.25, 1.25)
    Flasks.draw(it.type, it.n or 1, full, open, time); g.pop()
    return
  end
  local glass = INSIDE[it.type]
  g.push(); g.translate(0, -lift(it))
  if glass and full > 0.03 then
    local top = glass[2] - (glass[2] - glass[3])*0.82*full
    local q = below(glass[1], top)
    if #q >= 6 then
      local k = glass[4]
      c(k[1], k[2], k[3]); Q(unpack(q))
      c(255,255,255, 0.45); B(-5, top, 10, 1.5)
    end
  end
  stamp(vessel(it))
  g.pop()
end

-- left hand, holding what you have out
local function offHand(eye, bx, by, it, low)
  local x, y = 94 - bx - eye*6, 196 + by
  if low then x, y = x + 18, y + 18 end
  if it.type == "weapon" and not it.bow then -- a second blade, gripped like the first
    g.push(); g.translate(x - 4, y + 16); g.scale(-1, 1); g.rotate(-0.3)
    Swords.held(it.look, -24); fist(); Swords.pommel(it.look, -24); g.pop()
    return
  end
  g.push(); g.translate(x, y); g.scale(-1, 1); g.rotate(-0.12)
  g.push(); g.translate(7, 6); sleeve(); g.pop()
  stamp("h_holdb"); g.pop()
  g.push(); g.translate(x, y - 2)
  if vessel(it) then drawVessel(it, 1)
  else g.translate(0, -12); g.scale(2.3, 2.3); X.icon(it, 0, 0) end
  g.pop()
  g.push(); g.translate(x, y); g.scale(-1, 1); g.rotate(-0.12); stamp("h_holdf"); g.pop()
end

-- DRINKING: up to your mouth, tip it back, down again. every drink has
-- its own way of going down
local function ramp(t, a, z) return math.max(0, math.min(1, (t - a)/(z - a))) end
local TIP = {coffee=0.55, beer=1.15, mead=1.15, ale=1.9, wine=0.85, cider=1.05, heal=1.75, sta=1.75, atk=1.75, cure=1.75, oil=1.75}

-- EATING: up to your mouth, three bites, crumbs everywhere
local function eatScene(eye, it)
  local t = 1 - dr
  local up = math.min(ramp(t, 0, 0.22), 1 - ramp(t, 0.84, 1))
  up = up*up*(3 - 2*up)
  local bites = t > 0.7 and 3 or t > 0.52 and 2 or t > 0.34 and 1 or 0
  local chew = t > 0.34 and t < 0.84 and math.sin(time*18)*3 or 0
  local x, y = 96 + up*92 - eye*3, 272 - up*92 + chew
  g.push(); g.translate(x, y)
  g.push(); g.scale(-1, 1); g.translate(7, 8); sleeve(); g.pop()
  g.scale(1.3, 1.3)
  g.push(); g.scale(-1, 1); stamp("h_holdb"); g.pop()
  if bites < 3 then
    g.push(); g.translate(0, -18); g.scale(2.4 - bites*0.55, 2.4 - bites*0.55)
    Wares.icon(it.ware, 0, 0); g.pop()
  end
  g.push(); g.scale(-1, 1); stamp("h_holdf"); g.pop()
  g.pop()
  if bites > 0 then -- crumbs
    for i = 1, 7 do
      local u = (t*3.2 + i*0.143)%1
      if it.hp then c(232,184,100, 1 - u) else c(150,60,38, 1 - u) end
      B(x - 26 + (i*37)%56 + u*(i%2 == 0 and 14 or -14), y - 52 + u*u*70, 3, 3)
    end
  end
end
-- ELIXIRS: lift it up and look, thumb the stopper off, head back and
-- drain it, then fling the empty away. ATK burns, stamina runs like wind
local function ease(u) return u*u*(3 - 2*u) end
local function edges(k, a)
  c(k[1], k[2], k[3], a)
  B(0,0,400,8); B(0,232,400,8); B(0,8,8,224); B(392,8,8,224)
  c(k[1], k[2], k[3], a*0.45)
  B(8,8,384,9); B(8,223,384,9); B(8,17,9,206); B(383,17,9,206)
end

local function fury(n, u) -- ATK: a heartbeat, claw marks, embers
  local f = Flasks.ATK[n]
  local k = {math.min(255, f[1]*255 + 70), f[2]*255, f[3]*255}
  local beat = math.max(0, math.sin(u*math.pi*5))*(1 - u)
  edges(k, 0.2*(1 - u) + beat*0.5)
  local claws = 1 + math.floor(n/4)
  for j = 1, claws do
    local v = ramp(u, 0.1 + j*0.13, 0.3 + j*0.13)
    if v > 0 and u < 0.85 then
      local sx, dir = j % 2 == 0 and 330 or 70, j % 2 == 0 and -1 or 1
      for i = 0, 2 do
        local x1, y1 = sx + i*20*dir, 28 + j*14 + i*4
        local x2, y2 = x1 + dir*70*v, y1 + 110*v
        c(255, 228, 200, (1 - u)*0.9); Q(x1, y1, x1 + 3, y1 - 2, x2, y2)
        c(k[1], k[2], k[3], (1 - u)*0.8); Q(x1 + 3, y1 + 1, x1 + 7, y1, x2 + 2, y2)
      end
    end
  end
  for i = 1, 8 + n do
    local v = (u*1.8 + i*0.093)%1
    local px, py = 14 + (i*89)%372, 244 - v*(90 + n*9)
    c(255, 90 + (i%4)*40, 30, (1 - v)*(1 - u*0.6)); Q(px - 3, py, px, py - 9, px + 3, py, px, py + 3)
  end
end

local function breeze(n, u) -- stamina: gusts and leaves lifting off the ground
  local f = Flasks.STA[n]
  local k = {f[1]*255 + 40, math.min(255, f[2]*255 + 60), f[3]*255 + 40}
  edges(k, 0.34*math.sin(u*math.pi))
  g.setLineWidth(2)
  for i = 0, 3 + math.floor(n/3) do
    local v = (u*1.7 + i*0.173)%1
    local bx, by = 30 + (i*113)%340, 250 - v*230
    c(226, 255, 222, math.sin(v*math.pi)*(1 - u)*0.85)
    g.line(bx, by + 44, bx + 11, by + 28, bx + 7, by + 14, bx - 3, by + 9, bx - 8, by + 15)
  end
  g.setLineWidth(1)
  for i = 1, 10 + n do
    local v = (u*1.3 + i*0.077)%1
    local a = v*7 + i*2.4
    local px, py = 200 + math.cos(a)*(60 + (i*29)%130), 244 - v*210 + math.sin(a)*14
    c(k[1], k[2], k[3], (1 - v)*(1 - u*0.4))
    local dx, dy = math.cos(a*2)*6, math.sin(a*2)*6
    Q(px - dx, py - dy, px + dy*0.45, py - dx*0.45, px + dx, py + dy, px - dy*0.45, py + dx*0.45)
  end
end

local function elixirScene(eye, it)
  local t, n = 1 - dr, it.n or 1
  local atk = it.type == "atk"
  local up = ease(math.min(ramp(t, 0, 0.17), 1 - ramp(t, 0.82, 1)))
  local tip = ease(math.min(ramp(t, 0.33, 0.45), 1 - ramp(t, 0.68, 0.75)))
  local full = 1 - ramp(t, 0.42, 0.68)
  local x, y = 96 + up*100 - eye*3 - tip*14, 276 - up*102 - tip*8
  if t < 0.33 then x = x + math.sin(t*34)*3*up end -- swirl it
  if atk and t > 0.68 and t < 0.86 then -- it hits hard: your hand shakes
    x, y = x + math.sin(time*47)*4, y + math.cos(time*41)*3
  end
  local gulp = tip >= 1 and math.sin(time*(atk and 17 or 9)) or 0
  local a = tip*1.85 + gulp*(atk and 0.11 or 0.05)
  y = y + gulp*(atk and 4 or 2)
  local open, gone = t > 0.26, t > 0.75

  g.push(); g.translate(x, y)
  g.push(); g.scale(-1, 1); g.rotate(-a*0.3); g.translate(7, 6); sleeve(); g.pop()
  g.rotate(a); g.scale(1.3, 1.3)
  g.push(); g.scale(-1, 1); stamp("h_holdb"); g.pop()
  if not gone then drawVessel(it, full, open) end
  g.push(); g.scale(-1, 1); stamp("h_holdf"); g.pop()
  g.pop()

  if t < 0.26 and up > 0.7 then -- a glint runs up the glass
    local u = ramp(t, 0.12, 0.26)
    local gx, gy = x - 8 + u*14, y - 4 - u*44
    c(255,255,255, math.sin(u*math.pi)); B(gx - 1, gy - 9, 3, 20); B(gx - 9, gy - 1, 19, 3)
  end
  if open and t < 0.6 then -- the stopper spins away
    local u = ramp(t, 0.26, 0.6)
    g.push(); g.translate(x + u*84, y - 62 - math.sin(u*math.pi*0.85)*70 + u*u*60); g.rotate(u*13); g.scale(1.5, 1.5)
    g.translate(0, 19); Flasks.stopper(it.type, n); g.pop()
  end
  if gone and t < 0.96 then -- throw the empty down
    local u = ramp(t, 0.75, 0.96)
    g.push(); g.translate(x - 20 - u*150, y - 34 - math.sin(u*math.pi)*52 + u*u*140)
    g.rotate(a - u*8); g.scale(1.6, 1.6); Flasks.draw(it.type, n, 0, true, time); g.pop()
  end
  if t > 0.56 then
    local u = ramp(t, 0.56, 1)
    if atk then fury(n, u) else breeze(n, u) end
  end
end

local function drinkScene(eye)
  local it = drink
  if it.type == "food" then return eatScene(eye, it) end
  if isElixir(it) then return elixirScene(eye, it) end
  local t = 1 - dr
  local kind = it.type == "drink" and it.cup or it.type
  local up = math.min(ramp(t, 0, 0.2), 1 - ramp(t, 0.82, 1))
  up = up*up*(3 - 2*up)
  local tipAt = (kind == "coffee" or kind == "wine") and 0.48 or 0.3
  local tip = math.min(ramp(t, tipAt, tipAt + 0.16), 1 - ramp(t, 0.72, 0.84))
  local x, y = 96 + up*88 - eye*3, 272 - up*84
  if kind == "wine" and t > 0.2 and t < 0.48 then -- swirl it first
    local u = ramp(t, 0.2, 0.48)
    x, y = x + math.sin(u*math.pi*4)*10, y + (1 - math.cos(u*math.pi*4))*4
  elseif kind == "ale" then y = y - tip*16
  end
  local gulp = tip >= 1 and math.sin(time*16) or 0
  local a = tip*TIP[kind] + gulp*0.07
  y = y + gulp*3
  g.push(); g.translate(x, y)
  g.push(); g.scale(-1, 1); g.rotate(-a*0.3); g.translate(7, 6); sleeve(); g.pop()
  g.rotate(a); g.scale(1.3, 1.3)
  g.push(); g.scale(-1, 1); stamp("h_holdb"); g.pop()
  drawVessel(it, 1 - ramp(t, 0.38, 0.72))
  local up2 = lift(it)
  g.push(); g.translate(0, -up2)
  if kind == "beer" or kind == "mead" then -- a head of foam
    if kind == "mead" then c(240,196,80) else c(240,236,220) end
    for i = -2, 2 do g.circle("fill", i*5.5, -30 - (i%2)*2 + tip*3, 5.5) end
  elseif kind == "ale" then
    c(240,232,206); for i = -1, 1 do g.circle("fill", 2 + i*7, -40 + math.abs(i)*2, 5) end
  end
  g.pop()
  g.push(); g.scale(-1, 1); stamp("h_holdf"); g.pop()
  g.pop()

  if kind == "coffee" and t < 0.6 and up > 0.4 then -- steam, and you blow on it
    local blow = ramp(t, 0.26, 0.4)*14
    g.setLineWidth(3)
    for i = -1, 1 do
      local sx, sy = x + i*9 - 2, y - 40 - up2
      local w = math.sin(time*5 + i*2)*4
      c(235,228,215, 0.45)
      g.line(sx, sy, sx + w - blow*0.4, sy - 9, sx - w - blow, sy - 19, sx + w - blow*2, sy - 28)
    end
    g.setLineWidth(1)
  elseif (kind == "beer" or kind == "mead" or kind == "ale") and tip > 0.6 then -- it drips
    for i = 1, 4 do
      local u = (time*1.7 + i*0.27)%1
      c(240,232,206, 1 - u); g.circle("fill", x + 26 + i*5 + u*8, y - 22 - up2 + u*u*46, 3.5 - u*2)
    end
  elseif kind == "cider" and up > 0.6 then -- bubbles
    for i = 1, 6 do
      local u = (time*1.3 + i*0.19)%1
      c(255,222,120, 1 - u); g.circle("line", x + 12 + math.sin(i*2.6)*26, y - 24 - up2 - u*48, 2 + (i%3))
    end
  elseif kind == "wine" and tip > 0.2 then -- the light catches the silver
    local u = math.abs(math.sin(time*5))
    c(255,250,235, u); B(x - 22, y - 46 - up2, 2, 14); B(x - 28, y - 40 - up2, 14, 2)
  end
  local glass = INSIDE[it.type]
  if glass then
    if t > 0.14 and t < 0.6 then -- the cork pops off
      local u = ramp(t, 0.14, 0.6)
      g.push(); g.translate(x + u*96, y - 46 - up2 - math.sin(u*math.pi*0.8)*66 + u*u*40); g.rotate(u*11)
      stamp("c_cork"); g.pop()
    end
    local k = glass[4]
    if t > 0.55 then -- and you feel it: sparks, and a glow at the edges
      local u = ramp(t, 0.55, 1)
      for i = 1, 14 do
        local v = (u*1.6 + i*0.071)%1
        c(k[1] + 50, k[2] + 50, k[3] + 50, (1 - v)*(1 - u*0.5))
        local px, py = 40 + (i*97)%320, 236 - v*150
        B(px, py, 3, 9); B(px - 3, py + 3, 9, 3)
      end
      c(k[1], k[2], k[3], 0.5*math.sin(u*math.pi))
      B(0,0,400,9); B(0,231,400,9); B(0,9,9,222); B(391,9,9,222)
    end
  elseif kind == "coffee" and t > 0.74 then -- quick feet
    local u = ramp(t, 0.74, 1)
    c(255,236,190, math.sin(u*math.pi)*0.7); g.setLineWidth(2)
    for i = 0, 5 do
      local yy = 30 + i*30
      g.line(0, yy, 30 + u*50 + (i%2)*18, yy + (120 - yy)*0.16)
      g.line(400, yy + 9, 370 - u*50 - (i%2)*18, yy + 9 + (120 - yy)*0.16)
    end
    g.setLineWidth(1)
  end
end

function X.hands(eye, w, ammo, off, low) -- low: in a fight
  local bx, by = math.cos(bob/2)*4 - eye*3, math.abs(math.sin(bob/2))*6
  local bow = w and w.bow
  local p = sl > 0 and 1 - sl/0.35 or 0
  local swing = bow and 0 or p
  local busy = dr > 0 and drink ~= nil -- drinking: your other hand drops out of the way
  local drop = busy and math.min(1, (1 - dr)*5, dr*5)*56 or 0
  if not w then
    local jab = math.sin(p*math.pi)
    g.push(); g.translate(304 + bx - jab*90, 212 + by - jab*45 + drop); g.rotate(-0.2); openHand(); g.pop()
    if busy then drinkScene(eye)
    elseif off then offHand(eye, bx, by, off, low)
    else g.push(); g.translate(96 - bx - eye*6, 212 + by); g.scale(-1, 1); g.rotate(-0.2); openHand(); g.pop() end
    return
  end
  g.push()
  -- in a fight your weapon sits low and to the side, so the monsters show
  local fx, fy = 0, 0
  if low and bow then fx, fy = 52, 30 elseif low and w then fx, fy = 30, 20 end
  local packed = low == 4 and not bow -- four of them: a smaller blade, further out
  if packed then fx = fx + 14 end
  g.translate(312 + bx - swing*170 - (bow and 60 or 0) + fx, 214 + by + p*20 + fy + drop)
  g.rotate(bow and -0.45 or sl > 0 and 0.7 - p*2.3 or -0.35)
  if packed then g.scale(0.72, 0.72) end
  if bow then
    c(90,56,28); g.rectangle("fill", -8, -90, 16, 100)
    c(60,62,70); g.setLineWidth(8); g.line(-55,-60, -30,-82, 0,-90, 30,-82, 55,-60)
    c(220,220,200); g.setLineWidth(2); g.line(-55,-60, 0, ammo and -40 or -70, 55,-60); g.setLineWidth(1)
    if ammo then
      if ammo == "parrows" then c(90,200,60) else c(200,205,215) end
      g.rectangle("fill", -2, -105, 4, 65); g.polygon("fill", -7,-103, 0,-119, 7,-103)
    end
  elseif w then
    Swords.held(w.look, -24)
  end
  fist()
  if w and not bow then Swords.pommel(w.look, -24) end
  g.pop()
  if sl > 0 and bow then
    c(230,230,210); g.setLineWidth(3); g.line(215 - p*15 + fx, 150 - p*30 + fy, 204 - p*4 + fx, 128 - p*8 + fy); g.setLineWidth(1)
  elseif sl > 0 and w then
    c(255,255,255, sl*2.5); g.setLineWidth(5)
    g.line(350,80, 290,70, 220,95, 160,140, 130,185); g.setLineWidth(1)
  end
  if busy then drinkScene(eye)
  elseif off then offHand(eye, bx, by, off, low) end
end

-- animated portraits, 68x68
local faces = {}
local function box(x, y, r, gr, b) c(r, gr, b); g.rectangle("fill", x, y, 68, 68) end
local function R(x, y, w, h) g.rectangle("fill", x, y, w, h) end
local function P(...) g.polygon("fill", ...) end
local function O(x, y, r) g.circle("fill", x, y, r) end
-- breathing, plus a nod on every word while talking
local nod = 0
local function breathe() return math.sin(time*2)*1.2 + nod end

function faces.knight(x, y, talking)
  box(x, y, 34, 12, 16)
  local b = breathe()
  local open = talking and 3 or 0
  c(96,100,110); P(x+2,y+68, x+14,y+50, x+54,y+50, x+66,y+68)
  c(170,22,22); P(x,y+68, x+4,y+52, x+24,y+46, x+22,y+68); P(x+24,y+46, x+46,y+52, x+30,y+60)
  c(120,12,16); P(x+4,y+52, x+24,y+54, x+10,y+68, x,y+68)
  c(150,156,168); O(x+35, y+25+b, 20); R(x+15, y+24+b, 40, 18)
  c(225,230,238); O(x+27, y+15+b, 5); O(x+25, y+17+b, 3)
  c(110,116,128); P(x+17,y+34+b+open, x+56,y+34+b+open, x+50,y+52+b+open, x+36,y+58+b+open, x+22,y+50+b+open)
  c(12,12,16); R(x+18, y+29+b, 38, 4+open)
  for i = 0, 4 do R(x+26+i*5, y+39+b+open, 2, 10) end
  c(200,205,215); R(x+15, y+25+b, 42, 2); R(x+36, y+29+b, 2, 4)
  if time % 3 > 0.15 then c(255,190,90); R(x+26, y+30+b, 3, 2); R(x+45, y+30+b, 3, 2) end
  c(170,22,22); P(x+35,y+6+b, x+52,y+1+b, x+44,y+10+b)
end

-- townsfolk portraits are pixel art in layers, so they can blink and talk
local function has(name) return Art[name] ~= nil end
local function pixelFace(who, bg, behind, over)
  local p = "p_"..who.."_"
  return function(x, y, talking)
    local b = math.floor(breathe()*0.5 + 0.5) -- whole pixels keep it crisp
    box(x, y, bg[1], bg[2], bg[3])
    if behind then behind(x, y) end
    Pix.blit(p.."body", x, y, 1)
    Pix.blit(p.."head", x, y + b, 1)
    if has(p.."beard") then Pix.blit(p.."beard", x, y + b + (talking and 2 or 0), 1) end
    if has(p.."tache") then Pix.blit(p.."tache", x, y + b, 1) end
    if time % 3 <= 0.14 then Pix.blit(p.."blink", x, y + b, 1) end
    if talking then Pix.blit(p.."mouth", x, y + b, 1) end
    if over then over(x, y) end
  end
end

-- the smith stands by his forge
faces.dwarf = pixelFace("dwarf", {38,20,14}, function(x, y)
  local glow = 0.16 + 0.06*math.sin(time*7)
  g.setColor(1, 0.45, 0.1, glow); O(x+56, y+38, 12); R(x, y+52, 68, 16); O(x+57, y+40, 7)
end)
-- embers drift up past the King
faces.king = pixelFace("king", {34,10,16}, nil, function(x, y)
  for i = 0, 8 do
    local u = (time*0.3 + i*0.113) % 1
    c(255, 140 + (i % 3)*45, 60, 1 - u)
    R(x + 4 + (i*29) % 60 + math.sin(time*2 + i)*2, y + 64 - u*60, i % 3 == 0 and 2 or 1, i % 3 == 0 and 2 or 1)
  end
end)
faces.peasant = pixelFace("peasant", {28,24,20})
faces.peasantf = pixelFace("peasantf", {30,22,26})
faces.barkeep = pixelFace("barkeep", {58,34,16})
faces.royal1 = pixelFace("royal1", {30,16,40})
faces.royal2 = pixelFace("royal2", {18,32,24})
faces.royal3 = pixelFace("royal3", {16,22,44})
faces.royal4 = pixelFace("royal4", {40,12,16})
faces.folk1 = pixelFace("folk1", {34,26,18})
faces.folk2 = pixelFace("folk2", {36,26,30})
faces.folk3 = pixelFace("folk3", {20,28,36})
faces.folk4 = pixelFace("folk4", {20,30,22})

faces.ork = pixelFace("ork", {16,22,16})
-- motes of green witch-light float past Morvane
faces.wizard = pixelFace("wizard", {14,30,34}, nil, function(x, y)
  for i = 0, 5 do
    local u = (time*0.35 + i*0.17)%1
    c(154, 255, 216, 1 - u)
    R(x + 5 + (i*23)%58 + math.sin(time*2 + i)*3, y + 62 - u*56, 2, 2)
  end
end)
-- notes drift about the bard while he talks
faces.bard = pixelFace("bard", {40,18,40}, nil, function(x, y)
  for i = 0, 2 do
    local u = (time*0.4 + i/3)%1
    local nx, ny = x + 4 + i*4 + math.sin(time*2 + i*2)*3, y + 52 - u*40
    c(255,214,110, 1 - u); R(nx, ny, 3, 2); R(nx + 2, ny - 5, 1, 6); R(nx + 3, ny - 5, 2, 1)
  end
end)
-- the talk box, on the bottom screen: face, name and the words so far.
-- beat = how far through the current word (nil when quiet)
function X.talk(name, shown, face, beat, y, h)
  A.frame(8, y, 304, h)
  nod = beat and math.sin(beat*math.pi)*3 or 0
  faces[face or "knight"](13, y + 5, beat ~= nil and beat < 0.65)
  nod = 0
  c(140,109,35); g.rectangle("line", 12, y + 4, 70, 70) -- frame on top of the portrait
  c(255,225,26); g.print(name, 90, y + 4)
  c(255,255,255); g.printf(shown, 90, y + 20, 218, "left")
end

function X.icon(it, x, y)
  if it.ware then Wares.icon(it.ware, x, y)
  elseif it.type == "loot" then Loot.icon(it.look, x, y)
  elseif it.cup == "coffee" then -- a clay mug, steaming
    c(90,52,32); g.setLineWidth(3); g.line(x-7,y-3, x-13,y-1, x-13,y+7, x-7,y+9); g.setLineWidth(1)
    c(110,60,36); g.rectangle("fill", x-8, y-6, 17, 20); c(216,196,156); g.rectangle("fill", x-8, y, 17, 5)
    c(28,12,6); g.rectangle("fill", x-6, y-6, 13, 3)
    c(235,228,215); g.line(x-3,y-9, x-1,y-12, x-3,y-15); g.line(x+4,y-9, x+6,y-12, x+4,y-15)
  elseif it.cup == "ale" then -- a drinking horn
    c(216,196,154); g.polygon("fill", x-8,y-12, x+10,y-12, x+6,y, x-4,y+2)
    g.polygon("fill", x-4,y+2, x+6,y, x-2,y+8, x-12,y+13)
    c(160,124,48); g.rectangle("fill", x-9, y-14, 20, 4)
    c(240,232,206); g.circle("fill", x-3, y-14, 3); g.circle("fill", x+3, y-15, 3)
  elseif it.cup == "wine" then -- a silver goblet
    c(180,188,204); g.polygon("fill", x-10,y-13, x+10,y-13, x+5,y-1, x-5,y-1)
    g.rectangle("fill", x-2, y-1, 4, 12); g.rectangle("fill", x-8, y+10, 16, 4)
    c(110,8,30); g.rectangle("fill", x-9, y-13, 18, 3); c(200,28,48); g.circle("fill", x, y-6, 2.5)
  elseif it.cup == "cider" then -- a glass with a slice of apple
    c(214,140,28); g.rectangle("fill", x-8, y-9, 15, 23); c(248,208,96); g.rectangle("fill", x-6, y-6, 2, 16)
    c(244,232,190); g.rectangle("fill", x-8, y-11, 15, 3)
    c(184,32,44); g.polygon("fill", x+2,y-10, x+5,y-16, x+11,y-16, x+13,y-10)
    c(244,232,188); g.polygon("fill", x+4,y-10, x+6,y-13, x+10,y-13, x+11,y-10)
  elseif it.type == "drink" then -- tankard: beer is foamy, mead is golden
    c(181,148,58); g.setLineWidth(3); g.line(x+7,y-5, x+13,y-3, x+13,y+7, x+7,y+9); g.setLineWidth(1)
    c(110,66,28); g.rectangle("fill", x-9, y-9, 17, 23)
    c(70,40,18); g.rectangle("fill", x-4, y-9, 1, 23); g.rectangle("fill", x+2, y-9, 1, 23)
    c(150,156,168); g.rectangle("fill", x-10, y-5, 19, 2); g.rectangle("fill", x-10, y+8, 19, 2)
    if it.drunk > 20 then c(232,176,40) else c(236,232,216) end
    g.circle("fill", x-6, y-10, 4); g.circle("fill", x, y-12, 5); g.circle("fill", x+5, y-10, 4)
  elseif it.type == "armor" then
    if it.def > 5 then c(170,176,188) else c(140,76,28) end
    g.polygon("fill", x-10,y-8, x+10,y-8, x+8,y+13, x-8,y+13)
    g.rectangle("fill", x-16, y-12, 9, 10); g.rectangle("fill", x+7, y-12, 9, 10)
    c(181,148,58); g.rectangle("fill", x-8, y+5, 16, 3)
  elseif it.bow then
    c(140,76,28); g.rectangle("fill", x-2, y-12, 4, 26)
    c(170,176,188); g.setLineWidth(3); g.line(x-13,y-3, x,y-11, x+13,y-3); g.setLineWidth(1)
    g.line(x-13,y-3, x,y+3, x+13,y-3)
  elseif it.type == "weapon" then
    Swords.icon(it.look, x, y)
  else A.icon(it, x, y) end
end
return X
