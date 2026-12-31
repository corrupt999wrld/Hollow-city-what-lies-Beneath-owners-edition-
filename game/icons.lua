-- pixel icons for the battle buttons (17 x 17)
local g = love.graphics
local Icons = {}
local PAL = {
  k={0.047,0.031,0.039}, W={0.925,0.941,0.973}, M={0.659,0.690,0.745}, D={0.384,0.408,0.471}, g={0.925,0.761,0.282}, G={0.588,0.424,0.118}, r={0.769,0.133,0.149}, R={0.439,0.055,0.086}, b={0.502,0.314,0.157}, B={0.314,0.180,0.086}, l={0.690,0.463,0.243}, s={0.824,0.635,0.486}, c={0.439,0.361,0.267}, C={0.282,0.220,0.157}, w={0.690,0.722,0.784},
}
local ATTACK = {
  "..............kk.",
  ".............kWWk",
  "............kWMk.",
  "...........kWMDk.",
  "..........kWMDk..",
  ".........kWMDk...",
  "........kWMDk....",
  "..k....kWMDk.....",
  ".kgk..kWMDk.k....",
  ".kGgkkWMDk.krk...",
  "..kGgWMDk..krk...",
  "...kGgDk..krrRk..",
  "..klbGgk..krRRk..",
  ".klbBkGgk..kRk...",
  "kgrkk.kGk...k....",
  "krRk...k.........",
  ".kk..............",
}
local BUDDY = {
  ".....kk......k...",
  "...kkcck....kWk..",
  "..kccccck...kWk..",
  ".kccccccCk..kWDk.",
  "kcccccccCCk.kWDk.",
  "kcccccccCCk.kWDk.",
  "kcccsssCCCk.kWDk.",
  "cccsssssCCCkkWDk.",
  "kccsksksCCkkkWDkk",
  "kccsssssCCkgggggG",
  "kccsBBBsCCkkkbbkk",
  ".kccsssCCk.ksssk.",
  ".kCCCCCCCk.ksssk.",
  "kccccCcccck.kbbk.",
  "kccccCcccck.krrk.",
  "kccccCcccck..kk..",
  ".kkkkkkkkk.......",
}
local ITEM = {
  "........k........",
  ".....kkkbkkk.....",
  "....kllkbkbbk....",
  ".....klbbbbk.....",
  ".....kBBBBBk.....",
  "....kggggggGk....",
  "....kkBBBBBkgk...",
  "...klllbbbbbGk...",
  "..klllbbrbbbbgk..",
  ".kllllbrrrbbbBBk.",
  ".klllbrrgrRbBBBk.",
  ".klllbbrrRbBBBBk.",
  ".kllbbbbRbbBBBBk.",
  "..klbbbbbbBBBBk..",
  "...kbbbbbbBBBk...",
  "....kBBBBBBBk....",
  ".....kkkkkkk.....",
}
local RUN = {
  "......kkkkkkk....",
  ".....klllllllk...",
  ".....klllllllk...",
  ".....kBBBBBBBk...",
  ".Dwww.klbbbBk....",
  "......klbbbBk....",
  "......klbbbBk....",
  "......kBBggBk....",
  "Dwwww.klbbbBk....",
  "......klbbbBk....",
  "......kbbbbbkkkk.",
  "......kbbbbblllbk",
  "..Dww.kbbbbbbbbbk",
  "......kbbbbbbbbbk",
  "......kBBBBBBBBBk",
  "......kBBkkkkBBBk",
  ".......kk....kkk.",
}
local function pack(rows, from)
  local used, out = {}, {}
  for y = from or 1, #rows do
    for x = 1, #rows[y] do
      local ch = rows[y]:sub(x, x)
      if ch ~= "." and not used[y*100 + x] then
        local w = 1
        while rows[y]:sub(x+w, x+w) == ch and not used[y*100 + x+w] do w = w + 1 end
        local h = 1
        while rows[y+h] do
          local same = true
          for i = x, x+w-1 do
            if rows[y+h]:sub(i, i) ~= ch or used[(y+h)*100 + i] then same = false end
          end
          if not same then break end
          h = h + 1
        end
        for j = y, y+h-1 do
          for i = x, x+w-1 do used[j*100 + i] = true end
        end
        out[#out+1] = {x-1, y-1, w, h, ch}
      end
    end
  end
  return out
end

-- keyed by the words on the button
local ART = {["Attack"]=pack(ATTACK), ["Buddy Atk"]=pack(BUDDY), ["Item"]=pack(ITEM), ["Run"]=pack(RUN)}

function Icons.draw(name, cx, cy)
  local list = ART[name]
  if not list then return end
  local ox, oy = math.floor(cx - 8.5 + 0.5), math.floor(cy - 8.5 + 0.5)
  for i = 1, #list do
    local q = list[i]
    g.setColor(PAL[q[5]][1], PAL[q[5]][2], PAL[q[5]][3])
    g.rectangle("fill", ox + q[1], oy + q[2], q[3], q[4])
  end
end

return Icons
