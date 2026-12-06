# Wayfarer UI

A row of hearts for your health with rupees for your power under it, in
place of the player frame, and a gold and free bag slots counter.

Move both in Edit Mode: each shows a blue box to drag while Edit Mode is
open. Like the game's frames, a click selects it and the arrow keys move it
1 px (Shift: 10); with the game's Snap option on, it snaps to the screen, the
game's frames, the other box and the grid. The purse dropped against the
hearts sticks to them and moves with them until dragged away. Each Edit Mode
layout keeps its own positions.

- Each heart is a share of your max health; the last one fills in part.
- Health and power fill in smoothly: the game adds them in ticks every 2
  seconds, and each gain fills in until the next tick, at the ticks' own pace.
  Losses show at once.
- Your power shows as a row of rupees, each an equal share of it, or as one
  long rupee bar. Mana is blue, energy gold; rage and the others take their
  power color. In a druid form your mana rupees stay, the form's power beside them.
- Rupee nameplates (off by default): the game's nameplates show health as one
  long rupee, or a row of 5 rupees (each 20% of health). Red for enemies, gold
  for neutral, green for friendly NPCs, class color for friendly players. Dead
  units grey, tapped ones light grey. Nameplates that are not your target or
  focus are darker, like the game's. Heals on the way show in the game's heal
  green, absorb shields as a white rupee, heal absorbs in dark purple, and the
  game's over-absorb glows at the rupee's tip.
- Settings (Options > AddOns > Interface > Wayfarer UI, or `/wfui`):
  - Game player frame: shows the game's player frame instead of the hearts
  - Hearts: how many hearts your full health makes (3 to 20)
  - Rupee bar: one long rupee instead of a row of rupees
  - Rupees: how many rupees your full power makes (2 to 5)
  - Upright rupees: stands the rupees up (off: they lie on their side)
  - Gold shade: warm gold, amber or pale gold, for the energy rupees, the neutral nameplates and the gold coin
  - Rupee nameplates: the game's nameplates show health as rupees
  - Nameplate row: 5 rupees on each nameplate (off: one long rupee)
  - Battleground class colors: enemy players in battlegrounds in their class color (off: red)
  - Scale: the size of the hearts
  - Text size: the size of the gold and bags counter
  - Interact prompt: with the controller, next to what you can interact with, the button to press and what it does (X Talk, X Loot)
  - Coin icons first: each coin before its number (off: after it)
  - Bag icon last: the bag after the free slots number (off: before it)
  - Cord color: the bag cord in Guild Wars colors: purple, red, blue, gold or green
  - Ruffled bag: the bag with a ruffled top (off: a rounded top)

## Your own art

The art is in `Code/Media/` (64x64 PNG with alpha):
- `heart-full.png`, `heart-empty.png`
- `rupee-full.png`, `rupee-empty.png` (32x64)
- `rupee-bar-full.png`, `rupee-bar-empty.png` (128x32; the 24 pixels at each end keep
  their shape, the middle stretches)
- the same four rupee files ending in `-energy`: energy (gold); `-energy-amber` and
  `-energy-pale` for the other gold shades, as `coin-gold-amber.png` and `coin-gold-pale.png`
- `coin-gold.png`, `coin-silver.png`, `coin-copper.png`, `bag.png`, `bag-ruffle.png` (the bag with a ruffled top)
- `bag-cord.png`: the cord over the bag, white (the game tints it to the Cord color)

Replace any of them with your own file of the same name. New or changed
image files show only after a full game restart, not a `/reload`.

## Game limits

- Smooth filling shows each gain up to 2 seconds after the game gives it:
  the values are secret, so the addon can't guess the next tick, only fill
  in the last one.
- One row of hearts: health values are secret on this client, so the addon
  can't split them over several rows. The hearts follow the game's own health
  bar fill instead.
- The game's player frame is hidden by moving it under a hidden frame. In a
  fight that waits for the fight's end.
- A cast bar locked to the player frame (Edit Mode) hides with it.
- Friendly nameplates in dungeons and raids are forbidden to addons: they keep
  the game's own health bar there.

