# Chakra Crush

A Bejeweled / Candy Crush style match-3 where the gems are the seven chakras. One
self-contained HTML file — no build step, no dependencies, no network calls. Open
`index.html` and play.

Built for touch and mouse alike: swipe or drag a gem toward its neighbour, or tap
one gem and then tap the neighbour. Arrow keys move a cursor and `shift` + arrow
swaps, for keyboard play.

## The seven gates

| Gem | Chakra | Glyph | Tone |
|-----|--------|-------|------|
| Red | Muladhara — Root | square + downward triangle | 396 Hz |
| Orange | Svadhisthana — Sacral | hexagon | 417 Hz |
| Yellow | Manipura — Solar Plexus | nested triangle | 528 Hz |
| Green | Anahata — Heart | hexagram | 639 Hz |
| Blue | Vishuddha — Throat | crescent | 741 Hz |
| Indigo | Ajna — Third Eye | eye | 852 Hz |
| Violet | Sahasrara — Crown | thousand-petal burst | 963 Hz |

Every gem carries a distinct silhouette as well as a distinct colour, so the board
stays readable without relying on hue alone. Match tones are synthesised from each
chakra's solfeggio frequency with the Web Audio API — cascades step the pitch up a
semitone per link in the chain.

Six chakras are in play at first. Sahasrara, the crown, joins the board at level 4.

## Power-ups

| Forged by | Gem | Effect |
|-----------|-----|--------|
| Match of 4 | **Lightning Gem** | Fires a bolt down its entire row *and* column |
| L or T shaped match | **Flame Gem** | Detonates the surrounding 3×3 |
| Match of 5 | **Sahasrara Orb** | Swap onto any gem to banish every gem of that colour |

Power-ups caught in another power-up's blast chain-detonate, so a well-placed
lightning gem can set off a run across the whole board.

### Combining two power-ups

Swapping two power-ups together always works, whether or not it forms a match:

- **Lightning + Lightning** — a three-wide cross
- **Lightning + Flame** — three full rows and three full columns
- **Flame + Flame** — a 5×5 detonation
- **Orb + Lightning** — every gem of that colour becomes lightning, then fires
- **Orb + Flame** — every gem of that colour becomes flame, then erupts
- **Orb + Orb** — the board is cleared entirely

## Modes

**Classic** — endless. Fill the bar to pass the next gate; each level raises the
target. The board reshuffles itself whenever no legal move remains.

**Blitz** — sixty seconds. Every power-up you forge adds two seconds to the clock.

Best score is kept per mode in `localStorage`.

## Scoring

50 points per gem, multiplied by the cascade depth, plus 250 for each power-up
forged and 100 for each one detonated. The cascade multiplier appears over the
board when a chain runs two or more deep.

## Under the hood

Everything is one `<canvas>` and about a thousand lines of plain JavaScript.

- **Match detection** finds horizontal and vertical runs, then unions runs that
  share a cell — which is what makes L and T shapes distinguishable from a plain
  run of four, and decides which power-up gets forged.
- **Resolution** is a small state machine: `swap → clear → fall → clear → …` until
  the board settles, with an illegal swap animating back where it came from.
- **Chain detonation** expands the clear set through a stack, so power-ups swept up
  by another blast fire in turn without recursion depth trouble.
- Gems are drawn as radial-gradient orbs with hand-built glyph paths; particles,
  lightning arcs and blast rings are drawn in the same pass.

`window.__chakra` exposes a small dev hook (board state, legality checks, forced
moves, reshuffle) used by the browser smoke test during development.

## Running it

Open `index.html` in any modern browser. No server needed. It also runs fine from
GitHub Pages or any static host.
