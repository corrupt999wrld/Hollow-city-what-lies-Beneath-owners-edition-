-- lines for the house residents, the law, the knights and the vampires. Edit freely.
return {
  -- the first thing the Ork and the King say. if you write your own first line
  -- in townlines.lua or royals.lua, yours is used instead
  welcome = {
    ork = "Heh, welcome to my hideout, tall one. Touch nothing. You look useful... I got quests for you.",
    king = "Welcome, traveller, to the court of the Hollow City. The realm has need of you, and I have quests for you.",
  },

  -- the Tavern Keeper says this right after his welcome, and it stays up
  -- while you shop
  drinks = "New on the board: coffee for 3 gold coins, ale for 1 gold coin, wine for 5 and cider for 2. Beer and mead, same as ever.",

  -- MORVANE the Sorcerer. he greets you with one of these (each about a
  -- different thing on his shelf) and thanks you with one of the other two
  wizard = {
    greet = {
      "Mind the jars! My Stink Bomb brews a cloud so foul that monsters choke on it for two whole turns.",
      "Step in, step in. Break a Smoke Bomb at your feet and your foes stand dazed. Flee, or strike true.",
      "You smell of the crypts... Take my Garlic Water. One splash on a vampire's bite and the bleeding stops.",
      "Eight legs give you shivers? A dab of Lavender Oil, and no tarantula will touch you for a whole dungeon.",
      "Even a sorcerer must eat. Bread to mend your wounds, dried jerky to put the fire back in your legs.",
    },
    thanks = {
      "A wise choice, traveller. The stars told me you would pick that one.",
      "My thanks! Use it well, and come back alive to buy another.",
    },
  },

  -- said by everyone who lives in a house, one picked at random
  home = {
    "Get out of my house.",
    "Why are you here?",
    "Do you not know how to knock?",
    "Wipe your boots. Better yet, take them back outside.",
    "If you came for my gold coins, you will leave disappointed.",
    "Shut the door, you are letting the night in.",
    "I did not invite you, traveller.",
    "Touch nothing. I count the spoons.",
    "Is there no tavern that will have you?",
    "Make it quick. My supper is getting cold.",
    "The last stranger who walked in left with a broom behind him.",
    "You smell of the dungeons. Stay by the door.",
    "Did the knights send you? I have paid my taxes.",
    "Another wanderer. Does this look like an inn?",
    "State your business, or find the street.",
  },

  -- THE LAWS. every crime costs 5 gold coins and time in the cell.
  -- a knight says one of the lines
  laws = {
    peace = {name="The King's Peace", fine=5, lines={
      "Steel stays low in the Hollow City. Swing it in the dungeons if you must.",
      "One must be peaceful in the Hollow City. Do not make me say it twice.",
      "This is the King's city, not a training yard.",
      "Your blade is restless. Rest it, before I do it for you.",
      "Put that away, traveller. The King's Peace holds on every street.",
      "Frightening good folk is a crime here. Lower your weapon.",
    }},
    assault = {name="Assault", fine=5, lines={
      "Hold, villain! You have struck a citizen under the King's Peace.",
      "I saw that. Every lantern on this street saw that.",
      "The Hollow City has monsters enough below. We need none up here.",
      "Hands off the townsfolk! Your purse will answer for this.",
      "Strike the harmless, pay the crown. That is the law.",
      "Was it worth it, traveller? Let your coin purse decide.",
      "Caught red-handed. Do not run, your boots are not that good.",
      "Another brawler. The magistrate thanks you for your gift.",
      "Halt, criminal! Fists are for the dungeons, not for neighbours.",
      "You there! Assault is a crime, and crimes cost gold coins.",
    }},
    theft = {name="Theft", fine=5, lines={
      "Stop, thief! I saw your hand move.",
      "That does not belong to you, and you know it.",
      "Sticky fingers in the Hollow City? Not while I stand watch.",
      "Thief! Turn out your pockets, now.",
      "The owner saw you, and so the crown saw you.",
      "You would rob your own neighbours? Shameful.",
    }},
    knight = {name="Assault on a Royal Knight", fine=5, lines={
      "You dare raise a hand against a knight of the crown?",
      "Strike a Royal Knight? You are very brave or very foolish.",
      "My armour barely felt it. Your purse will.",
      "Assault on a Royal Knight! Stand still and pay, criminal.",
      "I have fought tarantulas bigger than you. Pay up.",
      "That was a good helm you just dented. It was not cheap.",
      "Treason begins with a swing like that. Do not test me again.",
      "I swore to guard this city, even from the likes of you.",
    }},
  },
  -- said as well when the one you hit is the King or his family
  royalblood = {
    "You struck royal blood! By the crown, you will answer for that.",
    "Hands off the house of Wyrm! The knights are always watching.",
    "Lay a finger on the royal family again and you will regret it.",
  },
  sentence = {
    "To the cell with you.",
    "Come along. The King keeps a room for your sort.",
    "You can think it over behind iron bars.",
    "March. You know where this ends.",
    "Walk. Do not make me carry you.",
    "Into the cell, troublemaker.",
  },
  -- said instead when you have gone on a spree
  spree = {
    "Quite a night you have had. You will be in there a long while.",
    "So many crimes! Get comfortable, you are not leaving soon.",
    "I have lost count of your mischief. The cell has not.",
  },
  confiscate = "And those stolen goods are going back to their owners.",
  broke = "No coin to pay? Then the cell will teach you instead.",

  -- THE JAIL. said when the knight lets you out, one picked at random
  release = {
    "Your time is served. Obey the King and keep your hands to yourself.",
    "Out you come. Keep the King's Peace, or that cell will be waiting.",
    "On your way, traveller. Be good. The King has long ears.",
    "The door is open. Honour the crown and behave yourself.",
    "I hope you learned something in there. Obey the King's law.",
    "Go, and walk softly in the Hollow City. Long live King Edwin.",
  },
  jailed = "Sit quiet. Your time is not up yet.",

  -- KNIGHTS. one is picked at random when you talk to them again
  knight = {
    "Keep to the lanterns after dark, traveller.",
    "I heard scratching under the cobbles last night.",
    "They say something pale walks the deep levels. Bring steel.",
    "The orks pay well. I would not ask what for.",
    "My cousin went below for gold. He came back without his boots.",
    "Long live King Edwin Wyrm.",
    "Do not touch what is not yours. We are always watching.",
    "Spiders first, goblins after. Past that, pray.",
    "The dwarves forge good steel. Mind their prices.",
    "Four ways down, and none of them safe.",
    "If you meet one with red eyes, do not let it near your neck.",
    "I have stood at this post since dawn. My feet are stone.",
    "The King sells houses now. Times are strange.",
    "Buy a stamina elixir before you go down. Trust me.",
    "The tavern is warm, but the mead bites back.",
    "No sleeping on watch. I was only resting my eyes.",
    "Sharpen your blade, traveller. The dark does not wait.",
  },

  -- VAMPIRES. attack and hurt are spoken. claws and bite describe the blow
  vamp = {
    attack = {
      "Your blood smells divine.",
      "Come closer, little morsel.",
      "I have been thirsty for a hundred years.",
      "Hold still. This only stings forever.",
      "How kind of dinner to walk down to me.",
      "The night is long, and you are warm.",
    },
    hurt = {
      "You dare mark me!",
      "That was my finest cloak!",
      "Hsss! Steel... how rude.",
      "I will take that back from your veins.",
      "A scratch. I have had worse from sunlight.",
      "You will pay for that, mortal!",
    },
    claws = {"Claws rake you!", "The claws flash!", "He slashes at you!", "Talons tear in!"},
    bite = {"Fangs sink in!", "He bites your neck!"},
  },
  jailer = "The cell is empty. Keep it that way.",

  -- BOMBS. what each kind of monster says when one goes off.
  -- stink = the stink bomb.  smoke = the smoke bomb, which stuns them
  bombs = {
    stink = {
      spider = {
        "Hsssk! It sssmells like fartsss!",
        "Eight eyesss watering! It smellsss like fartsss!",
        "Sssomething sssmells like old cave fartsss!",
        "My web will sssmell like fartsss for weeksss!",
      },
      goblin = {
        "Pee-yew! Smells like farts!",
        "Smells like farts! Worse than the chief's!",
        "Who let one rip?! Smells like farts in here!",
        "Smells like troll farts! Me eyes!",
      },
      vampire = {
        "Ugh! It smells like farts. How very common.",
        "Three hundred years, and now it smells of farts.",
        "My nose! It smells like farts. Have you no shame?",
        "Even my coffin never smelled of farts like this.",
      },
    },
    smoke = {
      spider = {
        "Hsss! I can't sssee! Which legsss are mine?",
        "Eight eyesss, and not one of them working!",
        "Ssso dizzy... the cave is ssspinning.",
        "Where did you go? Come out, you sssneak!",
      },
      goblin = {
        "Oi! Who put out the torches?",
        "Me head's all wobbly! Which one is you?",
        "Can't see nuffin'! Nobody touch me gold!",
        "Cough, cough! Make the room stop spinning!",
      },
      vampire = {
        "Mist is MY trick, mortal!",
        "I cannot see a thing. How humiliating.",
        "The room spins... I need my coffin.",
        "Cough... you have ruined my evening.",
      },
    },
  },
}
