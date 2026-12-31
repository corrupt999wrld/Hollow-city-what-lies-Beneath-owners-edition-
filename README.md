# The Hollow City: What Lies Beneath (Owner's Edition)

**.** © Corrupt999wrld, all rights reserved.

## Game overview
A first-person dark fantasy RPG for the original Nintendo 3DS. Walk the city, take quests from the King and the Ork, drink and hear songs at the tavern, gear up at the shops, and go down into mazes full of monsters. Break the law and you go to jail.

Owner's Edition extras: new ATK and stamina elixirs, a new drinking animation, lamps on buildings and indoors, and peasant camps with campfires and thatch beds.

What changed in each update is listed in [CHANGELOG.md](CHANGELOG.md).

## Weather
Clear nights, rain, thunder, storms and snow come and go at random, each for a random time. Storms never last more than five minutes.

In thunder, storms and snow you get cold: after a few seconds out in it the screen warns you, and then your stamina drains until you get indoors or down into a dungeon. Plain rain is harmless.

## Where the files go (must read)
Copy the four files in `3ds-files` to this folder on your SD card:

    3ds/lovepotion/

| File | What it is |
|---|---|
| `HollowCity.3dsx` | The game |
| `HollowCity.png` | Home menu icon |
| `HollowCity.banner.png` | Home menu banner |
| `HollowCity.banner.wav` | Banner sound |

- Replacing an older `HollowCity.3dsx` with the same name keeps your shortcut, and your save should carry over.
- Sound needs the console's DSP firmware (`3ds/dspfirm.cdc`). On a fresh console, dump it first: press L + D-Pad Down + Select, then Miscellaneous options > Dump DSP firmware.
- The `game` folder is the source code. You don't need it on the SD card.

## Home menu icon (forwarding)
You only need to do this once.

1. Get [MULTI-Forwarder](https://github.com/LBpartition/3DS-MULTI-Forwarder) and copy its `3ds` folder to your SD card.
2. Open the Homebrew Launcher and start MULTI-Forwarder.
3. Choose `3ds/lovepotion/HollowCity.3dsx` and press A.
4. Follow the prompts. Press SELECT to preview banner styles and pick **Custom**.

The four files must stay together, with those exact names.

## In game
Press SELECT to see the controls.

## AYN Thor version
It's in the separate AYN Thor repository.
