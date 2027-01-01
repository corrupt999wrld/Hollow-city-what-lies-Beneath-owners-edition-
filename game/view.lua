-- first-person renderer (city, building interiors, dungeon)
local Tex = require("tex")
local S = require("sprites")
local Wd = require("world")
local g = love.graphics
local V = {}
local F, T, N = 303, 32, 80
local B, nb, FL, nf, zbuf, list = {}, 0, {}, 0, {}, {}

local cache = {}
local function rgb(h)
  local c = cache[h]
  if not c then c = {Tex.rgb(h)}; cache[h] = c end
  return c
end
local function col(h) local c = rgb(h); g.setColor(c[1], c[2], c[3]) end
local function shift(d) return math.floor(math.max(-4, 4*(1 - 45/d))*2 + 0.5)/2 end -- 3D parallax
local function steps(f) return math.floor(f*24 + 0.5)/24 end

-- neighbouring columns that look the same are joined into one wider
-- rectangle, which keeps the frame rate up
local prev, cur, np, nc = {}, {}, 0, 0
-- while you turn (V.turning) the two sides of the screen are cast in strips
-- three times as wide and blurred over: less for the 3DS to draw, the middle stays
-- sharp. EDGE = columns at each side, WIDE = how wide the current strip is,
-- TOL and SHADE = how alike neighbours must be to be joined
local EDGE, WIDE, TOL, SHADE = 18, 5, 2.2, 0.045
local function put(x, y, h, r, gr, b, p)
  if y < 0 then h, y = h + y, 0 end
  if y + h > 240 then h = 240 - y end
  if h < 1.3 then return end -- too small to see
  for i = 1, np do
    local o = prev[i]
    if o and B[o+1] + B[o+8] == x then
      local dy, dh = B[o+2] - y, B[o+3] - h
      if dy < TOL and dy > -TOL and dh < TOL and dh > -TOL and B[o+4] == p
        and math.abs(B[o+5] - r) < SHADE and math.abs(B[o+6] - gr) < SHADE and math.abs(B[o+7] - b) < SHADE then
        -- only join if nothing under it in this column would end up on top
        local safe = true
        for j = 1, nc do
          local c = cur[j]
          if c > o and B[c+2] < y + h and B[c+2] + B[c+3] > y then safe = false break end
        end
        if safe then
          B[o+8] = B[o+8] + WIDE
          nc = nc + 1; cur[nc] = o
          prev[i] = false
          return
        end
      end
    end
  end
  B[nb+1], B[nb+2], B[nb+3], B[nb+4], B[nb+5], B[nb+6], B[nb+7], B[nb+8] = x, y, h, p, r, gr, b, WIDE
  nc = nc + 1; cur[nc] = nb
  nb = nb + 8
end
local function nextColumn() prev, cur, np, nc = cur, prev, nc, 0 end

-- one screen column currently being built
local X, bottom, unit, fog, par = 0, 0, 1, 1, 0
-- a band from height a to height b (world units above the floor)
local function band(a, b, hex, lit)
  local c = rgb(hex)
  local f = lit or fog
  put(X, bottom - b*unit, (b - a)*unit, c[1]*f, c[2]*f, c[3]*f, par)
end

-- textured band: 32x32 unit tiles stacked from height a to b
local function textured(tex, u, a, b)
  if b <= a then return end
  local runs = tex[math.floor(u/2) % 16]
  if unit < 4.2 then -- far away: fewer rectangles
    local r = runs[1]
    put(X, bottom - b*unit, (b - a)*unit, r[3]*fog, r[4]*fog, r[5]*fog, par)
    if unit > 1.7 then
      for h = a + 16, b - 1, 16 do band(h, h + 1, "2A2B28") end
    end
    return
  end
  local base = a
  while base < b do
    for i = 1, #runs do
      local r = runs[i]
      local top = base + 32 - r[1]*32
      local low = top - r[2]*32
      if low < b then
        if top > b then top = b end
        local y = bottom - top*unit
        if y < 240 and y + (top-low)*unit > 0 then
          put(X, y, (top - low)*unit, r[3]*fog, r[4]*fog, r[5]*fog, par)
        end
      end
    end
    base = base + 32
  end
end

-- CITY ------------------------------------------------------------
local function cityRay(x, y, dx, dy)
  local tx = (dx > 0 and Wd.W - x or -x) / dx
  local ty = (dy > 0 and Wd.H - y or -y) / dy
  local best, hit, face, u = math.min(tx, ty), nil, nil, 0
  if tx < ty then u = y + dy*best
  else
    u = x + dx*best
    if dy > 0 and math.abs(u - 400) < 66 then face, u = "gate", u - 400 end
  end
  local zones = Wd.zones
  for i = 1, #zones do
    local z = zones[i]
    local x1, x2 = (z.x-x)/dx, (z.x+z.w-x)/dx
    local y1, y2 = (z.y-y)/dy, (z.y+z.h-y)/dy
    local nx, ny = x1 < x2 and x1 or x2, y1 < y2 and y1 or y2
    local fx, fy = x1 > x2 and x1 or x2, y1 > y2 and y1 or y2
    local near, far = nx > ny and nx or ny, fx < fy and fx or fy
    if near <= far and near > 0 and near < best then
      best, hit = near, z
      if nx > ny then face, u = dx > 0 and "w" or "e", y + dy*near - (z.y + z.h/2)
      else face, u = dy > 0 and "n" or "s", x + dx*near - (z.x + z.w/2) end
    end
  end
  return best, hit, face, u
end

local function gateColumn(u)
  local au = math.abs(u)
  local top = au < 55 and 72 - 16*(u/55)^2 or 80
  textured(Tex.wall, u, 0, 80)
  if au < 55 then
    band(0, top - 8, (u % 12 < 2 or au < 2) and "1E0E08" or "5C3218")
    for _, h in ipairs({8, 26, 44}) do
      band(h, h + 5, "3A3C42")
      if u % 12 > 7 then band(h + 1.5, h + 3.5, "B8BCC2") end
    end
    if au > 4 and au < 11 then band(17, 23, "B5943A") end
  end
end

local function door(au)
  if au < 10 then
    band(0, 27, "3A2414")
    if au < 8 then band(0, 25, "5C3A20") end
    if au % 5 < 1 then band(0, 25, "2E1C10") end
    if au > 4 and au < 6.5 then band(11, 13, "B5943A") end
    return true
  end
end

local function roof(u, half, wallTop, peak)
  local h = wallTop + 5 + peak*math.max(0, 1 - math.abs(u)/(half + 4))
  textured(Tex.thatch, u, wallTop, h)
  band(wallTop - 1, wallTop + 1.5, "3A2414")
end

local function building(z, face, u)
  local au, k, h = math.abs(u), z.kind, z.tall
  local half = (face == "n" or face == "s") and z.w/2 or z.h/2
  local front = face == z.door
  if k == "castle" then
    local tower = au > half - 34
    if tower then h = 150 end
    if math.floor(u/9) % 2 == 0 then h = h + 7 end
    textured(Tex.wall, u, 0, h)
    if tower and au > half - 22 and au < half - 14 then band(100, 118, "C7A96B", 1) end
    if not tower and au % 34 > 14 and au % 34 < 19 and au > 34 then band(68, 84, "C7A96B", 1) end
    if (au > 36 and au < 52) or (au > 80 and au < 94) then -- royal flags
      local low = 44 + math.abs((au % 14) - 7)*0.6
      band(low, 104, "8A0707"); band(100, 104, "B5943A")
      if au % 14 > 4 and au % 14 < 10 then band(72, 82, "B5943A") end
    end
    if front and au < 30 then
      for s = 0, 3 do band(s*3.5, s*3.5 + 3.5, s % 2 == 0 and "75727A" or "4A474E") end
      local arch = 58 - (au*au)/70
      band(14, arch + 3, "B5943A")
      if au < 27 then band(14, arch, au % 10 < 2 and "4E5255" or "12090B") end
      if au < 27 then band(30, 32, "4E5255") end
    end
    return
  end
  if k == "shop" then
    textured(Tex.mossy, u, 0, h)
    band(h, h + 9, "2E2A33"); band(h - 2, h + 1, "3A2414")
    if au > half - 5 then band(0, h, "3A2414") end
    if front then
      if au < 17 then band(29, 34, math.floor(u/5) % 2 == 0 and "7A1E14" or "C7A96B") end
      if au > 14 and au < 28 then
        band(8, 25, "2E1C10")
        if au > 16 and au < 26 then band(10, 23, au % 5 < 1 and "3A2414" or "E07A22", 1) end
      end
      door(au)
    elseif au < 10 then band(12, 24, "A63E14", 1); if au < 2 then band(12, 24, "3A2414") end end
    return
  end
  if k == "tavern" then
    textured(Tex.mossy, u, 0, 14); textured(Tex.wood, u, 14, h)
    if au % 30 < 2.5 then band(14, h, "2E1C10") end
    roof(u, half, h, 24)
    if au > 16 and au < 30 then band(18, 32, "2E1C10"); if au % 7 > 1.5 then band(20, 30, "FFC45A", 1) end end
    if front then door(au) end
    return
  end
  if k == "wizard" then -- stone under a tall violet roof with a lit window
    textured(Tex.wall, u, 0, h)
    local top = h + 6 + 34*math.max(0, 1 - au/(half + 3))
    band(h, top, "3A1E5A"); band(h - 2, h + 1.5, "B5943A")
    if au > half - 5 then band(0, h, "2A1440") end
    if au > 17 and au < 31 then
      band(17, 33, "2A1440")
      if au > 19 and au < 29 then band(19, 31, au % 5 < 1 and "2A1440" or "8AE0C8", 1) end
    end
    if front then
      if au < 14 then band(30, 35, math.floor(u/5) % 2 == 0 and "5A2E8A" or "B5943A") end
      door(au)
    end
    return
  end
  if k == "cottage" then -- timber houses on the new lane
    textured(Tex.wood, u, 0, h)
    roof(u, half, h, 20)
    if au > half - 3 or au % 26 < 2 then band(0, h, "3A2414") end
    if au > 16 and au < 26 then band(12, 24, "2E1C10"); if au % 5 > 1 then band(14, 22, "D8923A", 1) end end
    if front then door(au) end
    return
  end
  if k == "house" then
    textured(Tex.wall, u, 0, h)
    roof(u, half, h, 24)
    if au > half - 3 then band(0, h, "3A2414") end
    if au > 15 and au < 27 then -- closed shutters
      band(10, 27, "2E1C10")
      if au > 17 and au < 25 then band(12, 25, "63401F"); band(18, 19.5, "2E1C10") end
      if au > 20.5 and au < 21.5 then band(12, 25, "2E1C10") end
    end
    if front then door(au) end
    return
  end
  if k == "shack" then
    textured(Tex.wood, u, 0, h); roof(u, half, h, 14)
    if au % 24 < 3 then band(0, h, "241608") end
    if front then door(au) end
    return
  end
  if k == "crypt" then
    textured(Tex.cave, u, 0, h + (au < 18 and 10 or 0))
    if front and au < 15 then
      band(0, 32 - au*au/28, "08050A")
      if au < 6 then band(0, 7, "5F0505", 1) end
    end
    return
  end
  -- barracks
  if math.floor(u/8) % 2 == 0 then h = h + 6 end
  textured(Tex.wall, u, 0, h)
  if au > 18 and au < 28 then band(20, 44, "8A0707"); band(42, 44, "B5943A") end
  if front then door(au) end
end

-- ROOMS AND DUNGEON -------------------------------------------------
local function gridRay(map, x, y, dx, dy)
  local mx, my = math.floor(x/T)+1, math.floor(y/T)+1
  local ax, ay = math.abs(T/dx), math.abs(T/dy)
  local sx = (dx < 0 and x - (mx-1)*T or mx*T - x) / math.abs(dx)
  local sy = (dy < 0 and y - (my-1)*T or my*T - y) / math.abs(dy)
  local px, py = dx < 0 and -1 or 1, dy < 0 and -1 or 1
  local t, side, cell
  repeat
    if sx < sy then t, sx, mx, side = sx, sx + ax, mx + px, 1
    else t, sy, my, side = sy, sy + ay, my + py, 2 end
    cell = map[my] and map[my][mx] or "#"
  until cell ~= "." and cell ~= "C" and cell ~= ">"
  return t, side, (side == 1 and y + dy*t or x + dx*t), cell
end

local function roomWall(sc, cell, u)
  local h = sc.height
  local base = (cell == "=" or (sc.wall == "wood" and cell ~= "#")) and Tex.wood or Tex.wall
  if sc.cave then
    textured(sc.goblin and Tex.goblin or Tex.cave, u, 0, h)
    if sc.goblin then -- goblin torches
      local tu = u % 112
      if tu < 9 then
        if tu > 3 and tu < 6 then band(12, 20, "5C3A20") end
        band(20, 25, "E0661A", 1)
        if tu > 2 and tu < 7 then band(22, 28, "FFC440", 1) end
      end
    end
    local web = u % 96
    if sc.web and web < 14 then band(h - h*(14 - web)/30, h, "C8C8D0") end
    return
  end
  textured(base, u, 0, h)
  local v = u % 32
  if cell == "w" then
    if v > 6 and v < 26 then
      band(10, 26, "2E1C10")
      if v > 8 and v < 24 then band(12, 24, "63401F"); band(17, 19, "4E5255") end
      if v > 15.3 and v < 16.7 then band(12, 24, "2E1C10") end
    end
  elseif cell == "p" then
    if v > 6 and v < 26 then
      band(12, 30, "B5943A")
      if v > 8 and v < 24 then
        band(14, 28, "1F1A2A")
        if v > 11 and v < 21 then band(14, 20, v % 4 < 2 and "7A0D12" or "5F0505") end
        if v > 13 and v < 19 then band(20, 25, "C9A27E"); band(25, 26.5, "B5943A") end
      end
    end
  elseif cell == "f" then
    if v > 8 and v < 24 then
      local low = 8 + math.abs(v - 16)*0.7
      band(low, h - 6, "8A0707"); band(h - 8, h - 6, "B5943A")
      if v > 13 and v < 19 then band(22, 28, "B5943A") end
    end
  elseif cell == "s" then
    if v > 3 and v < 29 then
      band(9, 11, "3A2414"); band(19, 21, "3A2414")
      local colors = {"B8332A","579747","B5943A","5F0505","2A6A29"}
      local i = math.floor(v/5)
      if v % 5 > 1 then band(11, 15, colors[i % 5 + 1]); band(21, 25, colors[(i+2) % 5 + 1]) end
    end
  elseif cell == "r" then
    local w = v % 9
    if v > 3 and v < 29 then
      band(6, 7, "3A2414"); band(26, 27, "3A2414")
      if w > 3.5 and w < 5.5 then band(12, 28, "B8BCC2") end
      if w > 2 and w < 7 then band(10.5, 12, "B5943A") end
      if w > 3.8 and w < 5.2 then band(5, 10.5, "5C3218") end
    end
  elseif cell == "d" then
    door(math.abs(v - 16))
  end
end

-- GROUND: drawn as true perspective shapes so edges stay smooth
local unpack = unpack or table.unpack
local NEAR = 24
local camX, camY, camC, camS = 0, 0, 1, 0

-- scratch tables are reused every frame so memory clean-up doesn't stutter
local WX, WY, D, L = {}, {}, {}, {}
local out, m = nil, 0
local function add(dd, ll)
  out[m+1], out[m+2], out[m+3] = 200 + ll/dd*F, 120 + 16*F/dd, shift(dd)
  m = m + 3
end
local function floorQuad(x1, y1, x2, y2, r, gr, b)
  WX[1], WX[2], WX[3], WX[4] = x1, x2, x2, x1
  WY[1], WY[2], WY[3], WY[4] = y1, y1, y2, y2
  for i = 1, 4 do
    local rx, ry = WX[i] - camX, WY[i] - camY
    D[i], L[i] = rx*camC + ry*camS, -rx*camS + ry*camC
  end
  out = FL[nf+1]
  if not out then out = {}; FL[nf+1] = out end
  out[1], out[2], out[3], m = r, gr, b, 3
  for i = 1, 4 do -- cut off whatever is behind the camera
    local k = i % 4 + 1
    if D[i] >= NEAR then add(D[i], L[i]) end
    if (D[i] >= NEAR) ~= (D[k] >= NEAR) then
      local t = (NEAR - D[i]) / (D[k] - D[i])
      add(NEAR, L[i] + (L[k] - L[i])*t)
    end
  end
  for j = #out, m + 1, -1 do out[j] = nil end
  if m >= 12 then nf = nf + 1 end
end

local function quad(r, hex) local c = rgb(hex); floorQuad(r[1], r[2], r[1]+r[3], r[2]+r[4], c[1], c[2], c[3]) end

-- one stone, fading into the base colour with distance
local RANGE = 120
local function stone(x1, y1, x2, y2, colour, base)
  local rx, ry = (x1+x2)/2 - camX, (y1+y2)/2 - camY
  local d, l = rx*camC + ry*camS, -rx*camS + ry*camC
  if d < 30 or d > RANGE or l > d*0.68 + 12 or l < -d*0.68 - 12 then return end
  local k = d < 65 and 0 or (d - 65)/(RANGE - 65)
  floorQuad(x1, y1, x2, y2, colour[1] + (base[1]-colour[1])*k,
    colour[2] + (base[2]-colour[2])*k, colour[3] + (base[3]-colour[3])*k)
end

-- rows of stones inside one street rectangle
local function paving(r, w, h, stagger, kind, base)
  local x0, y0, x1, y1 = r[1], r[2], r[1]+r[3], r[2]+r[4]
  local ax, bx = math.max(x0, camX - RANGE), math.min(x1, camX + RANGE)
  local ay, by = math.max(y0, camY - RANGE), math.min(y1, camY + RANGE)
  if ax >= bx or ay >= by then return end
  for row = math.floor(ay/h), math.floor(by/h) do
    local off = (row % 2)*stagger
    local top, bot = math.max(y0, row*h + 0.7), math.min(y1, row*h + h - 0.7)
    for col_ = math.floor((ax + off)/w), math.floor((bx + off)/w) do
      local left = math.max(x0, col_*w - off + 0.7)
      local right = math.min(x1, col_*w - off + w - 0.7)
      if right > left and bot > top then
        local cx, cy = col_*w - off + w/2, row*h + h/2
        if kind == "road" or Wd.ground(cx, cy) == "side" then
          stone(left, top, right, bot, Tex.floor(kind, cx, cy), base)
        end
      end
    end
  end
end

local ROAD, SIDE = {Tex.rgb("393B3D")}, {Tex.rgb("66684A")}

local function cityFloor()
  for i = 1, #Wd.walks do quad(Wd.walks[i], "66684A") end
  for i = 1, #Wd.walks do paving(Wd.walks[i], 13, 13, 6, "side", SIDE) end
  for i = 1, #Wd.roads do quad(Wd.roads[i], "393B3D") end
  for i = 1, #Wd.roads do paving(Wd.roads[i], 16, 11, 8, "road", ROAD) end
  local st = Wd.stairs
  for i = 0, math.floor(st[4]/11) - 1 do
    quad({st[1], st[2] + i*11, st[3], 11}, i % 2 == 0 and "75727A" or "4A474E")
  end
end

local function roomFloor(sc)
  local w, h = #sc.map[1]*T, #sc.map*T
  if sc.floor == "plank" then
    quad({0, 0, w, h}, "4A2F1B")
    for x = 0, w - 1, 20 do quad({x, 0, 10, h}, "3D2716") end
  else
    quad({0, 0, w, h}, "3C3A40")
    for ty = 0, #sc.map - 1 do
      for tx = ty % 2, #sc.map[1] - 1, 2 do
        if sc.map[ty+1][tx+1] == "." then quad({tx*T, ty*T, T, T}, "4A474C") end
      end
    end
  end
  for _, r in ipairs(sc.rects) do
    local x, y, rw, rh = r[2], r[3], r[4], r[5]
    if r[1] == "stair" then
      for i = 0, math.floor(rh/12) - 1 do
        quad({x, y + i*12, rw, 12}, i % 2 == 0 and "75727A" or "403E45")
      end
    elseif r[1] == "carpet" then
      quad({x, y, rw, rh}, "7A0D12")
      quad({x + 3, y, 4, rh}, "B5943A"); quad({x + rw - 7, y, 4, rh}, "B5943A")
    end
  end
end

local function cast(sc, x, y, c, s)
  nb, np, nc = 0, 0, 0
  local i = 0
  while i < N do
    local step = 1
    WIDE, TOL, SHADE = 5, 2.2, 0.045
    if V.turning and (i < EDGE or i >= N - EDGE) then step, WIDE, TOL, SHADE = 3, 15, 4, 0.08 end
    nextColumn()
    local k = ((i + step/2)/(N/2) - 1) * 0.66
    local dx, dy = c - s*k, s + c*k
    X = i*5
    if sc then
      local t, side, u, cell = gridRay(sc.map, x, y, dx, dy)
      zbuf[i], unit, par = t, F/t, shift(t)
      bottom, fog = 120 + 16*unit, steps((side == 1 and 1 or 0.75) / (1 + t/(sc.cave and 130 or 330)))
      roomWall(sc, cell, u)
    else
      local t, z, face, u = cityRay(x, y, dx, dy)
      zbuf[i], unit, par = t, F/t, shift(t)
      bottom, fog = 120 + 16*unit, steps(((face == "w" or face == "e") and 0.8 or 1) / (1 + t/340))
      if z then building(z, face, u)
      elseif face == "gate" then gateColumn(u)
      else
        textured(Tex.wall, u, 0, math.floor(u/14) % 2 == 0 and 62 or 54)
      end
    end
    for j = i+1, i+step-1 do zbuf[j] = zbuf[i] end -- what hides people behind walls
    i = i + step
  end
  nf = 0
  camX, camY, camC, camS = x, y, c, s
  if not sc then cityFloor() elseif not sc.cave then roomFloor(sc) end
end

local function sky(sc, ang, eye, t)
  if sc then
    for i = 0, 5 do
      col(sc.cave and (sc.goblin and "0C1008" or "0E0B12") or ({"0C0A0E","121014","17141A","1C191F","221E25","28232A"})[i+1])
      g.rectangle("fill", 0, i*20, 400, 20)
      col((sc.goblin and {"15170D","1B1F11","232815","2C3119","353B1F","3F4525"} or {"1A1618","221D1F","2A2426","332C2D","3C3435","463D3D"})[i+1])
      g.rectangle("fill", 0, 120 + i*20, 400, 20)
    end
    return
  end
  local bands = {"0B0A14","100E1C","171425","1F1A2E","2A2236","3A2A3A","4A3038"}
  for i = 1, 7 do col(bands[i]); g.rectangle("fill", 0, (i-1)*18, 400, i == 7 and 14 or 18) end
  local turn = ang*345
  local mx = (260 - turn) % 2167 - 100
  if mx < 440 then
    g.setColor(0.75, 0.78, 0.85, 0.12); g.circle("fill", mx, 34, 30)
    col("C9CCD8"); g.circle("fill", mx, 34, 17)
    col("9EA2B4"); g.circle("fill", mx-5, 30, 4); g.circle("fill", mx+6, 40, 3)
  end
  for i = 0, 8 do -- long torn storm clouds
    local x = (i*241 - turn + t*4) % 2167 - 100
    if x > -110 and x < 510 then
      local y = 16 + (i*29) % 44
      g.setColor(0.13, 0.11, 0.18, 0.75)
      g.polygon("fill", x-52, y+3, x-18, y-3, x+34, y-4, x+70, y+2, x+28, y+6, x-20, y+7)
      g.setColor(0.13, 0.11, 0.18, 0.5)
      g.polygon("fill", x-8, y+9, x+30, y+6, x+96, y+9, x+40, y+13)
    end
  end
  if V.clouds then V.clouds(turn - eye*4, t) end -- the weather's own, behind the peaks
  for i = 0, 11 do -- jagged dead mountains
    local x = (i*180.6 - turn) % 2167 - 150 + eye*4
    if x > -130 and x < 530 then
      local h = 46 + (i*37) % 48
      col("1C1826"); g.polygon("fill", x-110, 122, x-46, 122-h*0.62, x-30, 122-h*0.5)
      g.polygon("fill", x-110, 122, x, 122-h, x+100, 122)
      g.polygon("fill", x+14, 122-h*0.7, x+34, 122-h*0.86, x+52, 122-h*0.45)
      col("4A4458"); g.polygon("fill", x-13, 122-h*0.86, x, 122-h, x+3, 122-h*0.72)
      if i % 4 == 1 then -- ruined keep growing out of the peak
        local p = 122 - h
        col("1C1826")
        g.polygon("fill", x-24, p+22, x-9, p-4, x+9, p-4, x+22, p+22)
        g.rectangle("fill", x-8, p-24, 16, 22)
        g.rectangle("fill", x-8, p-30, 4, 6); g.rectangle("fill", x-1, p-27, 3, 3)
        g.rectangle("fill", x+5, p-33, 3, 9)
        g.setColor(0.55, 0.2, 0.15); g.rectangle("fill", x-1, p-16, 2, 3)
      end
    end
  end
  g.setColor(0.04, 0.03, 0.06)
  for i = 0, 2 do -- crows
    local x = (i*520 + t*22 - turn) % 2167 - 50
    local y, w = 40 + i*13, math.sin(t*6 + i)*3
    if x < 440 then g.line(x-6, y-w, x, y, x+6, y-w) end
  end
  g.setColor(0.36, 0.24, 0.3, 0.35); g.rectangle("fill", 0, 108, 400, 14)
  col("2A241F"); g.rectangle("fill", 0, 120, 400, 120)
end

-- sc = nil for the city, else {map, floor, wall, height, rects, cave, web}
-- sprites = {{x, y, kind, name}}
-- walls, people and props
local pool = {}
local function farFirst(a, b) return a.d > b.d end

-- one iron post of the jail, with its rails running on to the next post
local function bar(o, eye)
  local k, sx = F/o.d, o.sx + eye*shift(o.d)
  local w = math.max(2, 0.8*k)
  local top, foot = 120 + (16 - 54)*k, 120 + 16*k
  col("2E3034"); g.rectangle("fill", sx - w/2, top, w, foot - top)
  col("7A808A"); g.rectangle("fill", sx - w/2, top, w*0.3, foot - top)
  if o.d2 then
    local k2, sx2 = F/o.d2, o.sx2 + eye*shift(o.d2)
    for _, h in ipairs({27, 6}) do
      col("45484E")
      g.polygon("fill", sx, 120 + (16-h)*k, sx2, 120 + (16-h)*k2, sx2, 120 + (17.5-h)*k2, sx, 120 + (17.5-h)*k)
    end
  end
  if o.lock then
    col("B5943A"); g.rectangle("fill", sx - w, 120 - 1.5*k, w*2, 3*k)
    col("12090B"); g.rectangle("fill", sx - w*0.25, 120 - 0.5*k, w*0.5, 1.2*k)
  end
end

-- Each person is drawn in full detail (lod 1), simpler (2) or not at all (0).
-- The nearest are served first, so a crowd never overloads the console
local function share(budget, ghostly)
  local left, gleft = budget, ghostly
  for i = #list, 1, -1 do
    local o = list[i]
    local z = zbuf[math.floor(o.sx/5)]
    o.lod, o.ghost = 0, false
    if o.kind == "bar" then o.lod = 1
    elseif z and o.d < z then
      local full, far = S.weight(o.kind)
      if F/o.d >= 2.6 and full <= left then o.lod, left = 1, left - full
      elseif far <= left then o.lod, left = 2, left - far end
      if o.lod > 0 and far <= gleft then o.ghost, gleft = true, gleft - far end
    end
  end
end

local function paint(eye, t, names, ghosting)
  for i = 1, nb, 8 do
    g.setColor(B[i+4], B[i+5], B[i+6])
    g.rectangle("fill", B[i] + eye*B[i+3], B[i+1], B[i+7], B[i+2])
  end
  for i = 1, #list do
    local o = list[i]
    local column = math.floor(o.sx/5)
    if o.lod == 0 or (ghosting and not o.ghost) then -- hidden, or over budget
    elseif o.kind == "bar" then
      if zbuf[column] and o.d < zbuf[column] then bar(o, eye) end
    elseif zbuf[column] and o.d < zbuf[column] then
      local k, fy, sx = F/o.d, 120 + 16*F/o.d, o.sx + eye*shift(o.d)
      g.push(); g.translate(sx, fy); g.scale(k, k)
      S.far = ghosting or o.lod == 2
      if o.hurt then -- just been struck: shakes and flashes red
        local solid = g.setColor
        g.setColor = function(r, gr, b, a) solid(r*0.5 + 0.5, gr*0.35, b*0.35, a or 1) end
        if o.hurt % 0.16 < 0.08 then g.setColor = solid end
        g.translate(math.sin(o.hurt*55)*1.6, 0)
        S[o.kind](t)
        g.setColor = solid
      else S[o.kind](t + o.phase) end
      S.far = false
      g.pop()
      if names and o.name and o.d < 220 then
        col("F0E8D0"); g.printf(o.name, sx - 70, math.max(2, fy - (S.tall[o.kind] or 34)*k - 14), 140, "center")
      end
    end
  end
end

-- drunk blur: paint a see-through second copy that swims around the first
local function ghost(eye, t, amount)
  local solid = g.setColor
  g.setColor = function(r, gr, b, a) solid(r, gr, b, (a or 1)*0.45) end
  g.push()
  g.translate(amount*9*math.cos(t*2.1), amount*4*math.sin(t*2.1))
  paint(eye, t, false, true)
  g.pop()
  g.setColor = solid
end

-- where a point on the ground shows on screen, for one eye. nil when it is
-- behind you or right under your feet. also gives how big one step looks there
function V.spot(x, y, eye)
  local rx, ry = x - camX, y - camY
  local d = rx*camC + ry*camS
  if d < 8 then return end
  local l = -rx*camS + ry*camC
  return 200 + l/d*F + eye*shift(d), 120 + 16*F/d, F/d
end
function V.cam() return camX, camY, camC, camS end

-- budget = how much people and props may cost, per eye
-- the blur down each side while turning: see-through bands, deepest at the edge
local BANDS, STREAKS = {80, 62, 42, 20}, {{64, 62}, {76, 164}}
local function soften()
  g.setColor(0.07, 0.06, 0.10, 0.085)
  for i = 1, #BANDS do
    local w = BANDS[i]
    g.rectangle("fill", 0, 0, w, 240); g.rectangle("fill", 400 - w, 0, w, 240)
  end
  g.setColor(0.70, 0.66, 0.78, 0.13) -- two thin speed streaks down each side
  for _, s in ipairs(STREAKS) do
    g.rectangle("fill", 0, s[2], s[1], 2); g.rectangle("fill", 400 - s[1], s[2] + 15, s[1], 2)
  end
end

function V.draw(sc, x, y, ang, sprites, eye, t, drunk, budget)
  local c, s = math.cos(ang), math.sin(ang)
  if eye <= 0 then
    cast(sc, x, y, c, s)
    local n = 0
    for i = 1, #sprites do
      local o = sprites[i]
      local rx, ry = o[1] - x, o[2] - y
      local d = rx*c + ry*s
      if d > 9 and d < 520 then
        n = n + 1
        local e = pool[n]
        if not e then e = {}; pool[n] = e end
        e.d, e.sx, e.kind, e.name, e.hurt = d, 200 + (-rx*s + ry*c)/d*F, o[3], o[4], o[5]
        e.d2, e.lock = nil, o[8]
        e.phase = S.phased[o[3]] and (o[1]*0.073 + o[2]*0.117) % 5 or 0
        if o[3] == "bar" and o[6] then -- where its rails end
          local rx2, ry2 = o[6] - x, o[7] - y
          local d2 = rx2*c + ry2*s
          if d2 > 9 then e.d2, e.sx2 = d2, 200 + (-rx2*s + ry2*c)/d2*F end
        end
        list[n] = e
      end
    end
    for i = #list, n + 1, -1 do list[i] = nil end
    table.sort(list, farFirst)
    if drunk and drunk > 0 then share(math.min(budget or 4400, 3000), 900)
    else share(budget or 4400, 0) end
  end
  sky(sc, ang, eye, t)
  local pts = {}
  for i = 1, nf do
    local q, m = FL[i], 0
    local white = (V.snow or 0)*0.6 -- snow lying on the street
    g.setColor(q[1] + (0.8 - q[1])*white, q[2] + (0.83 - q[2])*white, q[3] + (0.9 - q[3])*white)
    for j = 4, #q, 3 do
      pts[m+1], pts[m+2] = q[j] + eye*q[j+2], q[j+1]
      m = m + 2
    end
    for j = #pts, m + 1, -1 do pts[j] = nil end
    g.polygon("fill", unpack(pts))
  end
  if V.ground and not sc then V.ground(eye) end
  paint(eye, t, true)
  if drunk and drunk > 0 then ghost(eye, t, drunk) end
  if V.turning then soften() end
end

function V.minimap(sc, x, y, ang, ox, oy, pal)
  col("08070A"); g.rectangle("fill", ox-2, oy-2, 86, 70)
  if sc then
    local k = math.min(4, math.floor(82 / #sc.map[1]))
    col("8A8090")
    local known = sc.known -- in the dungeon, only what you have walked past
    for my, r in ipairs(sc.map) do -- one bar per run of open cells
      local from
      for mx = 1, #r + 1 do
        local cell = r[mx]
        local open = (cell == "." or cell == "C" or cell == ">") and (not known or known(mx, my))
        if open and not from then from = mx
        elseif not open and from then
          g.rectangle("fill", ox + (from-1)*k, oy + (my-1)*k, (mx-from)*k, k)
          from = nil
        end
      end
    end
    if known then -- stairs down and chests you have found
      for my, r in ipairs(sc.map) do
        for mx = 1, #r do
          if r[mx] == ">" and known(mx, my) then col("4AD0D0"); g.rectangle("fill", ox + (mx-1)*k, oy + (my-1)*k, k, k) end
        end
      end
      col("C7A96B")
      for _, o in ipairs(sc.chests) do
        local mx, my = math.floor(o[2]/T)+1, math.floor(o[3]/T)+1
        if not o.opened and known(mx, my) then g.rectangle("fill", ox + (mx-1)*k, oy + (my-1)*k, k, k) end
      end
    end
    x, y = x/T*k, y/T*k
    if pal then col("7FCB6A"); g.circle("fill", ox + pal.x/T*k, oy + pal.y/T*k, 2) end
  else
    ox = ox + 12
    local k = 66/Wd.H
    col("5A554C")
    for _, r in ipairs(Wd.roads) do g.rectangle("fill", ox + r[1]*k, oy + r[2]*k, r[3]*k, r[4]*k) end
    for _, z in ipairs(Wd.zones) do
      col(({castle="7A1E2A", shop="A63E14", tavern="8C6D23", crypt="B8332A", shack="3F6A3F", house="8C7A60", cottage="A8845A", wizard="7A48B8"})[z.kind] or "6B7075")
      g.rectangle("fill", ox + z.x*k, oy + z.y*k, z.w*k, z.h*k)
    end
    x, y = x*k, y*k
    if pal then col("7FCB6A"); g.circle("fill", ox + pal.x*k, oy + pal.y*k, 2) end
  end
  col("FFE11A"); g.circle("fill", ox + x, oy + y, 2)
  g.line(ox + x, oy + y, ox + x + math.cos(ang)*6, oy + y + math.sin(ang)*6)
end
return V
