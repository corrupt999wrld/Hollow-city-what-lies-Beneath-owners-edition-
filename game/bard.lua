-- THE BARD: his lines, his songs and their stories. Edit freely.
local B = {}

-- one picked at random when you talk to him
B.greet = {
  "Ah, a traveller with mud on their boots. Sit, and let a song wash it off.",
  "Well met! My strings are tuned and my throat is only slightly dry.",
  "You look like someone who has seen the dungeons. Care for a kinder tune?",
  "Welcome to my corner. It is small, but the echoes are excellent.",
  "Ho there! A song for your trouble, or a tale for your patience?",
  "I know that face. It is the face of one who needs a chorus.",
  "Pull up a stool. The fire is warm and my memory is long.",
  "Alive and walking upright? That deserves at least a verse.",
  "Good evening, or morning. Down here the candles never tell me which.",
  "Speak, friend. I trade in melodies and the odd true story.",
}

-- said when you pay for a song
B.thanks = {
  "A gold coin well spent! Listen now, this one is for you.",
  "Bless your generous hand. I shall play it as if the King were listening.",
  "Thank you kindly. That gold coin buys strings, bread and one more day.",
  "You honour me. Tap your foot, it is included in the price.",
  "Ah, the sweet ring of a gold coin. Nearly as sweet as what comes next.",
}

-- suggest = what he says when he puts that song forward
-- story   = told for free, one page per line
B.songs = {
  {name="The Drowned Bell", bpm=84,
    suggest="The night feels heavy. Might I suggest The Drowned Bell? It rings slow and true.",
    story={"Before the city was hollow, a chapel stood by the river. Its bell was cast from the rings of lost sailors.",
      "One spring the river rose and took chapel, priest and bell together. Nobody dug for it.",
      "Some nights it still tolls beneath the streets. Old folk count the strokes and pray it stops before their name."}},
  {name="The Iron Oath", bpm=100,
    suggest="You carry yourself like a soldier. Try The Iron Oath, it marches well.",
    story={"When the first pit opened there was no army. Only a baker, a mason and five farmhands with borrowed spears.",
      "They stood at the gate until dawn and swore no beast would pass while one of them drew breath.",
      "That was the first oath of the royal knights. Watch them at the gate. They still do not sit down."}},
  {name="Ember Under Stone", bpm=80,
    suggest="Been to the smithy? Ember Under Stone will keep that warmth in you.",
    story={"A dwarf named Brannoch kept one coal alive when his mountain hall fell to the dark.",
      "He carried it in his own helmet for forty nights, feeding it splinters from his axe handle.",
      "From that coal he lit a new forge. They say every dwarven blade since is a little bit his."}},
  {name="The Widow's Waltz", bpm=96,
    suggest="Something tender, perhaps? The Widow's Waltz has never failed me.",
    story={"A hunter went below for gold nuggets and promised his wife one last dance when he climbed home.",
      "She waited by the door with a candle. Years went by, and still she set two cups on the table.",
      "Neighbours swear they see her dancing alone. Look closer, they say, and she is not alone at all."}},
  {name="The Goblin's Pocket", bpm=116,
    suggest="You could use a laugh. The Goblin's Pocket! Hold on to your gold coins.",
    story={"A goblin once stole a pocket that could never be filled. He thought himself the luckiest thief alive.",
      "In went gold coins, spoons, a boot, a goose, and at last the goblin's own chief.",
      "The chief is still in there, shouting. If your gold coins go missing, now you know where."}},
  {name="What Lies Beneath", bpm=60,
    suggest="Dare you hear What Lies Beneath? I only play it with my back to a wall.",
    story={"They call it the Hollow City for a reason. Tap your heel, and something far below taps back.",
      "The miners dug past spiders, past goblins, past old bones, until they found a door with no handle.",
      "It was not locked to keep us out, friend. Sleep well."}},
  {name="The Restless Crown", bpm=88,
    suggest="For one of noble bearing? The Restless Crown. The court pretends to like it.",
    story={"A crown is heavier than it looks. Some say the kings of this city can never sit for long.",
      "So they walk, from hall to bedchamber to cell to the great doors, counting every lock twice.",
      "Only when each room is safe do they take the throne again. Until the worry wakes."}},
  {name="Lantern Home", bpm=72,
    suggest="You look weary. Let me play Lantern Home, and rest your bones.",
    story={"A little girl hung a lantern in her window for a brother who went below.",
      "The next night her neighbour hung one too, then the baker, then the whole crooked street.",
      "That is why the city never goes dark. Whoever you are, one of those lights is for you."}},
}

B.now = nil -- the song he was paid to play, until you leave the tavern
return B
