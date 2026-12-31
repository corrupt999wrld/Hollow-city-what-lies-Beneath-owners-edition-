-- elixir bottles. ATK: a cut-crystal flask. Stamina: a slim leaf phial,
-- smaller than the ATK one. drawn about the origin, so the bag, the icon
-- screen and your hand all use the same design
local g = love.graphics
local unpack = unpack or table.unpack
local F = {}

local function hex(h)
  return {tonumber(h:sub(1,2), 16)/255, tonumber(h:sub(3,4), 16)/255, tonumber(h:sub(5,6), 16)/255}
end
local function list(t) local o = {}; for i, h in ipairs(t) do o[i] = hex(h) end return o end
-- ATK starts at the yellows and grows redder and darker; stamina is green
F.ATK = list({"C9A84A","B5943A","9E7B2F","AB5A2C","B8332A","A11F1A","8A0707","750606","5F0505","4A0404"})
F.STA = list({"A8D08D","93C47A","7EB567","6AA656","579747","47883C","387932","2A6A29","1E5A21","12481A"})

local function col(k, f, a) g.setColor(k[1]*f, k[2]*f, k[3]*f, a or 1) end
local function c(r, gr, b, a) g.setColor(r/255, gr/255, b/255, a or 1) end
local function Q(...) g.polygon("fill", ...) end
local function B(x, y, w, h) g.rectangle("fill", x, y, w, h) end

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
local function fillBelow(shape, top)
  local q = below(shape, top)
  if #q >= 6 then Q(unpack(q)) end
end

local A_RIM = {-6,-9, 6,-9, 15,3, 8,18, -8,18, -15,3}
local A_GLASS = {-5,-8, 5,-8, 13.5,3, 7,16.5, -7,16.5, -13.5,3}
local A_IN = {-4,-6, 4,-6, 11.5,3, 6,14.5, -6,14.5, -11.5,3}
local A_LIT = {-11.5,3, -4,-6, -2,2, -6,14.5}
local A_DARK = {4,-6, 11.5,3, 6,14.5, 2,2}

local S_RIM = {-6,-12, 6,-12, 9.5,-6, 9.5,13, 5,19, -5,19, -9.5,13, -9.5,-6}
local S_GLASS = {-5,-11, 5,-11, 8.2,-5.5, 8.2,12.5, 4.5,17.5, -4.5,17.5, -8.2,12.5, -8.2,-5.5}
local S_IN = {-4,-9, 4,-9, 6.5,-5, 6.5,11.5, 3.5,15.5, -3.5,15.5, -6.5,11.5, -6.5,-5}
local S_LIT = {-5.3,-4, -3,-7, -3,14, -5.3,11}

-- the stopper on its own (it flies off when you drink)
function F.stopper(kind, n)
  if kind == "sta" then -- a cork tied with twine
    c(150,104,60); B(-3.5,-22, 7, 6); c(190,146,92); B(-3.5,-22, 7, 1.5)
  elseif n >= 5 then -- gold, shaped like a sword hilt
    c(140,100,30); B(-2,-23, 4, 8)
    c(230,190,74); B(-8,-18, 16, 3); Q(-3,-24, 0,-28, 3,-24, 0,-21)
    c(255,240,176); B(-8,-18, 16, 1)
    c(216,37,43); Q(-1.8,-24.4, 0,-26.6, 1.8,-24.4, 0,-22.4)
  else -- a wooden plug
    c(140,76,28); B(-3.5,-20, 7, 7); c(186,120,60); B(-3.5,-20, 7, 2)
  end
end

-- full = 1 to 0. open = the stopper has been taken off
function F.atk(n, full, open, t)
  local k = F.ATK[n]
  full = full or 1
  c(20,12,14); Q(unpack(A_RIM)); B(-5,-15, 10, 8)
  c(206,218,226); Q(unpack(A_GLASS)); B(-4,-14, 8, 7)
  c(70,66,82); Q(unpack(A_IN))
  if full > 0.03 then
    local top = 14.5 - 20.5*full
    col(k, 1); fillBelow(A_IN, top)
    col(k, 1.45); fillBelow(A_LIT, top)
    col(k, 0.62); fillBelow(A_DARK, top)
    if full > 0.9 then col(k, 1); B(-2.5,-12, 5, 7) end
  end
  c(255,255,255, 0.85); B(-7.5, 1, 2, 6); B(-5.5,-3, 2, 3)
  if n >= 5 then c(218,166,52) else c(96,98,106) end
  B(-6,-10, 12, 3)
  if not open then F.stopper("atk", n) end
  if n == 10 and full > 0.5 then -- the strongest one glints
    local u = math.abs(math.sin((t or 0)*3))
    c(255,250,230, u); B(8.5,-9, 1.5, 9); B(5,-5.5, 9, 1.5)
  end
end

function F.sta(n, full, open)
  local k = F.STA[n]
  full = full or 1
  c(12,20,14); Q(unpack(S_RIM)); B(-4.5,-18, 9, 7)
  c(206,224,220); Q(unpack(S_GLASS)); B(-3.5,-17, 7, 6)
  c(66,78,82); Q(unpack(S_IN))
  if full > 0.03 then
    local top = 15.5 - 24.5*full
    col(k, 1); fillBelow(S_IN, top)
    col(k, 1.35); fillBelow(S_LIT, top)
  end
  -- the leaf on the front
  c(12,20,14); Q(0,-3, 5,3.5, 0,11, -5,3.5)
  c(226,240,206); Q(0,-1.5, 3.6,3.5, 0,9.2, -3.6,3.5)
  col(k, 0.8); B(-0.5,0.5, 1, 10)
  if n >= 7 then c(196,202,214); B(-9,11, 18, 2) end
  c(214,190,140); B(-4.5,-15, 9, 1.6); Q(3.5,-14, 9,-10, 7,-8, 3,-13)
  if not open then F.stopper("sta", n) end
end

function F.draw(kind, n, full, open, t)
  if kind == "sta" then F.sta(n, full, open) else F.atk(n, full, open, t) end
end

return F
