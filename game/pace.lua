-- even frames for the 3DS.
-- the screen refreshes 60 times a second, so a frame has to stay up for 2
-- refreshes (30 a second) or 3 (20). anything in between judders
local P = {rate=1/20}
local stats = {}
local last, woke, lua = 0, 0, 0
local good, slow, hold = 0, 0, 0
local cpu, gpu = 0, 0

local ROOM = 26  -- ms of work that fits in a 30th of a second with some to spare
local LATE = 0.042 -- a frame this long missed its two refreshes

-- at the top of every update: rest until the next frame is due
function P.wait()
  local before = love.timer.getTime()
  last = last + P.rate
  if last > before then love.timer.sleep(last - before)
  elseif before - last > P.rate then last = before end
  local now = love.timer.getTime()
  local took = now - woke
  woke = now

  -- what the last frame cost. only the real console says how long it drew for
  if not love.graphics.getStats then return end
  local s = love.graphics.getStats(stats)
  cpu, gpu = s.cputime or 0, s.gputime or 0
  if cpu <= 0 then return end
  if P.rate < 1/25 then -- going at 30: drop back if frames keep arriving late
    slow = took > LATE and slow + 1 or math.max(0, slow - 0.25)
    if slow >= 3 then P.rate, good, slow, hold = 1/20, 0, 0, 40 end
  else -- at 20: go up once there has been room to spare for a little while
    hold = math.max(0, hold - 1)
    if lua + cpu < ROOM and gpu < ROOM then good = good + 1 else good = 0 end
    if good >= 8 and hold == 0 then P.rate, slow = 1/30, 0 end
  end
end

-- at the bottom of every update: how long the game's own thinking took
function P.done()
  lua = (love.timer.getTime() - woke)*1000
end

-- while you are walking or turning, the bottom screen is redrawn every third
-- frame. the 3DS keeps showing a screen's last picture when a frame leaves it
-- alone, so the time goes into the view instead
local screens = love.graphics and love.graphics.getScreens
if screens then
  local top, n = {}, 0
  love.graphics.getScreens = function()
    local all = screens()
    n = P.moving and (n + 1) % 3 or 0
    if n == 0 then return all end
    local k = 0
    for i = 1, #all do
      if all[i] ~= "bottom" then k = k + 1; top[k] = all[i] end
    end
    for i = #top, k + 1, -1 do top[i] = nil end
    return top
  end
end

return P
