-- LOVE Potion on the 3DS draws the start of a wrapped line from the wrong
-- letter sheet ("like?" shows as "likev"). So we split the text into lines
-- ourselves and hand the engine one line at a time.
local lg = love.graphics
local raw = lg.printf
local cache, count = {}, 0

-- the same rule the engine uses: break at spaces, spaces at the end don't count
local function split(font, s, width)
  local lines = {}
  for para in (s.."\n"):gmatch("([^\n]*)\n") do
    local line, used = "", false
    for gap, word in para:gmatch("( *)([^ ]+)") do
      local try = line..gap..word
      if used and font:getWidth(try) > width then
        lines[#lines+1] = line
        line = word
      else
        line = try
      end
      used = true
      -- one word wider than the whole box: cut it where it stops fitting
      while #line > 1 and font:getWidth(line) > width do
        local cut = #line - 1
        while cut > 1 and font:getWidth(line:sub(1, cut)) > width do cut = cut - 1 end
        lines[#lines+1] = line:sub(1, cut)
        line = line:sub(cut + 1)
      end
    end
    lines[#lines+1] = line
  end
  return lines
end

function lg.printf(s, x, y, w, align)
  s = tostring(s)
  local font = lg.getFont()
  local key = math.floor(w).."|"..s
  local lines = cache[key]
  if not lines then
    if count > 300 then cache, count = {}, 0 end
    lines = split(font, s, w)
    cache[key], count = lines, count + 1
  end
  local step = font:getHeight()*font:getLineHeight()
  for i = 1, #lines do
    if lines[i] ~= "" then raw(lines[i], x, y + math.floor((i-1)*step), w, align or "left") end
  end
end
