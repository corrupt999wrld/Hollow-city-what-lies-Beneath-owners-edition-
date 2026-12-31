-- King Edwin's routine: a minute on his throne, then he gets up, visits every
-- room of the palace, and sits back down. Round and round
local Wd = require("world")
local K = {}
local SIT, SPEED, LOOK = 60, 40, 6   -- seconds sat, walking speed, stop in a room
local SEAT = {336, 74}               -- where he stands up
local TOUR = {                       -- x, y, how long he stops to look around
  {336, 200}, {336, 268},
  {104, 268}, {110, 196, LOOK},                     -- his own bedchamber
  {104, 268}, {576, 268}, {568, 300, LOOK},         -- the cells
  {576, 268}, {336, 268}, {336, 322, LOOK},         -- the great doors
  {336, 200}, SEAT,
}
local props = Wd.rooms.palace.props
local throne, name
for _, o in ipairs(props) do if o.talk == "king" then throne, name = o, o.name end end
-- solid=0: you can step past him, so he can never trap you in a doorway
local walker = {"king_stand", SEAT[1], SEAT[2], 44, talk="king", name=name, solid=0}
local mode, t, leg = "sit", 0, 1

local function setUp(up) -- swap the sitting king for an empty throne and back
  local at
  for i, o in ipairs(props) do if o == walker then at = i end end
  if up then
    throne[1], throne.talk, throne.name = "throne_empty", nil, nil
    if not at then props[#props+1] = walker end
  else
    throne[1], throne.talk, throne.name = "throne_king", "king", name
    if at then table.remove(props, at) end
  end
end

function K.reset()
  mode, t, leg = "sit", 0, 1
  walker[2], walker[3] = SEAT[1], SEAT[2]
  setUp(false)
end

-- stands still while you talk to him, or while the game is busy elsewhere
function K.halt() if mode ~= "sit" then walker[1] = "king_stand" end end

-- walk toward a spot; true once there. waits if you are in his way
local function go(x, y, dt, px, py)
  local dx, dy = x - walker[2], y - walker[3]
  local d = math.sqrt(dx*dx + dy*dy)
  local step = math.min(d, SPEED*dt)
  if d > 0.01 then
    local nx, ny = walker[2] + dx/d*step, walker[3] + dy/d*step
    if px then
      local after, before = (nx-px)^2 + (ny-py)^2, (walker[2]-px)^2 + (walker[3]-py)^2
      if after < 46^2 and after < before then walker[1] = "king_stand" return false end
    end
    walker[2], walker[3], walker[1] = nx, ny, "king_walk"
  end
  return d - step < 0.01
end

-- px, py: where you are, when you are in the palace
function K.update(dt, px, py)
  if mode == "sit" then
    t = t + dt
    if t >= SIT then
      mode, leg = "walk", 1
      walker[1], walker[2], walker[3] = "king_stand", SEAT[1], SEAT[2]
      setUp(true)
    end
  elseif mode == "look" then
    walker[1] = "king_stand"
    t = t - dt
    if t <= 0 then mode = "walk" end
  elseif go(TOUR[leg][1], TOUR[leg][2], dt, px, py) then
    local wait = TOUR[leg][3]
    leg = leg + 1
    if leg > #TOUR then K.reset()
    elseif wait then mode, t = "look", wait end
  end
end

function K.state() return mode, walker end
return K
