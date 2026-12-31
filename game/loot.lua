-- things worth stealing: where they sit, who is watching, what they look like
local g = love.graphics
local Wd = require("world")
local L = {}

-- value = gold coins the Ork pays for it. from = where it was taken
L.items = {
  pewtermug  = {name="Pewter Mug",       value=2,  from="home"},
  tincandle  = {name="Tin Candlestick",  value=3,  from="home"},
  woodcharm  = {name="Carved Charm",     value=3,  from="home"},
  copperring = {name="Copper Ring",      value=4,  from="home"},
  goblet     = {name="Silver Goblet",    value=12, from="royal"},
  brooch     = {name="Pearl Brooch",     value=15, from="royal"},
  goldcandle = {name="Gold Candlestick", value=18, from="royal"},
  rubyring   = {name="Ruby Ring",        value=22, from="royal"},
  chalice    = {name="Golden Chalice",   value=30, from="palace"},
  seal       = {name="Royal Seal",       value=35, from="palace"},
  tiara      = {name="Jeweled Tiara",    value=45, from="palace"},
}

-- {room, item, tile x, tile y}
L.spots = {
  {"house5", "pewtermug",  1.65, 3.5}, {"house6", "tincandle",  1.65, 3.5},
  {"house7", "woodcharm",  1.65, 3.5}, {"house8", "copperring", 1.65, 3.5},
  {"house1", "goblet",     1.65, 3.5}, {"house2", "brooch",     1.65, 3.5},
  {"house3", "goldcandle", 1.65, 3.5}, {"house4", "rubyring",   1.65, 3.5},
  {"palace", "chalice",    4.5,  7.9}, {"palace", "seal",       1.55, 9.3},
  {"palace", "tiara",      13.3, 3.6},
}
for _, s in ipairs(L.spots) do
  local room, id = s[1], s[2]
  local props = Wd.rooms[room].props
  props[#props+1] = {"v_"..id, s[3]*32, s[4]*32, 6, loot=id, key=room.."_"..id}
end

-- WHO IS WATCHING. they look your way for a while, then turn away
local watching, left = true, 3
local function watchTime() return 2.5 + math.random()*2.5 end
local function awayTime() return 1.8 + math.random()*1.4 end
function L.enter() watching, left = true, watchTime() end
function L.tick(dt)
  left = left - dt
  if left <= 0 then
    watching = not watching
    left = watching and watchTime() or awayTime()
  end
end
function L.watched() return watching end

-- an eye on the top screen: open and red = seen, shut and green = safe
function L.eye(x, y)
  g.setColor(0.04, 0.03, 0.05, 0.8); g.rectangle("fill", x - 18, y - 11, 36, 22)
  if watching then
    g.setColor(0.93, 0.9, 0.82); g.polygon("fill", x-14, y, x-6, y-7, x+6, y-7, x+14, y, x+6, y+7, x-6, y+7)
    g.setColor(0.8, 0.12, 0.1); g.circle("fill", x, y, 5)
    g.setColor(0.05, 0.02, 0.03); g.circle("fill", x, y, 2)
  else
    g.setColor(0.45, 0.8, 0.4); g.setLineWidth(2)
    g.line(x-14, y-1, x-6, y+4, x+6, y+4, x+14, y-1); g.setLineWidth(1)
    for i = -1, 1 do g.line(x + i*8, y+4, x + i*10, y+9) end
  end
end

-- ICONS, about 24 across, centred on x, y
local function c(r, gr, b) g.setColor(r/255, gr/255, b/255) end
local function R(x, y, w, h) g.rectangle("fill", x, y, w, h) end
local draw = {}
function draw.pewtermug(x, y)
  c(130,136,146); R(x-8, y-8, 13, 18); c(175,182,192); R(x-8, y-8, 4, 18); R(x-9, y-10, 15, 3)
  c(130,136,146); R(x+5, y-4, 6, 3); R(x+8, y-4, 3, 10); R(x+5, y+3, 6, 3)
end
function draw.tincandle(x, y)
  c(150,150,140); R(x-7, y+9, 14, 3); R(x-2, y-2, 4, 12); R(x-4, y-3, 8, 2)
  c(230,220,190); R(x-2, y-10, 4, 7); c(255,180,50); g.circle("fill", x, y-13, 3)
end
function draw.woodcharm(x, y)
  c(200,176,128); g.setLineWidth(2); g.line(x-9, y-11, x, y-3, x+9, y-11); g.setLineWidth(1)
  c(96,62,34); g.circle("fill", x, y+3, 8); c(140,96,52); g.circle("fill", x, y+3, 5); c(60,38,22); R(x-1, y-1, 2, 8); R(x-4, y+1, 8, 2)
end
function draw.copperring(x, y)
  c(184,108,58); g.setLineWidth(4); g.circle("line", x, y+2, 8); g.setLineWidth(1); c(232,160,100); R(x-3, y-8, 6, 4)
end
function draw.goblet(x, y)
  c(190,198,212); g.polygon("fill", x-9, y-11, x+9, y-11, x+5, y, x-5, y); R(x-2, y, 4, 8); R(x-7, y+8, 14, 3)
  c(236,242,250); R(x-6, y-10, 3, 8); c(120,20,30); R(x-7, y-11, 14, 2)
end
function draw.brooch(x, y)
  c(190,198,212); g.circle("fill", x, y, 10); c(236,242,250); for i = 0, 5 do g.circle("fill", x + math.cos(i)*8, y + math.sin(i)*8, 2) end
  c(236,232,220); g.circle("fill", x, y, 5); c(255,255,255); R(x-2, y-3, 2, 2)
end
function draw.goldcandle(x, y)
  c(201,160,60); R(x-9, y+9, 18, 3); R(x-2, y, 4, 10); R(x-10, y-1, 20, 3); R(x-10, y-5, 4, 5); R(x+6, y-5, 4, 5); R(x-2, y-5, 4, 5)
  c(230,220,190); R(x-9, y-9, 2, 5); R(x+7, y-9, 2, 5); R(x-1, y-11, 2, 7)
  c(255,180,50); g.circle("fill", x-8, y-11, 2); g.circle("fill", x+8, y-11, 2); g.circle("fill", x, y-13, 2)
end
function draw.rubyring(x, y)
  c(214,172,60); g.setLineWidth(4); g.circle("line", x, y+3, 8); g.setLineWidth(1)
  c(190,20,34); g.polygon("fill", x, y-12, x+6, y-6, x, y-1, x-6, y-6); c(255,120,130); R(x-2, y-9, 2, 2)
end
function draw.chalice(x, y)
  c(214,172,60); g.polygon("fill", x-10, y-11, x+10, y-11, x+7, y-1, x+2, y+1, x-2, y+1, x-7, y-1); R(x-2, y, 4, 8); R(x-8, y+8, 16, 4)
  c(250,220,120); R(x-7, y-10, 3, 8); c(190,20,34); g.circle("fill", x+1, y-6, 2.5); c(60,120,220); g.circle("fill", x, y+4, 2)
end
function draw.seal(x, y)
  c(214,172,60); R(x-8, y+2, 16, 9); c(250,220,120); R(x-8, y+2, 16, 2); c(122,13,18); R(x-7, y+10, 14, 3)
  c(96,62,34); R(x-3, y-7, 6, 9); c(214,172,60); g.circle("fill", x, y-8, 5)
end
function draw.tiara(x, y)
  c(214,172,60); R(x-12, y+5, 24, 4); g.polygon("fill", x-12, y+5, x-11, y-4, x-6, y+5); g.polygon("fill", x-6, y+5, x, y-10, x+6, y+5); g.polygon("fill", x+6, y+5, x+11, y-4, x+12, y+5)
  c(190,20,34); g.circle("fill", x, y, 2.5); c(60,120,220); g.circle("fill", x-8, y+2, 2); g.circle("fill", x+8, y+2, 2)
end
function L.icon(id, x, y) local f = draw[id]; if f then f(x, y) end end

return L
