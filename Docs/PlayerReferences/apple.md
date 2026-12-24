# Apple iPod reference

Back to [README](README.md).

## Pearl — iPod 5th generation (2005, “iPod video”)

- **Real device:** A1136. 30 GB: 104 × 61 × 11 mm (4.8 oz); 60 GB: 14 mm thick (5.5 oz). White or black polycarbonate front, chromed stainless-steel back.
- **Display:** 2.5 in, 320 × 240 (4:3), 260k-colour transflective LCD, white LED backlight; top ~40% of front.
- **Controls:** touch Click Wheel with MENU top, ⏮ left, ⏭ right, ▶⏸ bottom, unmarked centre Select. Top edge: headphone jack left (TRRS with composite video out), Hold switch right. Bottom: 30-pin dock. No remote jack on 5G.
- **Original UI:** light grey/white menu, black Podium Sans (Myriad-like) text, blue gradient selection bar with chevron; “iPod” title left and battery right; Now Playing with centred title/artist/album, artwork above, scrub bar with elapsed/remaining; no Cover Flow (arrives on 6G). Photos confirm light menu (not black).
- **Open source:** Rockbox **stable** — config `firmware/export/config/ipodvideo.h`, keymap `apps/keymaps/keymap-ipod.c`, wiki `https://www.rockbox.org/wiki/IpodPort`. Original-firmware emulator: `https://github.com/daniel5151/clicky`.
- **App today → to fix:** `.classic` shape is close; screen aspect 1.26 vs 1.33. Display `.day` matches the light menu; tune to real grey/blue selection and Podium-like typography if pursuing UI fidelity. Wheel layout and glow match.
- **References:** https://everymac.com/systems/apple/ipod/specs/ipod_5thgen.html · https://commons.wikimedia.org/wiki/Category:IPod_(5th_generation) · teardowns https://www.ifixit.com/Guide/iPod
- **Captured refs:** `/scratchpad/screenshots/ipod-5th-gen-pearl-front-hardware.jpg`, `/scratchpad/screenshots/ipod-5g-main-menu-screen.jpg`

## Marathon — iPod classic (2007, 6th generation)

- **Real device:** A1238. 80 GB: 103.5 × 61.8 × 10.5 mm, 140 g; 160 GB: 13.5 mm, 162 g. Anodized aluminium front (silver or black) with chromed stainless back; black Click Wheel. Later 120 GB and slim 160 GB revisions share the family.
- **Display:** 2.5 in, 320 × 240, LED-backlit colour LCD; 4:3 at top.
- **Controls:** Click Wheel with white icon legends (MENU / ⏮ / ⏭ / ▶⏸), centre Select. Top: headphone jack + Hold switch. Bottom: 30-pin dock. No headphone video out.
- **Original UI:** 2007 redesign: Helvetica, **split-screen menus** (list on left half, artwork/preview on right), status bar with time left and battery right, blue selection bar with chevron; main menu Music, Videos, Photos, Podcasts, Extras, Settings, Shuffle Songs; Cover Flow; Genius on later firmware; games iQuiz/Klondike/Vortex. The 2007 UI is shared with nano 3G.
- **Open source:** Rockbox **stable** (all classic revisions) — `firmware/export/config/ipod6g.h`, `apps/keymaps/keymap-ipod.c`, `https://www.rockbox.org/wiki/IpodClassicPort`.
- **App today → to fix:** `.classic` shape and `.night` display. Real UI is light split-pane, not dark; needs split-pane layout and Helvetica-style chrome for true fidelity. Screen aspect should move to 1.33.
- **References:** https://everymac.com/systems/apple/ipod/specs/ipod-classic-6th-generation-specs.html · https://commons.wikimedia.org/wiki/Category:IPod_classic_(6th_generation) · teardown https://www.ifixit.com/Guide/iPod/iPod-Classic
- **Captured refs:** `/scratchpad/screenshots/ipod-classic-6g-new-ui-on-screen.jpg`, `/scratchpad/screenshots/ipod-classic-6g-black-hardware.jpg`, `/scratchpad/screenshots/ipod-classic-80gb-front.jpg`

## Encore — iPod U2 Special Edition

- **Real device:** two generations (plus a 4G colour-screen variant), all cosmetic/bundled-content editions with **no U2-specific firmware theme**:
  - 4th gen (26 Oct 2004, A1059): black plastic, red wheel, U2 signatures on back, 20 GB, 2 in 160 × 128 mono screen.
  - 4th gen colour (28 Jun 2005, A1099): 20 GB, 220 × 176 colour.
  - 5th gen (6 Jun 2006, A1136): gloss-black front, red wheel, black metal back with etched signatures, 30 GB, 2.5 in 320 × 240. Enhanced 5.5G 2006–2007.
- **Display / controls / UI:** identical to the base iPod generation. For the app, which uses the 5G `.classic` shape, the reference is the 5G U2 (black body, red wheel and red glow, light iPod UI). Use the 5G UI shots for this skin; the 4G mono UI applies only if modelling the 2004 edition.
- **Open source:** `ipod4g.h` (4G) or `ipodvideo.h` (5G), `keymap-ipod.c`.
- **App today → to fix:** body/wheel colours match the 2006 5G U2. Display `.day` matches 5G light UI. No U2 theme needed. Screen aspect as Pearl.
- **References:** https://www.apple.com/newsroom/2006/06/06Apple-Introduces-the-New-U2-iPod/ · https://everymac.com/systems/apple/ipod/specs/ipod_u2_se_5thgen.html · https://everymac.com/systems/apple/ipod/ipod_faq/differences-between-u2-special-edition-ipods-and-standard-ipods.html
- **Captured ref:** `/scratchpad/screenshots/ipod-u2-special-edition-hardware.jpg`

## Ember — iPod 3rd generation (2003)

- **Real device:** A1040. 104 × 61 × 15.7 mm (10/15 GB) or 18.5 mm (30 GB), 159–176 g. White polycarbonate front only, chrome back.
- **Display:** 2 in, 160 × 128 monochrome (grayscale) LCD, blue-white LED backlight; top ~35%.
- **Controls:** four separate **backlit solid-state buttons in a row between screen and wheel**: MENU, ⏮, ⏭, ▶⏸ (light orange/red through membrane). Below them a touch-sensitive non-mechanical **Touch Wheel** with unmarked centre Select and no legends on the ring. Top: headphone jack, 4-pin remote, Hold switch. Bottom: 30-pin dock.
- **Original UI:** 1-bit pixel UI, white/pale-blue backlit background with dark pixels; pixel font; inverted dark selection bar with chevron; status icons (play/pause, battery) in title bar; main menu Music, Extras, Settings, Shuffle Songs, Backlight, Now Playing; Now Playing “11 of 17” counter, title/artist/album, segmented progress bar, elapsed/remaining. Games (Brick, Solitaire, Parachute, Music Quiz).
- **Open source:** Rockbox “works nicely, needs more work” — `firmware/export/config/ipod3g.h`, `apps/keymaps/keymap-ipod.c`; iPodLinux also runs on 3G.
- **App today → to fix:** `.keys` shape has four **round** keys; real keys are pill/rectangular backlit keys. `.paper` display is close; real backlight is cool blue-white. Need pixel font/inverted selection for true UI fidelity. Screen aspect 1.349 vs 1.25.
- **References:** https://everymac.com/systems/apple/ipod/specs/ipod_3rdgen.html · https://commons.wikimedia.org/wiki/Category:IPod_(3rd_generation)
- **Captured refs:** `/scratchpad/screenshots/ipod-3rd-gen-front-hardware.jpg`, `/scratchpad/screenshots/early-ipod-interface-screenshot.jpg`

## Sorbet — iPod mini (2004, 1st/2nd generation)

- **Real device:** A1051. 91 × 51 × 13 mm, 3.6 oz (~104 g). Anodized aluminium shell with white/clear plastic end caps, microdrive.
  - 1G colours: silver, green, pink, blue, gold (gold dropped on 2G; 2G 4/6 GB).
- **Display:** 1.67 in, 138 × 110 grayscale LCD with LED backlight; upper third.
- **Controls:** first Click Wheel: touch scroll ring with buttons underneath, MENU top, ⏮ left, ⏭ right, ▶⏸ bottom, centre Select; legends grey on 1G, body-coloured on 2G. Top: Hold switch, 3.5 mm jack + remote connector. Bottom: 30-pin dock.
- **Original UI:** grayscale iPod UI with **Espy Sans** (Chicago pixel font replaced starting with mini), inverted selection bar, battery in title bar. Now Playing shows track counter, centred title/artist, segmented progress, elapsed/remaining.
- **Open source:** Rockbox — 1G “audio works, needs optimisation”, 2G **stable** — `ipodmini1g.h`, `ipodmini2g.h`, `keymap-ipod.c`.
- **App today → to fix:** `.mini` shape is very close (screen aspect 1.216 vs 1.25), body aspect matches, colours match 1G. `.paper` display close; Espy Sans grayscale styling vs generic monochrome list could be approximated.
- **References:** https://web.archive.org/web/20060618035455/http://support.apple.com/specs/ipod/iPod_mini.html · https://everymac.com/systems/apple/ipod/specs/ipod_mini.html · https://commons.wikimedia.org/wiki/Category:IPod_mini
- **Captured ref:** `/scratchpad/screenshots/ipod-mini-1st-gen-green-hardware.jpg`

## Sliver — iPod nano 1st generation (2005)

- **Real device:** A1137. 89 × 41 × 6.9 mm, 42.5 g. White or black polycarbonate front with mirror-chrome back; 1/2/4 GB.
- **Display:** 1.5 in colour LCD, 176 × 132 (4:3 landscape), 65k colours, blue-white LED backlight; upper half.
- **Controls:** small Click Wheel (MENU/⏮/⏭/▶⏸ legends in grey, centre Select). Hold switch on top; **headphone jack and 30-pin dock both on the bottom**; no remote jack.
- **Original UI:** 2005 colour iPod UI (same family as 5G): light grey menu, black Podium Sans/Myriad-like type, blue selection bar, album art, Photos; Screen Lock, stopwatch/world clock added. Main menu Music, Photos, Extras, Settings, Shuffle Songs.
- **Open source:** Rockbox **stable** — `firmware/export/config/ipodnano1g.h`, `keymap-ipod.c`.
- **App today → to fix:** shares `.slim` with Ribbon; its screen aspect is 0.942 (nearly square), but nano 1G's real screen is landscape 1.333. Split the shape. `.day` display matches light UI.
- **References:** https://everymac.com/systems/apple/ipod/specs/ipod_nano.html · https://commons.wikimedia.org/wiki/Category:IPod_nano_(1st_generation)
- **Captured refs:** `/scratchpad/screenshots/ipod-nano-1st-gen-black-hardware.jpg`, `/scratchpad/screenshots/ipod-nano-1st-gen-white-black-photo.jpg`

## Locket — iPod nano 3rd generation (2007, “fat nano”)

- **Real device:** A1236. **69.8 × 52.3 × 6.5 mm** (portrait, 0.749 width/height), 49.2 g. Anodized aluminium front + chrome back. Colours: silver, light blue, light green, black, pink, PRODUCT RED.
- **Display:** 2 in, 320 × 240 colour LCD, 204 ppi, **landscape panel** filling the upper half.
- **Controls:** Click Wheel (legends light grey/white), centre Select. **Hold switch moved to the bottom edge** with the headphone jack and 30-pin dock.
- **Original UI:** 2007 Helvetica split-pane UI shared with classic 6G: left list, right preview/art, blue selection bar, time+battery status, Cover Flow, video, games; no Genius.
- **Open source:** Rockbox **unstable** — `ipodnano3g.h`, `keymap-ipod.c`, `https://www.rockbox.org/wiki/IpodNano3GPort`; hardware info at `freemyipod.org/wiki/Nano_3G`.
- **App today → to fix:** `.squat` is portrait 0.76, close to the real 0.749, but its screen was 1.52 instead of 1.333; the fidelity pass corrected that and switched to the light split-pane UI. Missing Pink and PRODUCT RED colours were added; check green label.
- **References:** https://everymac.com/systems/apple/ipod/specs/ipod-3rd-generation-fat-nano-specs.html · https://commons.wikimedia.org/wiki/Category:IPod_nano_(3rd_generation) · https://www.ifixit.com/Guide/iPod/iPod-Nano-3rd-Generation
- **Captured refs:** `/scratchpad/screenshots/ipod-nano-3g-hardware-photo.jpg`, `/scratchpad/screenshots/ipod-nano-3g-ui-screen.jpg`

## Ribbon — iPod nano 4th generation (2008)

- **Real device:** A1285. 90.7 × 38.7 × 6.2 mm, 36.8 g. Curved all-aluminium unibody; nine colours: silver, black, purple, blue, green, yellow, orange, pink, PRODUCT RED (16 GB versions exist). FireWire charging dropped.
- **Display:** 2 in, **240 × 320 portrait** colour LCD, 204 ppi; accelerometer rotates UI to landscape for Cover Flow/video.
- **Controls:** Click Wheel with MENU/⏮/⏭ legends; Hold switch on top; bottom: 3.5 mm TRRS jack + 30-pin dock. New accelerometer: shake to shuffle, tilt to landscape, voice recording, Genius.
- **Original UI:** 2008 Helvetica split-pane/cover-flow design (same family as classic 6G and nano 3G), more stylised backgrounds, Genius, spoken menus, larger-text accessibility, Maze.
- **Open source:** Rockbox **unstable** — `ipodnano4g.h`, `keymap-ipod.c`, `https://www.rockbox.org/wiki/IpodNano4GPort`.
- **App today → to fix:** shares `.slim` with Sliver; nano 4G screen is portrait 0.75 while app shape gives 0.94 — split shape. Display `.night` but real UI is light split-pane; fix.
- **References:** https://everymac.com/systems/apple/ipod/specs/ipod-4th-generation-4g-nano-specs.html · https://www.ifixit.com/Guide/First-Look/iPod/iPod-Nano-4G · https://commons.wikimedia.org/wiki/Category:IPod_nano_(4th_generation)
- **Captured refs:** `/scratchpad/screenshots/ipod-nano-4g-black-full-front.jpg`, `/scratchpad/screenshots/ipod-nano-4g-black-hardware.jpg`

## Lapel — iPod shuffle 4th generation (2010)

- **Real device:** A1373, 2 GB. 29 × 31.6 × 8.7 mm, 12.5 g. Anodized aluminium square with press-fit clip on back. Colours: 2010 silver/black pad, green/blue/orange/pink with white pad; 2012 darker matte range; later gold/slate etc.
- **Display:** **none**. No screen or backlight.
- **Controls:** circular control pad: + top, − bottom, ⏮/⏭ sides, play/pause centre. Separate **VoiceOver button** (press once = track/artist, twice = battery, hold = playlist menu), sliding power/shuffle switch, 3.5 mm jack.
- **Original UI:** spoken VoiceOver only (iTunes-generated voices); no visual UI.
- **Open source:** no Rockbox port (only 1G Shuffle scan page); no emulator found.
- **App today → to fix:** `.badge` body aspect .92 matches .918, but app draws a full display and a joystick + Back/Play keys. Real has a single 5-way circular pad, VoiceOver button and shuffle switch. Needs screenless-display decision and button layout change.
- **References:** https://www.ifixit.com/Teardown/iPod+Shuffle+4th+Generation+Teardown/3559 · https://en.wikipedia.org/wiki/IPod_Shuffle · https://www.rockbox.org/wiki/TargetStatus
- **Captured ref:** `/scratchpad/screenshots/ipod-shuffle-4g-image-from-wikimedia-commons.jpg`

## Stamp — iPod nano 6th generation (2010)

- **Real device:** A1366. 37.5 × 41 × 8.78 mm, 21.1 g. Anodized aluminium with built-in clip, no Click Wheel. Colours: silver, graphite, blue, green, orange, pink, PRODUCT RED.
- **Display:** 1.55 in square multi-touch, 240 × 240 (220 ppi), colour LCD, LED backlit, fills most of front.
- **Controls:** no front button; sleep/wake button on top (OS 1.1 double-click = play/pause/skip), volume buttons, 30-pin dock + 3.5 mm jack; FM radio with RDS, accelerometer (1.2), Nike+iPod. OS 1.0.2 → 1.2.
- **Original UI:** iOS-like 240 × 240 icon grid with glossy icons and white labels on black; 1.2 added larger-button option, Fitness, 18 clock faces (incl. Nixie/Mickey/Kermit). Not iOS.
- **Open source:** Rockbox does not support nano 5G–7G; no emulator found.
- **App today → to fix:** `.stamp` body is square (1.0) while real is 0.915 wide/high; screen square matches. `.night` display is a reasonable start; add iOS-like icon grid/status bar and circular icons for fidelity. TouchKeys `.none` matches.
- **References:** https://www.ifixit.com/Teardown/iPod+Nano+6th+Generation+Teardown/3563 · https://cdsassets.apple.com/live/6GJYWVAV/user/ma1551_ipod_nano_6thgen_user_guide.pdf · https://en.wikipedia.org/wiki/IPod_Nano
- **Captured refs:** `/scratchpad/screenshots/ipod-nano-6g-blue-showing-clock-mode-ui.jpg`, `/scratchpad/screenshots/ipod-nano-6g-image-from-wikimedia-commons.jpg`

## Ripple — iPod nano 7th generation (2012)

- **Real device:** A1446. 76.5 × 39.6 × 5.4 mm, 31 g. Anodized aluminium unibody, no clip, glass front with **Home button (rounded-square glyph)** below screen. Colours 2012+: slate/space grey, silver, pink, yellow, green, blue, purple, PRODUCT RED; 2015 refresh adds gold.
- **Display:** 2.5 in multi-touch, **240 × 432** (202 ppi) colour LCD; video restored.
- **Controls:** Home button, sleep/wake, volume rocker; **Lightning** connector + 3.5 mm jack; Bluetooth 4.0, FM radio, accelerometer/Nike+iPod. Firmware 1.0.4 / 1.1.2.
- **Original UI:** iOS-looking but not iOS: status bar time centre/battery top right, rounded colourful icons with white labels over wallpaper, Home button with iOS square glyph, Helvetica-like sans.
- **Open source:** no Rockbox/emulator found; libgpod 7G support reported by community (unverified).
- **App today → to fix:** `.smallTouch` body aspect .52 matches .518; screen aspect .618 vs real .556 (close); display `.day` vs colourful iOS UI; home button glyph should be rounded square not dot; add iOS-like status bar/icons.
- **References:** https://www.ifixit.com/Teardown/iPod+Nano+7th+Generation+Teardown/10826 · https://cdsassets.apple.com/live/6GJYWVAV/user/ma1624_ipod_nano_2015_user_guide.pdf · https://en.wikipedia.org/wiki/IPod_Nano
- **Captured refs:** `/scratchpad/screenshots/ipod-nano-7g-pink-front-real-photo.jpg`, `/scratchpad/screenshots/ipod-nano-7g-image-from-wikimedia-commons.jpg`

## Slate — iPod touch 1st generation (2007)

- **Real device:** A1213. 110 × 61.8 × 8 mm, 120 g. Black glass front with chrome ring, polished steel back; **no camera, mic or speaker** (piezo buzzer); single home button with rounded-square glyph; **no external volume buttons**; sleep/wake on top; 30-pin + 3.5 mm jack.
- **Display:** 3.5 in multi-touch 480 × 320 (163 ppi), 3:2; portrait panel.
- **Original UI:** iPhone OS 1.1 → 3.1.3 SpringBoard: black background, 4 × 4 icon grid plus 4-icon dock, silver rounded icons, double-tap era. Music and Videos are separate apps (not iPhone's iPod app).
- **Open source:** `qemu-ios` emulates iPod touch 1G booting iPhone OS 1.0 (`https://github.com/devos50/qemu-ios`); iDroid/Android 2.3 via openiBoot; no Rockbox.
- **App today → to fix:** `.touch` body .53 vs .562 slightly narrow; screen .622 vs .667; display `.day` should be iOS black/glossy UI for the launcher/Music; home button glyph square; no volume buttons already implicit (app's hidden phone slider is fine).
- **References:** https://www.ifixit.com/Teardown/iPod+Touch+1st+Generation+Teardown/596 · https://en.wikipedia.org/wiki/IPod_Touch_(1st_generation) · https://arstechnica.com/gadgets/2007/09/the-ipod-meets-the-iphone-a-review-of-the-ipod-touch/
- **Captured ref:** `/scratchpad/screenshots/ipod-touch-1st-generation-front-with-home-screen.jpg`

## Summit — iPod touch 4th generation (2010)

- **Real device:** A1367. 111 × 58.9 × 7.2 mm, 101 g. Black glass front (white option from Oct 2011), stainless back. Adds rear 0.7 MP camera, front VGA FaceTime camera, mic and speaker. Home button with rounded-square glyph; sleep/wake top; volume rocker on left; 30-pin + 3.5 mm.
- **Display:** 3.5 in Retina 960 × 640 (326 ppi), LED backlit, 3:2.
- **Original UI:** iOS 4.1 → 6.1.6: 5 × 4 icon grid + dock, folders, wallpaper, Retina assets, Music app with Cover Flow and album-art Now Playing flip.
- **Open source:** no Rockbox/emulator; jailbreak tools; unofficial iOS 7 port.
- **App today → to fix:** `.touch` body matches .531; screen .622 vs .667; `.night` fits dark UI; home glyph should be rounded square; add iOS-style status bar/icon grid for launcher fidelity.
- **References:** https://www.ifixit.com/Teardown/iPod+Touch+4th+Generation+Teardown/3562 · https://en.wikipedia.org/wiki/IPod_Touch_(4th_generation) · https://en.wikipedia.org/wiki/IPod_Touch
- **Captured ref:** `/scratchpad/screenshots/ipod-touch-4th-generation-front-with-home-screen.jpg`

## Reef — iPod touch 5th generation (2012)

- **Real device:** A1421 (A1509 for 2013 16 GB). 123.4 × 58.6 × 6.1 mm, 88 g. Anodized aluminium unibody; black front for slate/space grey, white front for silver/pink/yellow/blue/RED; rear 5 MP camera/flash, front FaceTime HD, loop button, Lightning, 3.5 mm jack, volume rocker, home button with rounded square, no ambient light sensor.
- **Display:** 4 in Retina IPS, 1136 × 640 (326 ppi), ~16:9 portrait; 6 × 4 icons per screen.
- **Original UI:** iOS 6.0 (mid-2013 16 GB 6.1.3) → 9.3.5; Siri. Music app iOS 6 era.
- **Open source:** no Rockbox/emulator; jailbreaks only.
- **App today → to fix:** `.tall` body .475 and screen .556 match real .518/.563 well; home glyph square; display `.day` vs iOS UI; add iOS-style status bar/icons.
- **References:** https://www.ifixit.com/Teardown/iPod+Touch+5th+Generation+Teardown/10803 · https://en.wikipedia.org/wiki/IPod_Touch_(5th_generation)
- **Captured ref:** `/scratchpad/screenshots/ipod-touch-5th-generation-blue.jpg`
