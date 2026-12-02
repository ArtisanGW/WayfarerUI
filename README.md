# Heart Row

A row of hearts for your health with 5 rupees for your power under it, in
place of the player frame, and a gold and free bag slots counter.

Move both in Edit Mode: each shows a blue box to drag while Edit Mode is
open. Each Edit Mode layout keeps its own positions.

- Each heart is a share of your max health; the last one fills in part.
- Each rupee is 20% of your power. Mana rupees are blue; rage, energy and
  the others take their power color.
- Settings (Options > AddOns > Interface > Heart Row, or `/hrow`):
  - Game player frame: shows the game's player frame instead of the hearts
  - Hearts: how many hearts your full health makes (3 to 20)
  - Scale: the size of the hearts
  - Text size: the size of the gold and bags counter

## Your own art

The art is in `Code/Media/` (64x64 PNG with alpha):
- `heart-full.png`, `heart-empty.png`
- `rupee-full.png`, `rupee-empty.png` (32x64)
- `coin.png`, `bag.png`

Replace any of them with your own file of the same name. New or changed
image files show only after a full game restart, not a `/reload`.

## Game limits

- One row of hearts: health values are secret on this client, so the addon
  can't split them over several rows. The hearts follow the game's own health
  bar fill instead.
- The game's player frame is hidden by moving it under a hidden frame. In a
  fight that waits for the fight's end.
- A cast bar locked to the player frame (Edit Mode) hides with it.
