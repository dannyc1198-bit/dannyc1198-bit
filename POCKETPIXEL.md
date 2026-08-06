# PocketPixel Color

A native iOS handheld-console app. It renders an original "fantasy Game Boy Color"
— a 160×144 indexed framebuffer, a D-pad, A/B/Start/Select, and a cartridge
switcher — and ships with two original games written directly against that
framebuffer.

Everything here is original work. There is no ROM, no BIOS, no emulator core, and
no third-party game data: the console is a stylistic homage, and both games are
originals in the platformer and monster-collecting genres.

## Cartridges

**Super Hopper** — a side-scrolling platformer. Hopper the frog runs, does a
variable-height jump, bounces on Grumblers, collects gems, bonks `?` blocks from
below, and reaches the flag. Three hand-authored stages, three lives, a stage
timer, and a score.

**Critter Quest** — a monster-collecting RPG. Pick one of three starters, explore
three connected areas, find wild critters in tall grass, and fight seven
turn-based trainers up to the summit champion.

- 12 original species across 6 elemental types with a full effectiveness triangle
- 18 moves with PP, same-type attack bonus, critical hits, and damage variance
- Catching with Catch Orbs (odds scale with the target's remaining HP and level)
- Levelling, four-move learnsets, and three evolution lines
- Party of up to six, bag, and a Critter Dex with seen/caught tracking
- Progress saves to `UserDefaults` on every meaningful event

## Controls

| Input | Overworld / Platformer | Battle |
|---|---|---|
| D-pad | Move (diagonals supported) | Move the cursor |
| A | Talk / confirm / jump | Confirm |
| B | Cancel / run (hold in Super Hopper) | Cancel |
| Start | Menu (Team / Bag / Dex / Save) | Advance text |
| Select | New game (on the Critter Quest title screen) | — |

Tap **SWITCH GAME** below the buttons to change cartridges.

## Building and installing on your iPhone

You need a Mac with Xcode 16 or newer. A free Apple ID works — no paid developer
account is required for personal use.

1. `git clone` this repo and open `PocketPixel.xcodeproj`.
2. Select the **PocketPixel** target → **Signing & Capabilities**.
3. Set **Team** to your personal Apple ID team. Xcode manages signing
   automatically; the bundle identifier is `com.dannyc.pocketpixel` — change it if
   Xcode reports that it is already taken.
4. Plug in your iPhone, pick it as the run destination, and press ⌘R.
5. On the phone, approve the developer certificate under
   **Settings → General → VPN & Device Management** the first time.

Free-provisioned builds expire after seven days; re-run from Xcode to renew.

Deployment target is iOS 17.0, portrait only.

## Layout

```
PocketPixel/
  Engine/           Screen (framebuffer + sprites), PixelFont, Input,
                    Cartridge protocol, ConsoleCore (60Hz CADisplayLink loop)
  UI/               SwiftUI console shell, LCD view, touch controls
  Games/
    SuperHopper/    Platformer cartridge (tilemaps, physics, enemies)
    CritterQuest/   RPG cartridge (dex data, world maps, battle system, saves)
```

## Adding your own game

Conform to `Cartridge`, implement `reset()`, `update(input:)`, and
`draw(on:)`, then add an instance to the array in `PocketPixelApp.swift`. The
engine calls you at 60fps and hands you a 160×144 canvas.
