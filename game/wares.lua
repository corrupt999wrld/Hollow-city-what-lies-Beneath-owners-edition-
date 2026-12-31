-- the sorcerer's wares: what they are, their little pictures, and what a
-- stink or smoke bomb looks like when it goes off
local g = love.graphics
local W = {}

W.items = {
  stink = {name="Stink Bomb", type="bomb"},
  smoke = {name="Smoke Bomb", type="bomb"},
  garlic = {name="Garlic Water", type="cure"},
  lavender = {name="Lavender Oil", type="oil"},
  bread = {name="Bread", type="food", hp=2},
  jerky = {name="Dried Jerky", type="food", sta=2},
}
for id, it in pairs(W.items) do it.ware = id end
W.stock = {{"stink",15}, {"smoke",10}, {"garlic",12}, {"lavender",8}, {"bread",2}, {"jerky",3}}

W.STINK = 2                 -- damage each turn, for TURNS turns
W.TURNS = 2
local BURST = 1.5           -- seconds the throw and the cloud take

local function c(r, gr, b, a) g.setColor(r/255, gr/255, b/255, a or 1) end
local function R(x, y, w, h) g.rectangle("fill", x, y, w, h) end
local function O(x, y, r) g.circle("fill", x, y, r) end
local function P(...) g.polygon("fill", ...) end

-- ICONS, about 30 across, centred on x, y -------------------------
local draw = {}
function draw.stink(x, y) -- a corked clay pot, fuming
  c(20,30,12); O(x, y+4, 11)
  c(86,120,44); O(x, y+4, 10)
  c(130,170,60); O(x-3, y+1, 4)
  c(110,70,36); R(x-4, y-10, 8, 6); c(160,110,60); R(x-5, y-12, 10, 3)
  c(60,90,30); R(x-6, y+5, 12, 2)
  c(160,220,80); O(x+9, y-9, 3); O(x+12, y-13, 2); O(x-10, y-7, 2.5)
end
function draw.smoke(x, y) -- a black iron ball and a lit fuse
  c(14,14,18); O(x-1, y+4, 11)
  c(62,64,76); O(x-1, y+4, 10)
  c(140,146,164); O(x-5, y, 3)
  c(90,94,108); R(x+2, y-8, 6, 5)
  c(200,170,110); g.setLineWidth(2); g.line(x+5, y-8, x+7, y-12, x+11, y-11); g.setLineWidth(1)
  c(255,190,60); O(x+11, y-11, 3); c(255,245,200); O(x+11, y-11, 1.2)
end
local function bottle(x, y, r, gr, b)
  c(190,205,214); R(x-4, y-10, 8, 6); R(x-8, y-5, 16, 20)
  c(r, gr, b); R(x-6, y-2, 12, 15)
  c(140,76,28); R(x-3, y-14, 6, 5)
  c(255,255,255, 0.8); R(x-5, y-1, 2, 9)
end
function draw.garlic(x, y) -- pale water, and the bulb that soaked in it
  bottle(x, y, 196, 222, 206)
  c(232,226,208); O(x+1, y+7, 5); P(x-2, y+3, x+1, y-2, x+4, y+3)
  c(168,150,140); R(x, y+2, 1, 10); R(x-3, y+5, 1, 5); R(x+4, y+5, 1, 5)
end
function draw.lavender(x, y) -- purple oil and a sprig
  bottle(x-2, y, 132, 86, 176)
  c(90,140,70); g.setLineWidth(2); g.line(x+6, y+14, x+11, y-6); g.setLineWidth(1)
  c(178,130,226)
  for i = 0, 3 do O(x+10 + (i%2)*3, y-4 - i*3, 2) end
end
function draw.bread(x, y)
  c(90,52,18); O(x-7, y+2, 8); O(x+7, y+2, 8); R(x-7, y-6, 14, 16)
  c(188,126,52); O(x-7, y+1, 7); O(x+7, y+1, 7); R(x-7, y-6, 14, 14)
  c(232,184,100); R(x-8, y-4, 16, 3)
  c(250,220,150); for i = -1, 1 do P(x+i*7-3, y+2, x+i*7+1, y-5, x+i*7+3, y-5, x+i*7-1, y+2) end
end
function draw.jerky(x, y) -- three dark strips tied with twine
  for i = -1, 1 do
    local u = x + i*8
    c(60,18,12); P(u-4,y-12, u+3,y-13, u+4,y+1, u+2,y+13, u-3,y+12, u-4,y)
    c(142,52,34); P(u-3,y-11, u+2,y-12, u+3,y+1, u+1,y+12, u-2,y+11, u-3,y)
    c(204,110,74); R(u-1, y-9, 2, 6); R(u, y+4, 1, 5)
  end
  c(226,200,150); R(x-12, y-2, 24, 2)
end
function draw.nugget(x, y) -- what the smith buys
  c(90,60,10); P(x-12,y+9, x-9,y-4, x-1,y-10, x+9,y-6, x+13,y+4, x+6,y+11, x-5,y+12)
  c(214,164,36); P(x-10,y+8, x-7,y-3, x-1,y-8, x+8,y-5, x+11,y+3, x+5,y+9, x-4,y+10)
  c(255,220,110); P(x-7,y-3, x-1,y-8, x+3,y-5, x-2,y-1)
  c(160,112,20); P(x+1,y+2, x+9,y+1, x+5,y+9)
end
local function arrow(x, y, r, gr, b)
  c(150,100,50); g.setLineWidth(3); g.line(x-10, y+10, x+7, y-7); g.setLineWidth(1)
  c(r, gr, b); P(x+4,y-10, x+14,y-14, x+10,y-4)
  c(190,50,40); P(x-9,y+4, x-15,y+8, x-9,y+9); P(x-4,y+9, x-8,y+15, x-9,y+9)
end
function draw.arrows(x, y) arrow(x, y, 210, 216, 228) end
function draw.parrows(x, y)
  arrow(x, y, 110, 210, 70)
  c(110,210,70); O(x+9, y+3, 2.5); O(x+6, y+9, 1.8)
end
function W.icon(id, x, y) if draw[id] then draw[id](x, y) end end
function W.has(id) return draw[id] ~= nil end

-- which ware he talks about next: all of them once before any repeats
local bag, last = {}, nil
function W.greeting(lines)
  if #bag == 0 then for i = 1, #lines do bag[i] = i end end
  local k = math.random(#bag)
  if bag[k] == last and #bag > 1 then k = k % #bag + 1 end
  last = table.remove(bag, k)
  return lines[last]
end

-- THE BOMBS -------------------------------------------------------
-- what a bomb does to the fight
function W.throw(foe, id)
  foe.cloud = {kind=id, t=0}
  if id == "stink" then
    for _, m in ipairs(foe.list) do if m.hp > 0 then m.stink = W.TURNS end end
  else
    foe.stun = true -- they lose the next turn...
    foe.sure = true -- ...and your next move cannot miss
  end
end

-- true while the throw is still being shown
function W.update(foe, dt)
  if not foe.cloud then return false end
  foe.cloud.t = foe.cloud.t + dt
  if foe.cloud.t >= BURST then foe.cloud = nil return false end
  return true
end

local GREEN = {{96,140,40}, {150,190,60}, {190,214,96}}
local GREY = {{110,110,122}, {164,164,176}, {214,214,222}}

-- wavy lines of stench
local function reek(x, y, t, skip)
  c(190,214,96, 0.8); g.setLineWidth(2)
  for i = -1, 1, skip or 1 do
    local u = (t*0.8 + i*0.33)%1
    local sx, sy = x + i*16, y - u*28
    g.line(sx, sy, sx+4, sy-6, sx-3, sy-12, sx+2, sy-18)
  end
  g.setLineWidth(1)
end

-- clouds that hang about for as long as the bomb is working
function W.linger(foe)
  local t = foe.t
  local skip = #foe.list > 3 and 2 or 1 -- four of them: two puffs each, not three
  for i, m in ipairs(foe.list) do
    if m.hp > 0 and m.stink and m.stink > 0 then
      for k = 0, 2, skip do
        local col = GREEN[k+1]
        c(col[1], col[2], col[3], 0.34)
        O(m.x + (k-1)*24 + math.sin(t*1.7 + k*2 + i)*6, 168 + math.cos(t*2.1 + k)*4, 13 - k)
      end
      reek(m.x, 150, t + i, skip)
    end
    if m.hp > 0 and foe.sure then -- still dazed: smoke at their feet, stars overhead
      for k = 0, 2, skip do
        c(164,164,176, 0.38)
        O(m.x + (k-1)*22 + math.sin(t*1.3 + k + i)*5, 172, 12)
      end
      for k = 0, 2 do
        local a = t*4 + k*2.09
        local x, y = m.x + math.cos(a)*20, 76 + math.sin(a)*7
        c(255,226,90); R(x-3, y-1, 7, 2); R(x-1, y-4, 2, 8)
      end
    end
  end
end

-- the throw: it arcs in from your hand, bursts, billows and thins out
function W.draw(foe)
  local cloud = foe.cloud
  if not cloud then return end
  local t, cols = cloud.t, cloud.kind == "stink" and GREEN or GREY
  if t < 0.3 then
    local u = t/0.3
    g.push(); g.translate(90 + 110*u, 220 - 90*u - math.sin(u*math.pi)*70); g.rotate(u*9)
    W.icon(cloud.kind, 0, 0)
    g.pop()
    return
  end
  local u = (t - 0.3)/(BURST - 0.3)
  local grow, fade = math.min(1, u*3), math.min(1, (1 - u)*1.8)
  if u < 0.16 then -- the flash of it going off
    if cloud.kind == "stink" then c(214,240,120, 0.8 - u*4) else c(255,255,255, 0.8 - u*4) end
    O(200, 130, 30 + u*700)
  end
  local puffs = #foe.list > 2 and 6 or 9 -- fewer in a crowd, to keep the speed up
  for i, m in ipairs(foe.list) do
    for k = 1, puffs do
      local a = k*0.7 + i*1.9
      local col = cols[k%3 + 1]
      c(col[1], col[2], col[3], 0.8*fade)
      O(m.x + math.cos(a)*(10 + k*5)*grow, 140 + math.sin(a*1.7)*(8 + k*3)*grow - u*26*(k%3),
        (9 + (k*5)%11)*(0.4 + 0.6*grow) + u*5)
    end
  end
  if cloud.kind == "stink" then
    for i, m in ipairs(foe.list) do reek(m.x, 120, t*2 + i) end
  end
end

return W
