-- YOUR WRITING for the new townsfolk. Replace anything in [BRACKETS].
return {
  -- beg and thanks: one line is picked at random each time
  beg = {
    "Sir, please spare me 1 gold coin.",
    "Please sir, can you spare me 1 gold coin? I have a kid.",
    "Sir, can I please have a gold coin? It would be a blessing.",
  },
  thanks = {
    "Thank you traveler, may the royal ones bless you.",
    "Thanks, maybe I could go down to the dungeons and hunt monsters for gold coins.",
    "Thank you kind traveler, I hope your journey is fulfilled.",
    "Thank you, good sir.",
  },
  -- test quest: the peasant asks to come with you
  follow = {
    "Traveller, may I follow you on your journey? I am quick and I eat very little.",
    "Please, let me come with you. Two pairs of eyes are better than one.",
  },
  followyes = {"Bless you! I will be right behind you.", "I will not let you down. Lead the way, traveller."},
  followno = {"I understand. Safe roads to you, traveller.", "Maybe another day, then."},
  -- talking to your follower
  need = {"Are you still in need of my help?"},
  needyes = {"Ok, let's go to the dungeon. We can find some gold coins down there."},
  needno = {"Ok, bye fellow traveller."},
  -- speech bubbles in fights
  monsters = {
    spider = {
      "Hisss, stop invading my home of ssssilllk!",
      "Hissss, you dare come down to our cave? The orks are the only ones allowed here!",
      "Sssstay a while. My web has room for one more.",
      "Eight eyessss see you. None of them like you.",
      "Hsssk! You broke my thread! That took all night!",
      "Ssssuch warm blood. The hatchlings are sssso hungry.",
    },
    goblin = {
      "Hehehe! Shiny gold coins! Give 'em here!",
      "This is OUR cave! Go find your own hole!",
      "Stab first, loot after. That is the goblin way!",
      "Those are OUR chests! Touch one, lose a finger!",
      "The orks pay good gold coins for a head like yours!",
      "You smell like a tall one. Goblins hate tall ones!",
    },
  },
  dwarf = {"Hello, welcome traveler, to my smithy. What sword would you like? We sell the finest elixirs."},
  -- selling gold nuggets at the smithy (5 nuggets = 1 gold coin)
  sell = "Got gold nuggets, traveller? Five of them buy you one gold coin.",
  sold = {
    "Aye, that is good ore. Fairly weighed, fairly paid in gold coin.",
    "Ha! Dug from the deep, these. Into my forge they go, and gold coin into your purse.",
    "A fine weight. Never let it be said a dwarf shorts you a gold coin.",
  },
  nonuggets = "I need five nuggets for one gold coin. Come back when your pockets are heavier.",
  barkeep = {"Hey, welcome to my tavern, what can I get you?"},
  ork = {"[ORK LINE]"},
}
