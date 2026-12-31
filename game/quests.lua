-- jobs from the Ork, trials from the King, and the notebook that lists them
local g = love.graphics
local Q = {}
Q.HOUSE = 100 -- gold coins: what the King asks for a house

-- goal = kills needed. count = what counts. steal = where it must come from
Q.list = {
  {id="o_spider", giver="ork", name="Spider Cull", task="Kill 25 tarantulas", goal=25, count="spider", nuggets=15},
  {id="o_palace", giver="ork", name="Palace Job", task="Steal from the palace", steal="palace", nuggets=10},
  {id="o_homes", giver="ork", name="Noble Pockets", task="Rob a royal house", steal="royal", nuggets=5},
  {id="k_dagger", giver="king", name="Dagger Trial", task="Kill 15 monsters", goal=15, count="any", item="royaldagger"},
  {id="k_xp", giver="king", name="Trial of Arms", task="Kill 25 monsters", goal=25, count="any", xp=25},
  {id="k_blade", giver="king", name="Blade Trial", task="Kill 50 monsters", goal=50, count="any", item="royalblade"},
}

-- YOUR WRITING. give = said when you take the job, done = when you finish it.
-- A line still in [BRACKETS] is skipped, so the game never shows it
Q.lines = {
  o_spider = {give="[ORK: asks for the tarantulas]", done="[ORK: the tarantulas are dead]"},
  o_palace = {give="[ORK: asks for something from the palace]", done="[ORK: takes the palace goods]"},
  o_homes  = {give="[ORK: asks you to rob the royals]", done="[ORK: takes the royal goods]"},
  k_dagger = {give="[KING: the first trial]", done="[KING: gives the Royal Dagger]"},
  k_xp     = {give="[KING: the second trial]", done="[KING: praises you]"},
  k_blade  = {give="[KING: the last trial]", done="[KING: gives the Royal Blade]"},
}
function Q.line(q, which)
  local t = Q.lines[q.id] and Q.lines[q.id][which]
  if t and t:sub(1, 1) ~= "[" then return t end
end

function Q.reward(q)
  if q.nuggets then return q.nuggets.." gold nuggets" end
  if q.xp then return q.xp.." XP" end
  return q.item == "royaldagger" and "Royal Dagger" or "Royal Blade"
end

-- where in the bag is something taken from there?
function Q.carried(p, from, items)
  for i, id in ipairs(p.inv) do
    if items[id] and items[id].from == from then return i end
  end
end

function Q.ready(p, q, items)
  local s = p.quests[q.id]
  if not s or s.done then return false end
  if q.steal then return Q.carried(p, q.steal, items) ~= nil end
  return s.n >= q.goal
end

-- a monster died
function Q.kill(p, kind)
  for _, q in ipairs(Q.list) do
    local s = p.quests[q.id]
    if s and not s.done and q.goal and (q.count == "any" or q.count == kind) then
      s.n = math.min(q.goal, s.n + 1)
    end
  end
end

-- the jobs this giver still has for you
function Q.open(p, giver)
  local out = {}
  for _, q in ipairs(Q.list) do
    local s = p.quests[q.id]
    if q.giver == giver and not (s and s.done) then out[#out+1] = q end
  end
  return out
end

function Q.label(p, q, items)
  local s = p.quests[q.id]
  if not s then return q.name.."  (new)" end
  if Q.ready(p, q, items) then return q.name.."  TURN IN" end
  if q.goal then return q.name.."  "..s.n.."/"..q.goal end
  return q.name.."  (taken)"
end

-- one short line for each job you have on the go: {name, how it stands, ready}
-- knight = {name, have, goal} for a guard's task, or nil
function Q.active(p, knight, items)
  local out = {}
  for _, q in ipairs(Q.list) do
    local s = p.quests[q.id]
    if s and not s.done then
      local good = Q.ready(p, q, items)
      out[#out+1] = {q.name, good and "turn in!" or q.goal and (s.n.."/"..q.goal) or "to do", good}
    end
  end
  if knight then
    local good = knight.have >= knight.goal
    out[#out+1] = {knight.name.."'s task", good and "return!" or (knight.have.."/"..knight.goal), good}
  end
  return out
end

-- THE NOTEBOOK ------------------------------------------------------
local function c(r, gr, b, a) g.setColor(r/255, gr/255, b/255, a or 1) end
local function page(x)
  c(222,204,164); g.rectangle("fill", x, 12, 180, 216)
  c(196,176,136)
  for y = 46, 222, 14 do g.rectangle("fill", x + 6, y, 168, 1) end
  c(168,60,50); g.rectangle("fill", x + 12, 14, 1, 212)
end

local function entry(x, y, name, task, note, good)
  c(40,22,14); g.printf(name, x + 18, y, 158, "left")
  c(96,70,48); g.printf(task, x + 18, y + 14, 158, "left")
  if good then c(30,110,40) else c(122,30,24) end
  g.printf(note, x + 18, y + 28, 158, "left")
end

-- knight = {name, have, goal} for a guard's task, or nil
function Q.book(p, knight, items)
  c(16,10,14); g.rectangle("fill", 0, 0, 400, 240)
  c(74,42,24); g.rectangle("fill", 12, 6, 376, 228)
  c(181,148,58)
  for _, q in ipairs({{14,8},{378,8},{14,224},{378,224}}) do g.rectangle("fill", q[1], q[2], 8, 8) end
  page(18); page(202)
  c(52,30,18); g.rectangle("fill", 198, 10, 4, 220)
  c(40,22,14)
  g.printf("THE ORK'S JOBS", 30, 22, 168, "center")
  g.printf("THE KING'S TRIALS", 214, 22, 168, "center")
  local ly, ry = 48, 48
  for _, q in ipairs(Q.list) do
    local s = p.quests[q.id]
    if s and not s.done then
      local good = Q.ready(p, q, items)
      local note = good and ("Ready! "..Q.reward(q))
        or (q.goal and (s.n.."/"..q.goal.."  +"..Q.reward(q)) or ("+"..Q.reward(q)))
      if q.giver == "ork" then entry(18, ly, q.name, q.task, note, good); ly = ly + 44
      else entry(202, ry, q.name, q.task, note, good); ry = ry + 44 end
    end
  end
  if ly == 48 then c(120,96,70); g.printf("No jobs yet.\nSee the Ork.", 36, 62, 158, "center") end
  if ry == 48 and not knight then c(120,96,70); g.printf("No trials yet.\nSee the King.", 220, 62, 158, "center") end
  if knight then
    local good = knight.have >= knight.goal
    entry(202, ry, knight.name.."'s task", "Kill "..knight.goal.." monsters",
      good and ("Return to "..knight.name) or (knight.have.."/"..knight.goal), good)
  end
end

return Q
