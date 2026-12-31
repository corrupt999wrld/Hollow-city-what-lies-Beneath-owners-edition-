-- pixel art swords: one design, three metals
local g = love.graphics
local Swords = {}

-- k outline, W L M D blade (shine to shadow), y g G fittings,
-- b B grip, R gem (only the gold sword has a real one)
local HELD = {
    "............k............",
    "...........kWk...........",
    "..........kWMDk..........",
    "..........kWMDk..........",
    ".........kWLMDDk.........",
    ".........kWLMDDk.........",
    "........kWLLMDDDk........",
    "........kWWLMDDDk........",
    "........kWLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLWDDDk........",
    "........kLLLWDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLMDDDk........",
    "........kLLLyDDDk........",
    "........kLLyygDDk........",
    "........kLyyggGDk........",
    ".kkkkkkkkLyyggGDkkkkkkkk.",
    "kyyyyGyyyGyyyggGyyyGyyyyk",
    "kyyyyGyyyGyyyggGyyyGyyyyk",
    "kggggGgggGygRgGGgggGggggk",
    "kggggGgggGggRgGGgggGggggk",
    "kGGGGGGGGGgggGGGGGGGGGGGk",
    ".kkkkkkkkkkGGGkkkkkkkkkk.",
    ".........kBBbbBk.........",
    ".........kbbbbBk.........",
    ".........kbbBBBk.........",
    ".........kBBbbBk.........",
    ".........kbbbbBk.........",
    ".........kbbBBBk.........",
    ".........kBBbbBk.........",
    ".........kbbbbBk.........",
    ".........kbbBBBk.........",
    ".........kBBbbBk.........",
    ".........kbbbbBk.........",
    ".........kbbBBBk.........",
    ".........kBBbbBk.........",
    ".........kbbbbBk.........",
    ".........kygggGk.........",
    "........kyyggggGk........",
    "........kyggRgGGk........",
    "........kgggggGGk........",
    ".........kGGGGGk.........",
    "..........kkkkk..........",
    ".........................",
}
local ICON = {
    ".......k.......",
    "......kWk......",
    ".....kWMDk.....",
    ".....kWMDk.....",
    "....kWLMDDk....",
    "....kWLMDDk....",
    "....kLLMDDk....",
    "....kLLMDDk....",
    "....kLLMDDk....",
    "....kLLMDDk....",
    "....kLLMDDk....",
    "....kLLWDDk....",
    "....kLLMDDk....",
    "....kLLMDDk....",
    "....kLLMDDk....",
    "....kLLMDDk....",
    "....kLLMDDk....",
    "....kLLMDDk....",
    "....kLLyDDk....",
    ".kkkkLyyyDkkkk.",
    "kyyGyyyyyyyGyyk",
    "kggGgggRgggGggk",
    "kGGGGGGGGGGGGGk",
    ".kkkkkbBbkkkkk.",
    ".....kBbbk.....",
    ".....kbbBk.....",
    ".....kbBbk.....",
    ".....kBbbk.....",
    ".....kbbBk.....",
    ".....kgggk.....",
    "....kyggGGk....",
    "....kygRgGk....",
    ".....kGGGk.....",
    "......kkk......",
}

local LOOK = {
  steel = {k="140a0c", W="eef3f4", L="bcc5c8", M="9aa4a9", D="6b737b",
    y="ffd667", g="dc9c2e", G="97601f", b="86502a", B="4b2a1c", R="dc9c2e"},
  bronze = {k="140a0c", W="ffd9a8", L="d9955a", M="bc7a42", D="84502a",
    y="b7b0a6", g="837c74", G="4f4a46", b="5a3420", B="2e1a10", R="837c74"},
  gold = {k="1a0c06", W="fffbd8", L="ffe06a", M="f0bd34", D="b07c14",
    y="ffe58c", g="d79a22", G="88560c", b="8a1c22", B="4a0a10", R="d8252b"},
  -- the Royal Blade: white steel, gold fittings, purple grip, blue stone
  royal = {k="140a18", W="ffffff", L="e4ecff", M="b8c6ee", D="6c7cb8",
    y="ffe58c", g="d79a22", G="88560c", b="5a2484", B="2c1044", R="3c8cff"},
}
for _, pal in pairs(LOOK) do
  for ch, hex in pairs(pal) do
    pal[ch] = {tonumber(hex:sub(1,2), 16)/255, tonumber(hex:sub(3,4), 16)/255, tonumber(hex:sub(5,6), 16)/255}
  end
end
LOOK.dagger = LOOK.gold -- (after the loop, or gold would be converted twice)

-- cover the sword with as few blocks as possible: colours go on in layers,
-- so an earlier block may run under pixels that a later one paints over
local function pack(rows, from)
  from = from or 1
  local count, order, out = {}, {}, {}
  for y = from, #rows do
    for ch in rows[y]:gmatch("[^%.]") do
      if not count[ch] then count[ch] = 0; order[#order+1] = ch end
      count[ch] = count[ch] + 1
    end
  end
  table.sort(order, function(a, b)
    if (a == "k") ~= (b == "k") then return a == "k" end
    if count[a] ~= count[b] then return count[a] > count[b] end
    return a < b
  end)
  local rank = {}
  for i, ch in ipairs(order) do rank[ch] = i end
  local function ok(x, y, r)
    local row = y >= from and rows[y]
    local k = row and rank[row:sub(x, x)]
    return k and k >= r
  end
  for r, c in ipairs(order) do
    local done = {}
    for y = from, #rows do
      for x = 1, #rows[y] do
        if rows[y]:sub(x, x) == c and not done[y*100 + x] then
          -- the widest run from here, then every height under it; keep the best
          local right, bottom, best, bw, bh = x, #rows, 0, 1, 1
          while ok(right, y, r) do right = right + 1 end
          for x2 = x, right - 1 do
            local y2 = y
            while y2 < bottom and ok(x2, y2 + 1, r) do y2 = y2 + 1 end
            bottom = y2
            local got, mx, my = 0, x, y
            for j = y, bottom do
              for i = x, x2 do
                if rows[j]:sub(i, i) == c and not done[j*100 + i] then
                  got, mx, my = got + 1, math.max(mx, i), math.max(my, j)
                end
              end
            end
            if got > best then best, bw, bh = got, mx - x + 1, my - y + 1 end
          end
          for j = y, y + bh - 1 do
            for i = x, x + bw - 1 do done[j*100 + i] = true end
          end
          out[#out+1] = {x-1, y-1, bw, bh, c}
        end
      end
    end
  end
  return out
end
-- the dagger is the same hilt with most of the blade taken out
local CUT, ICUT = 19, 7
local function shorten(rows, keep, cut)
  local out = {}
  for i = 1, #rows do if i <= keep or i > keep + cut then out[#out+1] = rows[i] end end
  return out
end
local SHORT, SICON = shorten(HELD, 8, CUT), shorten(ICON, 7, ICUT)
local held, pommel, icon = pack(HELD), pack(HELD, 61), pack(ICON)
local dheld, dpommel, dicon = pack(SHORT), pack(SHORT, 61 - CUT), pack(SICON)

local function paint(list, pal, ox, oy, s)
  for i = 1, #list do
    local q = list[i]
    local col = pal[q[5]]
    g.setColor(col[1], col[2], col[3])
    g.rectangle("fill", ox + q[1]*s, oy + q[2]*s, q[3]*s, q[4]*s)
  end
end

local S = 2.4 -- size of one pixel on the sword in your hand
-- (0, y) is where the grip meets the crossguard
function Swords.held(look, y)
  local short = look == "dagger"
  paint(short and dheld or held, LOOK[look] or LOOK.steel, -12.5*S, y - (short and 46 - CUT or 46)*S, S)
end
-- the end of the hilt, drawn again after the fist so it shows below the hand
function Swords.pommel(look, y)
  local short = look == "dagger"
  paint(short and dpommel or pommel, LOOK[look] or LOOK.steel, -12.5*S, y - (short and 46 - CUT or 46)*S, S)
end
function Swords.icon(look, x, y)
  if look == "dagger" then return paint(dicon, LOOK.gold, x - 7, y - 12, 1) end
  paint(icon, LOOK[look] or LOOK.steel, x - 7, y - 17, 1)
end

return Swords
