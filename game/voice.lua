-- people talk one word at a time, with a hum for every word
local Voice = {}
local snd, last = {}, {}
-- seconds per word, plus a little for every letter
local PACE = {
  knight = {0.20, 0.014}, king = {0.24, 0.016}, dwarf = {0.17, 0.012}, tavern = {0.15, 0.011},
  royal = {0.18, 0.013}, lady = {0.17, 0.012}, man = {0.14, 0.011}, woman = {0.14, 0.011},
  ork = {0.22, 0.016}, spider = {0.14, 0.010}, goblin = {0.10, 0.008},
  vampire = {0.20, 0.014}, bard = {0.16, 0.012}, wizard = {0.19, 0.013},
}
-- the vampire speaks with the nobles' hum, so there are no new voice files
local FILES = {vampire = "royal"}

function Voice.load()
  for name in pairs(PACE) do
    snd[name] = {}
    for i = 1, 3 do
      local ok, a = pcall(love.audio.newSource, "voice/"..(FILES[name] or name)..i..".wav", "static")
      if ok then snd[name][i] = a end
    end
  end
end

local function hum(who)
  local set = snd[who]
  if not (set and #set > 0) then return end
  local i = math.random(#set)
  if i == last[who] then i = i % #set + 1 end
  last[who] = i
  set[i]:stop(); set[i]:play()
end

-- a new thing being said
function Voice.new(text, who)
  local words, ends, at = {}, {}, 1
  while true do
    local a, b = text:find("%S+", at)
    if not a then break end
    words[#words+1], ends[#ends+1], at = text:sub(a, b), b, b + 1
  end
  return {text=text, who=PACE[who] and who or "man", words=words, ends=ends, n=0, t=0, len=0, open=0}
end

-- brings up the next word when its turn comes
function Voice.update(s, dt)
  s.t = s.t + dt
  if s.t < s.len or s.n >= #s.words then return end
  s.n = s.n + 1
  local w, pace = s.words[s.n], PACE[s.who]
  s.open = pace[1] + pace[2]*math.min(#w, 10) -- how long the mouth moves
  local rest = w:find("[%.%?!]$") and 0.24 or w:find("[,;:]$") and 0.1 or 0
  s.t, s.len = 0, s.open + rest
  hum(s.who)
end

function Voice.shown(s) return s.text:sub(1, s.ends[s.n] or 0) end
function Voice.done(s) return s.n >= #s.words end
function Voice.skip(s) s.n, s.t, s.len, s.open = #s.words, 1, 0, 0 end

-- how far through the current word (0 to 1), or nil when quiet
function Voice.beat(s)
  if s.n > 0 and s.t < s.open then return s.t / s.open end
end

return Voice
