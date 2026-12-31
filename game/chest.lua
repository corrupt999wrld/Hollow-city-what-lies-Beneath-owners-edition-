-- treasure chests: where they go, what they hold, and the opening scene
local g = love.graphics
local unpack = unpack or table.unpack
local Chest = {}
local T = 32

-- PLACING ---------------------------------------------------------
-- chests only go in dead ends of the maze, so they never block a path.
-- up to three of them sit near each other (a hoard draws monsters sooner)
function Chest.place(ends, want)
  local cand = {}
  for i, c in ipairs(ends) do cand[i] = c end
  for i = #cand, 2, -1 do
    local j = math.random(i)
    cand[i], cand[j] = cand[j], cand[i]
  end
  local function near(a, b) return (a[1]-b[1])^2 + (a[2]-b[2])^2 <= 16 end -- 4 squares
  local best, most = 1, -1
  for i, a in ipairs(cand) do
    local n = 0
    for _, b in ipairs(cand) do if near(a, b) then n = n + 1 end end
    if n > most then best, most = i, n end
  end
  local picked, used = {}, {}
  local function take(i)
    if #picked < want and not used[i] then used[i] = true; picked[#picked+1] = cand[i] end
  end
  if cand[best] then
    for i, c in ipairs(cand) do
      if #picked < math.min(3, want) and near(c, cand[best]) then take(i) end
    end
  end
  for i = 1, #cand do take(i) end
  local out = {}
  for i, c in ipairs(picked) do out[i] = {"chest_dungeon", (c[1]-0.5)*T, (c[2]-0.5)*T, 14} end
  return out
end

-- LOOT ------------------------------------------------------------
-- every chest holds 1 to 5 nuggets; deeper levels hold stronger elixirs
function Chest.roll(depth, extra)
  local loot = {nuggets = math.random(1, 5), items = {}}
  if math.random() < 0.75 then
    local lo, hi = math.min(8, depth*2 - 1), math.min(10, depth*2 + 1)
    loot.items[1] = (math.random(2) == 1 and "atk" or "sta")..math.random(lo, hi)
  end
  if math.random() < 0.4 then -- a cheap one, on any level
    loot.items[#loot.items+1] = (math.random(2) == 1 and "atk" or "sta")..(math.random(2)*2 - 1)
  end
  if extra and #extra > 0 and math.random() < 0.25 then
    loot.items[#loot.items+1] = extra[math.random(#extra)]
  end
  return loot
end

-- unopened chests close by: more of them draw monsters sooner
function Chest.lure(list, x, y)
  local n = 0
  for _, c in ipairs(list) do
    if not c.opened and (c[2]-x)^2 + (c[3]-y)^2 < 128*128 then n = n + 1 end
  end
  return n
end

-- DRAWING ---------------------------------------------------------
-- a little 3D box seen from the front left, with a domed lid on a hinge
local ca, sa = math.cos(math.rad(35)), math.sin(math.rad(35))
local cb, sb = math.cos(math.rad(24)), math.sin(math.rad(24))
local L, D, H, R = 100, 62, 44, 28
local S, ox, oy = 1.45, 200, 196
local swing = 0 -- how far the lid is open (radians)

local function project(x, y, z)
  local d = -x*sa + z*ca
  return ox + (x*ca + z*sa)*S, oy - (y*cb - d*sb)*S
end
-- turn a point on the lid around the back hinge
local function lift(y, z)
  local dy, dz = y - H, z + D/2
  local s, c = math.sin(swing), math.cos(swing)
  return H + dz*s + dy*c, -D/2 + dz*c - dy*s
end
local function seen(nx, ny, nz) return -nx*sa*cb + ny*sb + nz*ca*cb > 0.02 end
local function shade(col, nx, ny, nz)
  local k = 0.55 + 0.55*math.max(0, -0.4*nx + 0.78*ny + 0.48*nz)
  g.setColor(col[1]*k, col[2]*k, col[3]*k)
end

local WOOD, SEAM, IRON = {0.40,0.25,0.11}, {0.17,0.10,0.04}, {0.46,0.44,0.45}
local RUST, INSIDE, GOLD = {0.50,0.28,0.15}, {0.30,0.18,0.08}, {0.98,0.76,0.22}

-- a face is {origin, along u, along v, normal}; this fills part of it
local function patch(f, col, u0, u1, v0, v1)
  local o, u, v, n = f[1], f[2], f[3], f[4]
  shade(col, n[1], n[2], n[3])
  local function at(a, b)
    return project(o[1] + u[1]*a + v[1]*b, o[2] + u[2]*a + v[2]*b, o[3] + u[3]*a + v[3]*b)
  end
  local x1, y1 = at(u0, v0)
  local x2, y2 = at(u1, v0)
  local x3, y3 = at(u1, v1)
  local x4, y4 = at(u0, v1)
  g.polygon("fill", x1, y1, x2, y2, x3, y3, x4, y4)
end
local function speck(f, u, v)
  local o, a, b = f[1], f[2], f[3]
  local x, y = project(o[1] + a[1]*u + b[1]*v, o[2] + a[2]*u + b[2]*v, o[3] + a[3]*u + b[3]*v)
  g.setColor(RUST[1], RUST[2], RUST[3]); g.rectangle("fill", x - 2, y - 1, 4, 3)
end

local function wall(f, long)
  patch(f, WOOD, 0, 1, 0, 1)
  for _, v in ipairs({0.34, 0.62}) do patch(f, SEAM, 0, 1, v, v + 0.035) end
  local e = long and 0.07 or 0.11
  patch(f, IRON, 0, 1, 0, 0.14); patch(f, IRON, 0, 1, 0.84, 1)
  patch(f, IRON, 0, e, 0, 1); patch(f, IRON, 1 - e, 1, 0, 1)
  for _, q in ipairs({{0.2,0.91},{0.55,0.06},{0.8,0.93},{0.03,0.5},{0.97,0.3},{0.4,0.08}}) do speck(f, q[1], q[2]) end
end

local function inside()
  local back = {{-L/2+3, 6, -D/2+3}, {L-6, 0, 0}, {0, H-6, 0}, {0, 0, 1}}
  local side = {{L/2-3, 6, D/2-3}, {0, 0, 6-D}, {0, H-6, 0}, {-1, 0, 0}}
  local base = {{-L/2+3, 6, D/2-3}, {L-6, 0, 0}, {0, 0, 6-D}, {0, 1, 0}}
  patch(back, INSIDE, 0, 1, 0, 1); patch(side, INSIDE, 0, 1, 0, 1); patch(base, INSIDE, 0, 1, 0, 1)
  for _, v in ipairs({0.25, 0.5, 0.75}) do patch(base, SEAM, 0, 1, v, v + 0.03) end
  patch({{-L/2, H, -D/2+6}, {L, 0, 0}, {0, 0, -6}, {0, 1, 0}}, IRON, 0, 1, 0, 1)
  patch({{L/2-6, H, D/2}, {6, 0, 0}, {0, 0, -D}, {0, 1, 0}}, IRON, 0, 1, 0, 1)
end

local function pile()
  for i, q in ipairs({{-30,6},{-14,-6},{-2,10},{12,-2},{24,8},{34,-10},{-22,-14},{6,-16},{-6,-2},{20,-14},{2,2},{-36,-6}}) do
    local x, y = project(q[1], 14 + (i % 3)*5, q[2])
    local r = 6 + i % 3
    g.setColor(GOLD[1]*0.7, GOLD[2]*0.7, GOLD[3]*0.7)
    g.polygon("fill", x-r, y, x-r*0.5, y-r*0.7, x+r*0.6, y-r*0.6, x+r, y+1, x+r*0.3, y+r*0.6, x-r*0.6, y+r*0.5)
    g.setColor(GOLD[1], GOLD[2], GOLD[3])
    g.polygon("fill", x-r*0.6, y-r*0.2, x-r*0.2, y-r*0.6, x+r*0.5, y-r*0.4, x+r*0.1, y)
    g.setColor(1, 0.95, 0.7); g.rectangle("fill", x - 2, y - 3, 2, 2)
  end
end

local function lid()
  local s, c = math.sin(swing), math.cos(swing)
  -- underside, seen once the lid is up
  if seen(0, -c, s) then
    local y0, z0 = lift(H, D/2)
    local f = {{-L/2, y0, z0}, {L, 0, 0}, {0, H - y0, -D/2 - z0}, {0, -c, s}}
    patch(f, IRON, 0, 1, 0, 1); patch(f, INSIDE, 0.05, 0.95, 0.1, 0.9)
    patch(f, SEAM, 0.05, 0.95, 0.48, 0.52)
  end
  -- curved top, built from six flat strips
  for i = 0, 5 do
    local a, b, m = i*math.pi/6, (i+1)*math.pi/6, (i+0.5)*math.pi/6
    local ny, nz = math.sin(m)*D/2, math.cos(m)*R
    local len = math.sqrt(ny*ny + nz*nz)
    ny, nz = ny/len, nz/len
    ny, nz = nz*s + ny*c, nz*c - ny*s
    if seen(0, ny, nz) then
      local y0, z0 = lift(H + R*math.sin(a), D/2*math.cos(a))
      local y1, z1 = lift(H + R*math.sin(b), D/2*math.cos(b))
      local f = {{-L/2, y0, z0}, {L, 0, 0}, {0, y1 - y0, z1 - z0}, {0, ny, nz}}
      patch(f, WOOD, 0, 1, 0, 1)
      if i == 2 or i == 4 then patch(f, SEAM, 0, 1, 0, 0.12) end
      patch(f, IRON, 0, 0.08, 0, 1); patch(f, IRON, 0.6, 0.68, 0, 1); patch(f, IRON, 0.92, 1, 0, 1)
      if i == 0 then
        patch(f, IRON, 0, 1, 0, 0.5)
        for _, u in ipairs({0.12, 0.33, 0.47, 0.82}) do speck(f, u, 0.25) end
        patch(f, IRON, 0.58, 0.70, 0.3, 1); patch(f, SEAM, 0.625, 0.655, 0.5, 0.85)
      else speck(f, 0.64, 0.5); speck(f, 0.03, 0.4) end
    end
  end
  -- the rounded end
  local function cap(col, k)
    local pts = {}
    for i = 0, 6 do
      local a = i*math.pi/6
      local y, z = lift(H + 3*(1-k)*4 + R*k*math.sin(a), D/2*k*math.cos(a))
      pts[#pts+1], pts[#pts+2] = project(-L/2, y, z)
    end
    shade(col, -1, 0, 0); g.polygon("fill", unpack(pts))
  end
  cap(IRON, 1); cap(WOOD, 0.78)
end

local function chest()
  local open = swing > 0.06
  inside()
  if open then
    local x, y = project(0, H, 0)
    g.setColor(1, 0.82, 0.3, 0.13)
    for i = -2, 2 do g.polygon("fill", x + i*14 - 6, y, x + i*46 - 14, y - 130, x + i*46 + 14, y - 130, x + i*14 + 6, y) end
    pile()
  end
  lid()
  wall({{-L/2, 0, D/2}, {L, 0, 0}, {0, H, 0}, {0, 0, 1}}, true)
  wall({{-L/2, 0, -D/2}, {0, 0, D}, {0, H, 0}, {-1, 0, 0}}, false)
  if open then
    patch({{-L/2, H, D/2}, {L, 0, 0}, {0, 0, -6}, {0, 1, 0}}, IRON, 0, 1, 0, 1)
    patch({{-L/2, H, D/2}, {6, 0, 0}, {0, 0, -D}, {0, 1, 0}}, IRON, 0, 1, 0, 1)
  end
end

-- a small gold nugget icon
function Chest.nugget(x, y, k)
  for _, q in ipairs({{-7,4},{6,5},{0,-4}}) do
    local a, b, r = x + q[1]*k, y + q[2]*k, 7*k
    g.setColor(0.72, 0.52, 0.12)
    g.polygon("fill", a-r, b, a-r*0.5, b-r*0.8, a+r*0.6, b-r*0.6, a+r, b+r*0.2, a+r*0.2, b+r*0.7, a-r*0.6, b+r*0.5)
    g.setColor(1, 0.83, 0.3)
    g.polygon("fill", a-r*0.6, b-r*0.2, a-r*0.2, b-r*0.6, a+r*0.5, b-r*0.4, a+r*0.1, b+r*0.1)
  end
end

-- the whole opening scene. found = {{name=..., item=... or nil}, ...}
function Chest.scene(t, eye, found, icon)
  g.setColor(0.02, 0.01, 0.03, 0.86); g.rectangle("fill", 0, 0, 400, 240)
  local e = math.max(0, math.min(1, (t - 0.35)/0.65))
  swing = math.rad(72)*(1 - (1-e)^3) + 0.07*math.sin(e*math.pi*2)*(1-e)
  ox = 200 + eye*3 + (t < 0.35 and math.sin(t*70)*3 or 0) -- rattles first
  chest()
  local r = math.max(0, math.min(1, (t - 0.75)/0.5))
  if r <= 0 then return end
  local n = #found
  local gap = n > 3 and 98 or 120 -- four things need to stand closer
  local wide = gap - 4
  for i, f in ipairs(found) do
    local x = 200 + (i - (n+1)/2)*gap + eye*5
    local y = 150 - 88*(1 - (1-r)^2)
    g.setColor(0.05, 0.03, 0.05, 0.85); g.circle("fill", x, y, 24)
    g.setColor(1, 0.82, 0.3); g.circle("line", x, y, 24)
    if f.item then
      g.push(); g.translate(x, y); g.scale(1.5, 1.5); icon(f.item, 0, 0); g.pop()
    else Chest.nugget(x, y, 1.5) end
    if r >= 1 then
      g.setColor(0.03, 0.02, 0.04, 0.85); g.rectangle("fill", x - wide/2, y + 26, wide, n > 3 and 32 or 18)
      g.setColor(1, 0.93, 0.7); g.printf(f.name, x - wide/2, y + 28, wide, "center")
    end
  end
end

return Chest
