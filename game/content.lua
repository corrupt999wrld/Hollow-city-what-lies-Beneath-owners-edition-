-- ALL YOUR WRITING GOES HERE. Replace anything in [BRACKETS].
-- Numbers are starter stats, change them however you like.
return {
  title = "[GAME NAME]",
  town = "[TOWN NAME]",
  dungeon = "[DUNGEON NAME]",

  items = {
    potion = {name="[POTION]", type="heal", power=15},
    sword1 = {name="[WEAPON 1]", type="weapon", power=2},
    sword2 = {name="[WEAPON 2]", type="weapon", power=6},
  },

  -- characters: add more by copying a block
  -- gift = item given on first talk. quest = kill X monsters
  npcs = {
    {id="npc1", name="[CHARACTER 1]",
     intro={"[LINE 1]", "[LINE 2]"},
     waiting={"[NOT DONE YET LINE]"},
     complete={"[QUEST COMPLETE LINE]"},
     after={"[AFTER QUEST LINE]"},
     quest={name="[QUEST 1]", kills=3, reward="sword2", gold=20}},
    {id="npc2", name="[CHARACTER 2]",
     intro={"[LINE 1]"},
     after={"[REPEAT LINE]"},
     gift="potion"},
  },

  monsters = {
    {name="[MONSTER 1]", hp=10, atk=3, gold=4},
    {name="[MONSTER 2]", hp=16, atk=5, gold=8},
  },

  loot = {"potion", "potion", "sword1"}, -- chest drops
}
