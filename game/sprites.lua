-- standing sprites. origin = feet, a grown person is about 30 tall
local g = love.graphics
local Pix = require("pix")
local Loot = require("loot")
local Fire = require("fire")
local S = {}
local function c(r, gr, b, a) g.setColor(r/255, gr/255, b/255, a or 1) end
local function R(x, y, w, h) g.rectangle("fill", x, y, w, h) end
local function O(x, y, r) g.circle("fill", x, y, r) end
local function P(...) g.polygon("fill", ...) end

-- TOWNSFOLK: detailed pixel art (pixels.lua). S.far = drawn small, so use
-- the simpler copy and keep the frame rate up
local PX = 0.46 -- size of one art pixel for a grown person
local function body(name, arm, dy)
  c(0,0,0,0.35); R(-8,-1,16,2)
  if S.far and Pix.has(name.."_far") then
    Pix.stand(name.."_far", PX*2)
    if arm then Pix.stand(name..arm.."_far", PX*2) end
  else
    Pix.stand(name, PX)
    if arm then Pix.stand(name..arm, PX, 0, dy) end
  end
end
function S.peasant(t) body("peasant", "_bowl", math.sin((t or 0)*3)*0.5) end       -- hand out
function S.peasant_f(t) body("peasantf", "_bowl", math.sin((t or 0)*3)*0.5) end
-- a peasant who has joined you: no begging bowl
function S.follower(t) body("peasant", "_rest", math.sin((t or 0)*5)*0.4) end
function S.follower_armed() body("peasant", "_dagger", 0) end
function S.follower_f(t) body("peasantf", "_rest", math.sin((t or 0)*5)*0.4) end
function S.follower_f_armed() body("peasantf", "_dagger", 0) end

-- a wooden step behind the counter, so you can see who is serving you
local function step(h)
  c(0,0,0,0.35); R(-11,-1,22,2)
  c(70,44,24); R(-11,-h,22,h); c(120,82,46); R(-12,-h,24,2)
end
-- a picture, or its simpler copy when S.far
local function art(name, s, dx, dy)
  if S.far then Pix.stand(name.."_far", s*2, dx, dy) else Pix.stand(name, s, dx, dy) end
end
-- the Ork and the knights: same designs as ever, drawn with many more pixels
function S.ork()
  c(0,0,0,0.35); R(-10,-1,20,2)
  art("ork", 0.49)
end
function S.knight()
  c(0,0,0,0.35); R(-9,-1,18,2)
  art("knight", 0.49)
end
function S.dwarf(t)
  step(7)
  art("dwarf", 0.5, 0, -7)
  art(math.sin((t or 0)*4) > 0 and "dwarf_arm1" or "dwarf_arm2", 0.5, 0, -7) -- hammering
end

function S.barkeep() step(5); art("barkeep", PX, 0, -5) end

-- Morvane, the light in his hand never still
function S.wizard(t)
  t = t or 0
  step(5)
  art("wizard", 0.42, 0, -5)
  art(math.sin(t*3) > 0 and "wizard_arm1" or "wizard_arm2", 0.42, 0, -5)
  if S.far then return end
  for i = 0, 3 do -- sparks circling the crystal on his staff
    local a = t*2.2 + i*1.57
    c(154,255,216, 0.9); R(10.5 + math.cos(a)*5, -36 + math.sin(a)*3, 1.4, 1.4)
  end
end

-- his cauldron, bubbling away
function S.cauldron(t)
  t = t or 0
  c(0,0,0,0.35); R(-13,-1,26,2)
  c(255,140,40, 0.9); P(-7,-1, -2,-2, 3,-2, 8,-1); P(-7,-1, -4,-6, -2,-2); P(-2,-2, 1,-8, 3,-2); P(3,-2, 6,-5, 8,-1)
  c(18,16,22); P(-12,-18, 12,-18, 13,-12, 9,-5, -9,-5, -13,-12)
  c(58,56,68); R(-13,-20,26,3)
  c(90,230,150); R(-11,-20,22,1.6)
  for i = 0, 3 do
    local u = (t*0.7 + i*0.25)%1
    c(130,250,180, 1 - u); O(-7 + i*4.6 + math.sin(t*3 + i)*1.5, -21 - u*14, 1.2 + (1 - u)*1.4)
  end
end

-- the bard strums in time with whatever he is playing (main.lua sets the pace)
S.tempo = 112
function S.bard(t)
  t = t or 0
  c(0,0,0,0.35); R(-11,-1,22,2)
  art("bard", 0.42)
  art(math.floor(t*S.tempo/60)%2 == 0 and "bard_arm1" or "bard_arm2", 0.42)
  if S.far then return end
  for i = 0, 2 do -- notes drifting up from the strings
    local u = (t*0.45 + i/3)%1
    local x, y = (i == 1 and -15 or 11) + math.sin(t*3 + i*2)*2, -20 - u*18
    c(255,214,110, 1 - u); R(x, y, 3, 2); R(x + 2, y - 5, 1, 6); R(x + 3, y - 5, 2, 1)
  end
end


function S.bed()
  c(60,38,22); R(-18,-18,4,18); R(14,-10,4,10); R(-15,-8,31,4)
  c(160,140,110); R(-15,-12,30,5); c(225,218,200); R(-14,-15,9,4)
  c(100,22,28); P(-5,-13, 16,-12, 16,-6, -5,-6); c(181,148,58); R(-5,-13,2,7)
end
function S.wardrobe()
  c(52,32,18); R(-13,-30,26,30); c(96,62,34); R(-11,-28,10,25); R(1,-28,10,25)
  c(70,44,24); R(-9,-25,6,9); R(3,-25,6,9); R(-9,-13,6,8); R(3,-13,6,8)
  c(181,148,58); O(-2.5,-15,1); O(2.5,-15,1); R(-13,-31,26,2)
end
function S.counter()
  c(70,44,24); R(-20,-12,40,12); c(120,82,46); R(-22,-14,44,3)
  c(52,32,18); for i = -14, 14, 9 do R(i,-10,1.5,10) end
  c(181,148,58); R(16,-18,3,4); c(150,30,30); R(-20,-18,3,4); c(70,130,60); R(-15,-19,3,5)
end
function S.table()
  c(70,44,24); R(-10,-9,2.5,9); R(8,-9,2.5,9); c(120,82,46); R(-13,-12,26,3)
  c(160,110,60); R(-6,-16,4,4); c(230,220,180); R(-6,-17,4,1.5)
  c(199,169,107); R(3,-17,2,5); c(230,150,40); O(4,-18,1.3)
end
function S.stool() c(70,44,24); R(-4,-7,1.5,7); R(3,-7,1.5,7); c(120,82,46); R(-5,-9,11,2.5) end
function S.barrel()
  c(96,62,34); P(-7,0, -9,-9, -7,-18, 7,-18, 9,-9, 7,0); c(120,82,46); R(-3,-18,2,18); R(3,-18,2,18)
  c(78,82,85); R(-8.5,-14,17,2); R(-8.5,-5,17,2)
end
function S.crate()
  c(110,76,42); R(-10,-18,20,18); c(70,44,24); R(-10,-18,20,2); R(-10,-2,20,2); R(-10,-18,2,18); R(8,-18,2,18)
  P(-8,-16, -6,-16, 8,-2, 6,-2); c(181,148,58); R(-3,-22,6,4)
end
function S.forge(t)
  c(62,60,64); R(-16,-16,32,16); R(-9,-34,18,18); c(30,26,28); R(-11,-13,22,11)
  Fire.flame(0, -2, 9, 11, t or 0, 6, S.far)
end
function S.anvil()
  c(90,62,36); R(-7,-6,14,6); c(78,82,85); R(-4,-9,8,3); R(-9,-13,18,4); P(9,-13, 15,-12, 9,-9)
  c(140,146,156); R(-9,-13,18,1)
end
function S.elixirs() -- crystal flasks for ATK, slim phials for stamina
  c(70,44,24); R(-16,-10,32,2.5); R(-14,-8,2,8); R(12,-8,2,8)
  for i, k in ipairs({{181,148,58},{184,51,42},{74,4,4}}) do
    local x = -19 + i*7
    c(k[1],k[2],k[3]); P(x-3,-13, x,-17.5, x+3,-13, x+1.6,-10, x-1.6,-10)
    c(201,210,216); R(x-1,-19,2,2); c(230,190,74); R(x-2,-20,4,1.2)
  end
  for i, k in ipairs({{87,151,71},{30,90,33}}) do
    local x = 2 + i*5.5
    c(201,210,216); R(x-2,-17,4,7); c(k[1],k[2],k[3]); R(x-1.4,-15,2.8,4.6); c(190,146,92); R(x-1,-19,2,2)
  end
end
function S.fireplace(t)
  c(62,60,64); R(-14,-26,28,26); c(90,86,92); R(-16,-28,32,3); c(14,10,10); R(-10,-18,20,16)
  c(140,74,28); R(-9,-3,18,2)
  Fire.flame(0, -3, 8, 14, t or 0, 4, S.far)
end
function S.campfire(t) Fire.campfire(t or 0, S.far) end
function S.candles(t)
  c(181,148,58); R(-5,-2,10,2); R(-1,-22,2,20); R(-7,-20,14,2)
  for i = -1, 1 do
    local x = i*6
    c(230,220,190); R(x-1,-26 - (i == 0 and 2 or 0),2,6)
    c(255,180,50); O(x,-28 - (i == 0 and 2 or 0) + math.sin((t or 0)*10 + i)*0.5,1.6)
  end
end
function S.chest()
  c(110,70,34); R(-11,-11,22,11); P(-11,-11, -8,-18, 8,-18, 11,-11)
  c(181,148,58); R(-11,-12,22,2); R(-8,-18,2,18); R(6,-18,2,18); R(-2,-11,4,5)
  c(240,205,80); O(-4,-13,1.5); O(2,-13,1.5); O(13,-1,1.5); O(-13,-1,1.5); c(184,51,42); O(0,-14,1.5)
end
-- every shop hangs the same sort of sign: a post and arm, a painted board
-- with gold edges, and a picture of what is sold inside
local function shopBoard(r, gr, b)
  c(70,44,24); R(-12,-34,2.5,34); R(-12,-34,24,2)
  c(r,gr,b); R(-8,-30,22,13); c(181,148,58); R(-8,-30,22,1.5); R(-8,-18.5,22,1.5)
end
local function twinkle() -- the two little stars
  c(255,226,90); R(-5.5,-26,3,1); R(-4.5,-27,1,3); R(9,-22,3,1); R(10,-23,1,3)
end
function S.curiosign() -- Morvane's: a violet flask
  shopBoard(70,44,110)
  c(200,225,235); R(1.5,-28,3,4); R(-1,-25,8,6)
  c(178,130,226); R(0,-23,6,3)
  twinkle()
end
function S.smithsign() -- the dwarves': a hammer over an anvil
  shopBoard(122,40,30)
  c(150,104,62); R(2.3,-26.8,1.4,3.2)
  c(216,222,232); R(-0.5,-28.6,7,2.2)
  c(190,196,206); R(-2,-23.8,10,2); R(8,-23.4,1.6,1.2); R(1,-22,4,1.8); R(-0.8,-20.4,7.6,1.6)
  twinkle()
end
function S.tavernsign() -- the tavern: a foaming mug
  shopBoard(46,88,44)
  c(216,222,232); R(5,-25,3,1.2); R(6.8,-25,1.2,4.6); R(5,-21.6,3,1.2)
  c(226,160,40); R(-1,-26,7,7)
  c(150,96,24); R(0.6,-25,0.8,5); R(3.4,-25,0.8,5)
  c(248,242,226); R(-1.8,-27.6,8.6,2.2); O(0,-27.6,1.3); O(2.6,-28,1.6); O(5.2,-27.6,1.2)
  twinkle()
end
-- the street lamp: the lantern hung from an iron post
function S.lantern(t)
  c(40,40,46); R(-1,-35,2.2,35); R(-4,-2,8,2); R(-1,-35.5,9.5,1.8)
  Fire.lantern(7, -27, 0.27, t or 0, 0, S.far)
end
-- the same lantern on a wall, at head height
function S.walllantern(t)
  c(40,40,46); R(-2,-33,4,13)
  Fire.lantern(0, -23, 0.31, t or 0, 0, S.far)
end

-- a bed of thatch: a lumpy heap of loose straw, a sack for a pillow
local TUFTS = {{-13,6,2.5}, {-6,8,4}, {1,8.5,4.5}, {8,8,3.5}, {14,6,2.5}}
-- short loose stalks: {root x, root y, tip x, tip y}
local STRAWS = {{-17,-1,-12,-4}, {-11,-5,-7,-2.5}, {-6,-1,-3,-6}, {-2,-6,3,-4}, {4,-1,7,-5.5},
  {7,-5,12,-2.5}, {13,-1,17,-4}, {-16,-4,-21,-5.5}, {16,-3,21,-4}, {-9,-7,-11,-10}, {4,-7.5,6.5,-10.5}}
local function straw(far)
  c(0,0,0,0.3); R(-19,-1,38,2)
  c(122,94,40); P(-19,0, -17,-5, 17,-5, 19,0)
  c(160,128,56); for i = 1, #TUFTS do local q = TUFTS[i]; P(q[1]-5,-4.5, q[1],-q[2], q[1]+5,-4.5) end
  if far then return end
  for i = 1, #STRAWS do
    local q = STRAWS[i]
    if i % 2 == 0 then c(216,186,104) else c(188,154,76) end
    P(q[1], q[2] - 0.7, q[3], q[4], q[1] + 0.6, q[2] + 0.5)
  end
  c(96,72,32); P(-15,-2.8, -2,-1.8, -15,-1.6); P(3,-3.2, 16,-1.8, 3,-2)
end
local function pillow() c(150,126,96); P(-17,-5, -16,-9.5, -11,-10.5, -6,-9, -5,-5.5) end
function S.thatchbed()
  straw(S.far); pillow()
  c(104,56,44); P(0,-4, 2,-9, 13,-9.5, 16,-4.5) -- a blanket, thrown back
  if not S.far then c(140,84,62); P(2,-9, 13,-9.5, 12.5,-8, 3,-7.5) end
end
-- someone asleep on one, the blanket rising and falling
function S.thatchbed_sleeper(t)
  t = t or 0
  straw(S.far); pillow()
  local up = math.sin(t*1.6)*0.8
  c(216,166,128); P(-15,-12, -13,-16, -9,-17, -6,-14.5, -6,-10.5, -10,-9, -14,-10) -- face
  c(84,52,30); P(-13,-17.5, -8,-18.5, -5,-15.5, -9.5,-16); P(-15.5,-13, -13,-17.5, -9.5,-16, -13,-13.5) -- hair
  c(104,56,44); P(-7,-5, -6,-12, -1,-15.5-up, 7,-14-up, 15,-9, 18,-4) -- under the blanket
  if S.far then return end
  c(140,84,62); P(-7,-9, -6,-12.5, -3.5,-13.5-up*0.5, -2,-5, -5,-5)        -- its turned edge
  c(60,36,26); R(-11.8,-13.6,2.4,0.8); R(-11,-10.8,1.6,0.7)                 -- shut eye, mouth
  for i = 0, 1 do -- z z
    local u = (t*0.35 + i*0.5) % 1
    c(230,230,240, 1 - u)
    local x, y, z = -9 + u*7, -22 - u*14, 1.6 + u*1.6
    g.line(x, y, x+z, y, x, y+z, x+z, y+z)
  end
end

-- dungeon chests: dark wood with rusty iron bands
local function chestBox()
  c(0,0,0,0.35); R(-12,-1,24,2)
  c(100,64,28); R(-11,-10,22,10); c(46,28,12); R(-11,-6,22,1)
  c(116,112,116); R(-11,-2,22,2); R(-11,-11,22,2); R(-11,-10,2.5,10); R(8.5,-10,2.5,10)
  c(128,72,40); R(-6,-2,2,1); R(4,-11,2,1); R(-11,-5,1.5,1.5); R(9,-7,1.5,1.5)
end
function S.chest_dungeon()
  g.push(); g.scale(0.65, 0.65)
  chestBox()
  c(112,72,32); P(-11,-11, -10,-15, -6,-18, 6,-18, 10,-15, 11,-11)
  c(116,112,116); R(-8,-17,2,6); R(3,-18,2,7); R(-11,-12,22,2)
  R(-2,-13,4.5,5); c(20,12,8); R(-0.5,-12,1.5,2.5)
  g.pop()
end
function S.chest_open()
  g.push(); g.scale(0.65, 0.65)
  c(116,112,116); P(-11,-13, -10,-25, 10,-25, 11,-13)            -- lid stood up
  c(68,42,20); P(-9,-14, -8.5,-23, 8.5,-23, 9,-14); c(46,28,12); R(-9,-19,18,1)
  chestBox()
  c(36,22,10); R(-9,-13,18,3)
  c(232,184,52); O(-5,-10.5,1.6); O(1,-11,1.8); O(5,-10.5,1.4)
  g.pop()
end
function S.stairsdown() c(74,208,208); g.circle("line", 0, -12, 10); g.circle("line", 0, -12, 6) end

-- THE ROYAL FAMILY and the families of the new houses ----------------
for i = 1, 4 do
  S["royal"..i] = function() body("royal"..i) end
  S["folk"..i] = function() body("folk"..i) end
end

-- King Edwin Wyrm: on the throne, standing, and walking his circles
local KING = 0.42
local function embers(t, high)
  for i = 0, 7 do
    local u = ((t or 0)*0.35 + i*0.137) % 1
    c(255, 150 + (i % 3)*40, 70, 1 - u)
    R(math.sin(i*2.4 + u*5)*(9 + i % 4*3), -4 - u*high, 0.8, 0.8)
  end
end
function S.throne_king(t)
  art("throne", KING)
  art("king_sit", KING, 0, math.sin((t or 0)*1.4)*0.2)
  embers(t, 34)
end
function S.throne_empty() art("throne", KING) end
function S.king_stand(t)
  c(0,0,0,0.35); R(-11,-1,22,2)
  art("king_feet1", KING)
  art("king_stand", KING, 0, math.sin((t or 0)*1.4)*0.2)
  embers(t, 34)
end
function S.king_walk(t)
  local step = math.floor((t or 0)*3) % 2
  c(0,0,0,0.35); R(-11,-1,22,2)
  art(step == 0 and "king_feet1" or "king_feet2", KING)
  art("king_stand", KING, 0, -math.abs(math.sin((t or 0)*3*math.pi))*0.8)
  embers(t, 34)
end

-- the jail cell
function S.straw()
  c(0,0,0,0.3); R(-16,-1,32,2)
  c(118,92,40); P(-16,0, -12,-7, 10,-8, 16,0)
  c(176,142,62); for i = -12, 8, 5 do P(i,-2, i+7,-8, i+9,-7, i+2,-1) end
  c(92,70,52); R(-14,-9,8,4)
end
function S.bucket()
  c(96,62,34); P(-4,0, -6,-10, 6,-10, 4,0); c(78,82,85); R(-6,-8,12,1.5); R(-5,-3,10,1.5); c(30,20,12); R(-5,-10,10,2)
end

-- OUT OF DOORS
function S.tree() -- a dead one
  c(0,0,0,0.3); R(-9,-1,18,2)
  c(54,40,32); P(-4,0, -2,-30, 2,-30, 4,0)
  P(-2,-18, -14,-30, -12,-32, 0,-23); P(1,-24, 13,-36, 15,-34, 2,-19); P(-1,-28, -6,-42, -4,-43, 1,-31)
  P(0,-30, 7,-45, 9,-44, 2,-28); P(-12,-30, -18,-31, -17,-33, -12,-32); P(12,-35, 14,-42, 16,-41, 14,-34)
  c(82,62,48); P(-4,0, -2,-30, -0.5,-30, -1.5,0)
end
function S.pine()
  c(0,0,0,0.3); R(-11,-1,22,2)
  c(58,40,26); R(-2.5,-8,5,8)
  c(22,44,34); P(-15,-6, 0,-27, 15,-6); P(-12,-18, 0,-38, 12,-18); P(-9,-30, 0,-49, 9,-30)
  c(34,64,48); P(-15,-6, 0,-27, -3,-6); P(-12,-18, 0,-38, -3,-18); P(-9,-30, 0,-49, -2,-30)
end
function S.rock()
  c(0,0,0,0.3); R(-14,-1,28,2)
  c(78,80,84); P(-14,0, -12,-9, -4,-15, 5,-13, 13,-7, 14,0)
  c(116,118,122); P(-12,-9, -4,-15, 5,-13, -1,-8)
  c(52,54,58); P(5,-13, 13,-7, 14,0, 4,0, -1,-8)
  c(70,92,56); R(-9,-10,5,2)
end

-- THE KING'S ROOM
function S.kingbed()
  c(0,0,0,0.35); R(-30,-1,60,2)
  c(88,60,26); R(-29,-40,4,40); R(25,-28,4,28)          -- posts
  c(52,32,18); R(-27,-34,8,26)                          -- headboard
  c(181,148,58); O(-27,-41,3); O(27,-29,3); R(-27,-34,8,2)
  c(70,44,24); R(-27,-10,54,8)
  c(225,218,200); R(-24,-17,48,7)                       -- sheets
  c(122,13,18); P(-9,-18, 26,-18, 28,-6, -9,-6)         -- royal blanket
  c(181,148,58); R(-9,-18,3,12); R(-6,-10,32,2)
  c(240,236,224); R(-23,-21,11,5); c(200,190,170); R(-23,-17,11,1)
end
function S.grandwardrobe()
  c(0,0,0,0.35); R(-22,-1,44,2)
  c(52,32,18); R(-20,-46,40,46)
  c(108,70,38); R(-18,-43,17,39); R(1,-43,17,39)
  c(78,50,28); R(-15,-40,11,15); R(4,-40,11,15); R(-15,-21,11,14); R(4,-21,11,14)
  c(181,148,58); R(-22,-48,44,3); P(-8,-48, 0,-53, 8,-48); R(-3,-24,1.6,5); R(1.4,-24,1.6,5); R(-20,-4,40,1.5)
  c(122,13,18); O(0,-50,1.6)
end

-- a little stand with something worth taking on it
function S.stand()
  c(0,0,0,0.3); R(-7,-1,14,2)
  c(78,50,28); R(-1.5,-11,3,11); R(-5,-2,10,2); c(120,82,46); R(-7,-13,14,2.5)
  c(122,13,18); R(-6,-14,12,1.5)
end
for id in pairs(Loot.items) do
  S["v_"..id] = function()
    S.stand()
    g.push(); g.translate(0, -19); g.scale(0.42, 0.42); Loot.icon(id, 0, 0); g.pop()
  end
end

-- how high the name floats over each of them (everyone else: 34)
S.tall = {throne_king=40, throne_empty=40, king_stand=38, king_walk=38, dwarf=40, barkeep=37, peasant=31, peasant_f=31,
  follower=31, follower_f=31, follower_armed=31, follower_f_armed=31, royal1=32, royal2=32, royal3=32, royal4=32,
  folk1=32, folk2=32, folk3=32, folk4=32, walllantern=34, bard=40, wizard=46, cauldron=28, kingbed=46, grandwardrobe=56, ork=39}

-- HOW HEAVY each one is to draw (corners sent to the screen). view.lua uses
-- this to keep crowded places smooth and within what a 3DS can hold
local data = require("pixels")
local function weigh(extra, ...)
  local full, far = extra, extra
  for i = 1, select("#", ...) do
    local n = select(i, ...)
    full = full + #data[n].blocks/5*4
    far = far + #data[n.."_far"].blocks/5*4
  end
  return {full, far}
end
local W = {
  peasant = weigh(4, "peasant", "peasant_bowl"), peasant_f = weigh(4, "peasantf", "peasantf_bowl"),
  follower = weigh(4, "peasant", "peasant_rest"), follower_f = weigh(4, "peasantf", "peasantf_rest"),
  follower_armed = weigh(4, "peasant", "peasant_dagger"), follower_f_armed = weigh(4, "peasantf", "peasantf_dagger"),
  dwarf = weigh(12, "dwarf", "dwarf_arm1"), barkeep = weigh(12, "barkeep"),
  throne_king = weigh(32, "throne", "king_sit"), throne_empty = weigh(0, "throne"),
  king_stand = weigh(36, "king_stand", "king_feet1"), king_walk = weigh(36, "king_stand", "king_feet1"),
}
for i = 1, 4 do
  W["royal"..i] = weigh(4, "royal"..i); W["folk"..i] = weigh(4, "folk"..i)
end
W.knight = weigh(4, "knight")
W.ork = weigh(4, "ork")
W.bard = weigh(20, "bard", "bard_arm1")
W.wizard = weigh(40, "wizard", "wizard_arm1")
for k, n in pairs({anvil=20, bed=28, campfire=200, walllantern=100, thatchbed=56, thatchbed_sleeper=90, candles=56, chest=76, chest_dungeon=72, chest_open=92,
  counter=36, crate=28, elixirs=104, fireplace=40, forge=36, lantern=112, smithsign=40, tavernsign=40, curiosign=40, stairsdown=112, stool=12,
  table=36, wardrobe=52, barrel=24, straw=32, bucket=16, tree=32, pine=28, rock=24, kingbed=132,
  grandwardrobe=116, stand=16, cauldron=96}) do W[k] = {n, n} end
for id in pairs(Loot.items) do W["v_"..id] = {96, 96} end
W.campfire[2], W.lantern[2], W.walllantern[2] = 48, 40, 32
W.thatchbed[2], W.thatchbed_sleeper[2] = 24, 36
-- these flicker or breathe, each in its own time (view.lua)
S.phased = {campfire=true, lantern=true, walllantern=true, fireplace=true, forge=true, thatchbed_sleeper=true}
function S.weight(kind)
  local w = W[kind]
  if w then return w[1], w[2] end
  return 100, 100
end
return S
