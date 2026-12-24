# Real-player UI reference

Research gathered to make Clickabilly's skins match the real players as closely as possible: hardware proportions, colours and materials, screen geometry and display technology, control layout and legends, the original firmware UI, and open-source code where it exists.

Sources: official manuals and spec pages (or their archived copies), Wikipedia/EveryMac/RadioMuseum, teardowns and contemporary reviews, Wikimedia Commons photographs, and the Rockbox source tree and wiki. Confidence is marked where it matters; where sources disagree, both figures are given. The "App today" notes describe the skins before the first fidelity pass that followed this research.

> **Since then** every player was rebuilt from measurements, following this research. The sizes and sources now in use are in
> [`Players.md`](../Players.md), and the "App today" notes below are history. Two calls went the other way: the m200
> lies on its side, as in SanDisk's own brochure, and the Shaker keeps its 38 × 69 mm.

## Files

| File | Covers |
| --- | --- |
| [apple.md](apple.md) | All 14 iPod skins (click wheel, nano, shuffle, touch) |
| [sansa.md](sansa.md) | All 13 SanDisk Sansa/Clip skins |
| [zune-iriver-creative.md](zune-iriver-creative.md) | Zune, iRiver and Creative skins |
| [other.md](other.md) | Archos, Cowon, Palm, Philips, Casio, Rio, Diamond, Bang & Olufsen, Sony, MobiBLU |

Reference pictures captured during the research session are listed in this chat's scratchpad at `/scratchpad/PlayerReferenceImages.md` (files under `/scratchpad/screenshots/`).

## How to read an entry

- **Real device** — model numbers, size, weight, colours.
- **Display** — inches, pixels, colour/monochrome, backlight, screenless notes.
- **Controls** — the real physical layout, with legends and side/top controls.
- **Original UI** — what the firmware actually showed, and the best references.
- **Open source** — Rockbox status and source paths, emulators, reverse engineering.
- **App today → to fix** — what the current skin does and the concrete gaps.

A shape's screen aspect can be checked from `Skin.Shape`:

```
screen aspect = screenWidth * aspect / screenHeight
```

## Key findings

### Players whose real hardware has no screen

Four skins currently draw a full display where the real device had none:

| Skin | Real device | Real feedback |
| --- | --- | --- |
| Lapel | iPod shuffle 4th gen | VoiceOver speech; no display |
| Maraca | SanDisk Sansa Shaker | Blue LED ring around Play, audio cues |
| Pebble | Bang & Olufsen BeoSound 2 | Acoustic beeps only; no LED on player |
| Yolk | Sony Rolly | Blue/purple LED bands around the body; motion |

The app needs a way to show Spotify lists and Now Playing on these skins. That is a design choice (see Decisions below), not a bug.

### Tiny or unusual displays

| Skin | Real display | App currently draws |
| --- | --- | --- |
| Brick | Archos Jukebox 6000: 2×16 character backlit LCD | Full colour-style list on `.green` |
| Origin | Rio PMP300: reflective mono character LCD, no backlight | Full `.green` LCD |
| Discus | Philips EXP 101/201: circular blue-tinted segmented LCD | Rectangular `.green` LCD |
| Wristy | Casio WMP-1: small irregular mono watch LCD | Large `.green` rectangle |
| Jellybean | Sony Bean: single-line blue OLED | Full `.ice` list |
| Snippet | Sansa Clip: 128×64 dual-colour OLED (1 yellow + 3 cyan lines) | Single-colour `.blue` LCD |
| Shuttle | Sansa Express: 4-line orange/blue OLED | Single-colour `.blue` LCD |
| Snippet/Clip Zip/Sprint | 96×96 / 128×128 square colour OLED/TFT | Wide rectangular screens |

### Shape and screen geometry mismatches (highest-impact first)

Confirmed differences between the real hardware and the current `Skin.Shape` presets. Screen aspect uses the formula above.

| Skin | Real body (W/H or H×W) | App shape | Problem |
| --- | --- | --- | --- |
| Locket | nano 3G: 69.8 × 52.3 mm (0.749 portrait), screen 1.333 | `.squat` 0.76 | Screen was too wide (1.52 vs 1.33); body aspect already close |
| Nugget | Sansa m200 is **portrait** 35×78.6 mm (0.445) | `.nugget` sideways 2.1 | Drawn wide/landscape with wrong controls |
| Glide | Fuze+ 51.6×97 mm (0.532) | `.pad` 0.58 | No Back/Play keys on real device — touchpad only |
| Duet | Zune 4: 41.4×91.5 mm (0.452), 4:3 screen | `.pad` 0.58, screen 0.93 | Body too wide, screen too square |
| Campfire | Zune 30: 61×112 mm (0.545), 4:3 screen | `.zune` screen 0.94 | Screen aspect wrong; pad is touch not press D-pad |
| Sliver / Ribbon | nano 1G screen 176×132 (1.33); nano 4G 240×320 (0.75) | shared `.slim` 0.94 | Same shape for two opposite screen orientations |
| Vista | View: 49.5×108 mm (0.458), 320×240 | `.vista` 0.49, screen 0.85 | Screen orientation/aspect needs manual check |
| Plectrum | Cowon D2: 55.4×78 mm portrait (0.71) | `.picture` sideways 1.41 | Drawn landscape; real hardware keys on side |
| Brick | Archos 6000: 82×115 mm (0.713) | `.rugged` 0.72 | Body close, screen/controls wrong |
| Trail | Rio Cali: 63.5×66 mm (0.96) | `.sport` 0.58 | Body far too narrow; controls wrong |
| Memo | Palm Zire 71: 74×114 mm (0.649), square 320×320 | `.organiser` screen 0.76 | Screen should be square; controls wrong |
| Cinema | Archos 605: 122×82 mm (1.488), 800×480 | `.cinema` screen 1.38 | Screen should be 1.667; front keys belong on right edge |
| Relay | Sansa Connect: no external antenna | `.antenna` adds an antenna | Remove `.antenna` extra |
| Facet | Zune HD: no front Home button | `.slab` touchKeys `.bar` | Remove bar Home key |
| Sorbet, Pearl, Beacon, etc. | — | close | Minor screen-aspect and UI differences only |

### Controls that do not match the real device

- **Apple 3G (`Ember`)**: four backlit pill keys between screen and touch wheel; app draws four round keys. Fine shape, wrong key style.
- **Apple shuffle 4G (`Lapel`)**: one circular control pad (+/− top/bottom, prev/next sides, play centre) plus VoiceOver button and shuffle switch; app draws a joystick with separate Back/Play keys.
- **Sansa e200 (`Halo`)**: mechanical, blue-lit scroll ring + separate Menu/Power button; app draws the generic iPod wheel with MENU on top.
- **Sansa View (`Vista`)**: lit scroll wheel + separate Home button; app generic wheel.
- **Sansa c200 (`Dash`)**: screen left, keypad right with a separate round Power/Menu button and edge volume/hold sliders; app draws a joystick.
- **Sansa Clip (`Snippet`)**: round 4-way ring + centre select + separate Home key under the screen; app draws a joystick with Back/Play keys.
- **Sansa Clip Zip (`Zipper`)**: 5-way D-pad + raised Back key above-left; app square keypad.
- **Sansa Clip Sport (`Sprint`)**: six keys in a row (back, prev, wide select, next, play/pause, list) + side volume rocker; app keypad.
- **Sansa Fuze+ (`Glide`)**: Synaptics capacitive touchpad under the screen, power button + volume rocker; app Back + pad + Play.
- **Sansa Shaker (`Maraca`)**: single Play/Pause button with LED ring, twist rings top/bottom; app joystick.
- **Zune 30 (`Campfire`)**: pressable circular D-pad ring with Back and Play buttons either side; app uses a touch pad.
- **iRiver H10 (`Groove`)**: only two labelled keys (← and O) beside a vertical touch strip with dots; app has four key columns.
- **Creative Zen Micro (`Marshmallow`)**: touch panel with inline blue icons (no separate side keys); app's four keys around strip.
- **B&O BeoSound 2 (`Pebble`)**: GO centre + four triangle keys + volume carats on a round rubber pad; app joystick.
- **Sony Rolly (`Yolk`)**: two buttons (power, play) plus motorised rings; app joystick.
- **Archos 6000 (`Brick`)**: ON + MENU + round four-way disc; app rows of keys.
- **Philips eXpanium (`Discus`)**: three keys, ESP key, rotary volume wheel on a CD lid; app joystick.
- **Casio WMP-1 (`Wristy`)**: MODE key, small round keys, right-side button cluster, LIGHT; app joystick.
- **Cowon D2 (`Plectrum`)**: touchscreen with side −/M/+ keys and power/hold; app `.picture` has no side keys and is sideways.
- **Archos 605 (`Cinema`)**: touch-only front; hardware keys form a strip on the right edge (OK, ↑↓, ←→, music/menu, volume); app draws three touch buttons.

### Original software UI families

| Family | Real UI language | Reference in docs |
| --- | --- | --- |
| iPod click wheel (3G) | 160×128 mono pixel UI, light blue-grey backlight, dark pixels, inverted selection | Apple.md / Ember |
| iPod click wheel (mini) | 138×110 grayscale, Espy Sans, inverted selection | Apple.md / Sorbet |
| iPod colour (5G, nano 1G) | Light grey menu, black Podium Sans/Myriad-like text, blue highlight, Now Playing with art and scrubber | Apple.md / Pearl, Sliver |
| iPod 2007–2008 (classic 6G, nano 3G/4G) | Black glass, Helvetica, **split-pane** list + preview, Cover Flow in landscape | Apple.md / Marathon, Locket, Ribbon |
| iPod touch / nano 6 / nano 7 | iOS-like SpringBoard/Music apps; nano 6 uses a square icon grid, nano 7 has a Home button | Apple.md / Slate, Summit, Reef, Stamp, Ripple |
| SanDisk colour Sansa (e200/c200/Fuze/View/Connect) | Blue gradient icon menus; Fuze adds album thumbnails in lists; Now Playing with art, progress, time | Sansa.md |
| SanDisk Fuze+ | Horizontal tile carousel with status bar (time, Now Playing, shuffle, repeat, battery) | Sansa.md / Glide |
| SanDisk Clip / Express / m200 | Small OLED text UI; Clip is dual-colour (yellow + cyan); m200 mono text lists | Sansa.md |
| Zune 30/4 | Black "twist" interface, lowercase white type, thin selection marker | Zune-iriver-creative.md / Campfire, Duet |
| Zune HD | Metro: white Zegoe type on black, back circle, underline tabs, bottom icon bar | Zune-iriver-creative.md / Facet |
| iRiver / Creative / Archos / Cowon | Device-specific UIs; no common theme (H10 square colour UI, Zen Micro white mono, Archos char/touch, Cowon skinnable flash UI) | respective docs |

## Open-source and reverse-engineering references

Rockbox is the main source for supported targets (button maps, LCD geometry, target headers) and its simulator can preview target layouts. It is **not** the original firmware look; links and exact paths are in each entry.

Verified keymap files in `Rockbox/rockbox` (`apps/keymaps/`): `keymap-ipod.c`, `keymap-e200.c`, `keymap-c200.c`, `keymap-fuze.c`, `keymap-fuzeplus.c`, `keymap-clip.c`, `keymap-sansa-connect.c`, `keymap-m200.c`, `keymap-h10.c`, `keymap-cowond2.c`, `keymap-zen.c`, `keymap-creativezv.c`, `keymap-creativezvm.c`. The Archos player build is retired from master; use the `v3.15` tag.

Other useful projects found:

- **clicky** — iPod original-firmware emulator (`github.com/daniel5151/clicky`) for several click-wheel iPods.
- **qemu-ios** — iPod touch 1G booting iPhone OS 1.0 (`github.com/devos50/qemu-ios`).
- **Nezu** — Zune 30 emulator (`github.com/ZuneDev/Nezu`); `CUB3D/zuneslayer` kernel exploit; `project-lyra-zune/project-lyra` Zune HD jailbreak.
- **Archos Gen 5** GPL source archives exist; community GFT/arcwelder, openPMA-NG, QTopia.
- **Cowon D2** skin archives (`D2_rs.bin`, `D2_font.bin`) and fan skin tools (iAudiophile).
- **MobiBLU boot-animation patcher** (`guillermito2.net/code/cube`).
- **Palm OS** SDK/POSE emulator archived; no open source ROM.
- No open-source original firmware found for Zune 30/4/HD, Rio Cali/PMP300, BeoSound 2, Sony Bean/Rolly, Casio WMP-1, Philips eXpanium, Creative Zen Micro/MuVo TX, Sansa View/Express/Shaker/Clip Sport.

## Suggested fidelity order

1. **Hardware silhouette and controls** — correct body aspect, screen aspect and control layouts; split shared shapes where real devices differ (Sliver/Ribbon, Duet/Glide, Trail/Sprint); fix obvious wrong layouts above (Locket orientation, Nugget, Glide, Zune, Clip family, character-LCD devices, plectrum portrait).
2. **Display technology and palette** — real backlights/colours: white mono Zen Micro, dual-colour Clip/Express, reflective PMP300, bright colour Sansa UIs, dark Zune/Metro, light split-pane iPod UI, no-display devices.
3. **UI chrome per family** — split-pane iPod classic/nano 3G/4G, Sansa icon grid vs list, Zune twist/Metro, iOS-like touchscreens, Fuze+ tile carousel, pixel/OLED fonts where appropriate.
4. **Screenless and tiny-display policy** — keep the app usable while honouring the original indicator language.

## Decisions needed before implementing

1. **Screenless players (Lapel, Maraca, Pebble, Yolk)** — recommendation: keep a minimal on-device "virtual display" because Clickabilly needs lists and Now Playing, but style it as an appropriate small strip/LED indicator (and add the original physical feedback details such as Rolly LED bands/Shaker LED ring). Alternative: strict emulation with audio/LED-only feedback is not practical for browsing Spotify.
2. **Character/single-line displays (Brick, Origin, Discus, Wristy, Jellybean)** — recommendation: mimic their font, line layout, palette and status indicators inside the existing row list rather than forcing 2-line pagination; strict pagination is more faithful but much less usable.
3. **Depth of software UI** — recommendation: per-family UI chrome/typography/palette (the table above), not pixel-exact clones of every firmware screen; exact clones would duplicate a 20-year-old menu system that Clickabilly replaces with Spotify.
4. **Colours** — only add names the real device shipped in; several current paint lists include unverified or wrong colours (noted per entry).
