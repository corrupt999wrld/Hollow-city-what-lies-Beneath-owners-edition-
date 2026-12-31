-- your follower: their health, what you have handed them, and their share of the blows
local Mate = {HP = 20, CARRY = 3, ELIXIR = "potion"}

-- a new follower, or one from an older save
function Mate.ready(m, items)
  m.hp = math.max(0, math.min(Mate.HP, m.hp or Mate.HP))
  m.elixirs = m.elixirs or 0
  if m.weapon and not items[m.weapon] then m.weapon = nil end
  return m
end

-- how hard they hit: their blade, or their own little knife
function Mate.power(m, items) return m.weapon and items[m.weapon].power or 3 end

-- their half of one blow. taken = what they already lost this turn
function Mate.share(m, blow, taken)
  return math.max(0, math.min(math.floor(blow/2), m.hp - taken))
end

-- badly hurt (or down)? they drink one of the elixirs you gave them
function Mate.sip(m, items)
  if m.hp > Mate.HP/2 or m.elixirs < 1 then return false end
  m.elixirs = m.elixirs - 1
  m.hp = math.min(Mate.HP, m.hp + items[Mate.ELIXIR].power)
  return true
end

-- blades in your bag that beat the one they hold
function Mate.better(m, inv, items)
  local out, seen, now = {}, {}, Mate.power(m, items)
  for _, id in ipairs(inv) do
    local it = items[id]
    if it and it.type == "weapon" and not it.bow and it.power > now and not seen[id] then
      seen[id] = true
      out[#out+1] = id
    end
  end
  return out
end

-- everything of yours they are holding
function Mate.pockets(m)
  local out = {m.weapon}
  for _ = 1, m.elixirs do out[#out+1] = Mate.ELIXIR end
  return out
end

return Mate
