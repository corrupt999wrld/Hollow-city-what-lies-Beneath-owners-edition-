-- your saved game. it goes in the usual place, with a second copy beside it in
-- case the power cuts out half way through. if the 3DS refuses to write there,
-- a spare copy goes straight onto the SD card instead
local S = {}
local NAME, BACKUP = "save.lua", "save_backup.lua"
S.spares = {"sdmc:/3ds/lovepotion/hollowcity_save.lua", "sdmc:/hollowcity_save.lua"}

local newest = 0 -- the latest save seen, so a wrong clock cannot muddle the order

-- a number that only goes up, for telling which of two copies is newer
function S.stamp()
  newest = math.max(os.time(), newest + 1)
  return newest
end

local function folder(name) -- from the save folder
  local ok, text = pcall(love.filesystem.read, name)
  return ok and text or nil
end

local function card(path) -- straight off the SD card
  local f = io.open(path, "rb")
  if not f then return end
  local text = f:read("*a")
  f:close()
  return text
end

-- write it, then read it back to be sure it really went in
local function put(name, text)
  local ran, done, why = pcall(love.filesystem.write, name, text)
  if not ran then return false, tostring(done) end
  if not done then return false, tostring(why or "no reason given") end
  if folder(name) ~= text then return false, "the file came back different" end
  return true
end

-- the usual place. returns true, or false and the reason it gave
function S.write(text)
  local ok, why = put(NAME, text)
  if not ok then return false, why end -- the backup keeps the last good one
  put(BACKUP, text)
  for _, path in ipairs(S.spares) do pcall(os.remove, path) end -- out of date now
  return true
end

function S.spare(text)
  for _, path in ipairs(S.spares) do
    pcall(function()
      local f = assert(io.open(path, "wb"))
      f:write(text)
      f:close()
    end)
    if card(path) == text then return true end
  end
  return false
end

-- one of our saves, whole? a cut off file never gets this far
local function parse(text)
  if not text then return end
  local compile = rawget(_G, "loadstring") or load -- the 3DS has loadstring
  local chunk = compile(text, "=save")
  if not chunk then return end
  local ok, t = pcall(chunk)
  if ok and type(t) == "table" and type(t.inv) == "table" then return t end
end

local function age(t) return tonumber(t.stamp) or 0 end

-- the newest copy that can be read. second value: there was a file, but it is ruined
function S.read()
  local found = false
  local function try(text)
    if text then found = true end
    return parse(text)
  end
  local best = try(folder(NAME)) or try(folder(BACKUP))
  for _, path in ipairs(S.spares) do
    local t = try(card(path))
    if t and (not best or age(t) > age(best)) then best = t end
  end
  if not best then return nil, found end
  newest = math.max(newest, age(best))
  return best
end

return S
