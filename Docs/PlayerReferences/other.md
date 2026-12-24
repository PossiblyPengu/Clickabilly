# Other players reference

Back to [README](README.md).

## Brick — Archos Jukebox 6000 (2000)

- **Real device:** Archos Jukebox 5000/6000 (9 Dec 2000), 5/6 GB 2.5 in HDD, USB 1.1, MP3 only, 4×AA NiMH. **115 × 82 × 34 mm**, 290 g (Van's Hardware) or 350 g (Wikipedia — conflict). Silver metal shell with thick dark-blue foam corner bumpers (metallic-blue variant mentioned).
- **Display:** **backlit 1-bit character LCD, 2 lines × 16 characters**, upper-left of front, with two small LEDs beside it; titles scroll.
- **Controls:** front legend “ARCHOS Jukebox 6000”; **ON** button, **MENU** button, and a round 4-way disc (▶/❚❚ top, ■ stop bottom, − left, + right; hold ■ ~4 s to power off). No hardware volume (0–15 volume/bass/treble in menus). Ports: headphones/line-out, line-in, USB, 9 V DC.
- **Original UI:** plain 2-line text menus on the character backlight; the notorious “character menu” that motivated Rockbox. No original screenshot found.
- **Open source:** Rockbox Archos Player/Studio port existed and is **retired from master**; last release v3.15 (2021). Character-LCD driver `firmware/drivers/lcd-charcell.c` at tag v3.15 (`https://github.com/Rockbox/rockbox/tree/v3.15`). Use v3.15, not master, for `keymap-player`/Archos references.
- **App today → to fix:** `.rugged` body .72 vs .713 is close and bumpers are modelled, but the app draws a big `.green` list screen and four rows of chunky keys. Real has a 2×16 character LCD (a tiny horizontal window upper-left) and ON + MENU + round 4-way disc. Needs screen treatment and dedicated control layout.
- **References:** https://en.wikipedia.org/wiki/Archos_Jukebox · https://vanshardware.com/reviews/2001/july/010709_Jukebox/010709_Arcos_Jukebox_6000.htm · https://www.manualslib.com/manual/3829949/Archos-Jukebox-6000.html
- **Captured refs:** `/scratchpad/screenshots/archos-jukebox-6000-front-top-hardware-photo-wikimedia-commo.jpg`, `/scratchpad/screenshots/rockbox-running-on-an-archos-jukebox-wikimedia-commons.jpg` (Rockbox on Archos Recorder, not original 6000 firmware)

## Cinema — Archos 605 WiFi (2007, Generation 5)

- **Real device:** 4 GB flash (+SDHC) or 20/30/40 GB HDD. 122 × 82 × 15 mm (30 GB; 20 mm for 80/160 GB), 150–260 g. Black glossy front, silver-white sides.
- **Display:** **4.3 in TFT, 800 × 480 WVGA**, 24-bit, resistive touchscreen, landscape, filling the whole front.
- **Controls:** **touch-only front**; physical strip on the **right edge**: green OK, ▲/▼, ◀/▶, music-note/menu key, +/− volume rocker under “05 series”; speaker grille bottom-left. Ports: 3.5 mm audio, proprietary dock, SDHC, Wi‑Fi 802.11g.
- **Original UI:** dark Gen-5 touch UI — top status bar with ARCHOS wordmark, status icons and clock; grid of tall labelled icon tiles (Video, Music, Photos, Files, Browser, Widgets…) over red/blue wallpaper; bottom bar; Opera browser, Flash, Content Portal.
- **Open source:** no Rockbox. Archos published Gen-5 GPL source; community GFT/arcwelder, openPMA-NG, QTopia.
- **App today → to fix:** `.cinema` body 1.49 matches 1.488; screen aspect 1.384 vs 1.667; draws `.trio` touch buttons on the front, whereas real front has no buttons (controls are a physical right-edge strip). Display `.night` matches dark UI mood; UI should use tile grid/status bar if pursued.
- **References:** https://en.wikipedia.org/wiki/Archos_Generation_5 · archive review https://web.archive.org/web/2008/http://www.arsgeek.com/?p=2819 · specs https://web.archive.org/web/20110726074518/http://www.wikispecs.org/index.php?title=Archos_605_WiFi
- **Captured ref:** `/scratchpad/screenshots/archos-605-wifi-hardware-photo-wikimedia-commons.jpg`

## Plectrum — Cowon D2 (2006, D2+ 2009)

- **Real device:** 2/4/8/16 GB flash, SDHC. **78 × 55.4 × 16.6 mm** (portrait), 91 g; plastic + metal; **black or white**.
- **Display:** 2.5 in TFT, **320 × 240**, 24-bit, resistive touchscreen; front-centre (landscape 4:3 panel in portrait body).
- **Controls:** touchscreen only on the face; **side/top hardware keys − / M / +** and power/hold slider; printed COWON under screen; SD slot, 3.5 mm jack, USB, TV-out.
- **Original UI:** Cowon flash/skin UI — glossy 24-bit icon menu on blue/cyan wallpaper (Music, Video, Picture, Text, FM Radio, Record, Settings); user-replaceable skins (`D2_rs.bin` graphics, `D2_font.bin` font); Now Playing sample: teal/cyan album-art frame, title/artist/album, yellow progress fill, elapsed/total, bottom codec/bitrate/sample-rate strip, top clock/volume. Last firmware 2.59.
- **Open source:** Rockbox **unstable** port (`cowond2`) — keymap `apps/keymaps/keymap-cowond2.c`, `https://www.rockbox.org/wiki/CowonD2Info`; touchscreen grid/pointer modes; SD required.
- **App today → to fix:** `.picture` is **sideways landscape (1.41)** with `.none` touch keys and no side hardware keys; real D2 is **portrait .71** with landscape 4:3 screen at top and side −/M/+ keys. Needs a portrait touch shape with side key strip; display `.azure` close to Cowon blue skin; UI should mimic flash/glossy blue icon menu if pursued.
- **References:** https://en.wikipedia.org/wiki/Cowon_D2 · https://www.cnet.com/pictures/photos-cowon-d2/ · https://www.rockbox.org/wiki/CowonD2Info
- **Captured refs:** `/scratchpad/screenshots/cowon-d2-hardware-photo-flickr-adelgado.jpg`, `/scratchpad/screenshots/cowon-d2-with-screen-on-flickr-doommeer.jpg`

## Memo — Palm Zire 71 (2003)

- **Real device:** 114 × 74 × 17 mm, 150 g; blue metallic front cover (camera half) over silver body; single colour. TI OMAP310 144 MHz, 16 MB, **Palm OS 5.2.1**, SD slot, 0.3 MP camera, 3.5 mm jack, IR, Universal Connector, mono rear speaker.
- **Display:** 3.0 in TN-TFT, **320 × 320 square**, 16-bit colour, portrait, resistive with stylus.
- **Controls:** on-screen silkscreen: Home, Menu, Favourites star, Find magnifier, abc/123 pad, brightness; below them **four hardware app keys** (Calendar, Contacts | **5-way joystick** | Memo, Tasks); shutter button on top-right edge of camera half.
- **Original UI:** Palm OS Garnet launcher (category tabs + icon grid, 160×160-style low-res icons and Palm fonts) with RealOne Mobile Player for MP3s, Photos, Kinoma, camera app. No Zire launcher screenshot found; Palm OS calculator screenshot saved for chrome style only.
- **Open source:** no Rockbox; no open Palm OS source; Palm OS SDK 5/POSE emulator archived.
- **App today → to fix:** `.organiser` body .64 matches .649; screen **.764 vs 1.0 square**; `.trio` touch keys replace the missing aggregate of silkscreen area, four app keys and 5-way joystick; `.day` generic list doesn't evoke Palm OS. Needs square screen, Palm OS launcher chrome/silkscreen area if pursuing fidelity.
- **References:** https://en.wikipedia.org/wiki/Zire_Handheld · https://phonedb.net/index.php?m=device&id=1213 · https://www.manualslib.com/manual/303201/Palm-Zire-71.html
- **Captured refs:** `/scratchpad/screenshots/palm-zire-71-front-photo-wikimedia-commons.jpg`, `/scratchpad/screenshots/palm-os-built-in-calculator-screenshot-wikimedia-commons.jpg`

## Discus — Philips eXpanium (2000)

- **Real device:** eXpanium is a family; 2000 launch generation is **EXP 101/103** (Portable MP3-CD player with MAGIC ESP), followed by EXP 201/203 (2001) etc. Dimensions/weight not found. Round silver CD lid, blue-tinted circular segmented LCD in the centre, three small round keys stacked left, ESP key top-right, rotary VOL wheel on left edge; “eXpanium / PHILIPS” printed below.
- **Display:** circular blue-tinted **segmented LCD** (track/time/MP3 flags); layout/segment set not fully verified. Not a dot-matrix screen.
- **Controls:** as above: three round keys left, ESP top-right, rotary volume wheel left edge, CD lid/latch.
- **Original UI:** fixed CD-player firmware; MP3 32–320 kbps + VBR, no ID3, 45–100 s MAGIC ESP anti-shock; no skins/updates. No open-source firmware/Rockbox.
- **App today → to fix:** `.disc` is a round disc-shaped player — good silhouette/extra disc — but the app draws a rectangular `.green` screen and a joystick with side Back/Play keys. Real has a **circular LCD** and round keys + ESP + rotary volume. Needs circular display style and dedicated Discus controls.
- **References:** manual https://www.manualslib.com/manual/425209/Philips-Exp101-Expanium.html · https://www.manualslib.com/manual/127216/Philips-Expanium-Exp201.html · https://www.ign.com/articles/2001/10/01/philips-expanium-review
- **Captured ref:** `/scratchpad/screenshots/ebay-listing-photo-of-philips-exp201-expanium-mp3-cd-player.jpg`

## Wristy — Casio WMP-1 / WMP-1V (2000)

- **Real device:** WMP-1 (2000) and WMP-1V (2002, rugged velcro band). **54 × 49 × 19 mm** case, 70 g with band; black/dark resin; fixed 32 MB MMC; MP3 only; Li-ion ~4 h.
- **Display:** irregular-shape **monochrome LCD** showing time/date/day, and in Player mode track/time, mode, EQ, volume icons + animated “Flashback Title” characters; LED backlight ~3 s.
- **Controls:** 6 front keys according to spec: Start/Stop, FF, FR, Volume, Mode; photos show blue oval **MODE** left of LCD, two small round keys below it, a large round cluster on the right (▶‖, ⏭, ⏮, M), “LIGHT” on right flank; printed WRIST AUDIO PLAYER / CASIO MP3-32MB; clip-on earphone adapter bottom, USB/charger cradle. Modes: Timekeeping, Alarm, Stopwatch, Setting, Player.
- **Original UI:** watch face + playback info on irregular mono LCD; no source/UI gallery found.
- **Open source:** none found (no Rockbox/firmware dumps).
- **App today → to fix:** `.watch` body .88 vs case ~1.1; screen `.green` large rectangle vs irregular watch LCD; joystick + Back/Play keys vs MODE/round keys/cluster/LIGHT; strap extra is good. Needs watch-specific shape/screen/controls if pursuing exact fidelity.
- **References:** spec https://www.javys.biz/casio/wap/wapspec.htm · manual https://www.manualshelf.com/manual/casio/2002/user-guide-english.html · https://www.casio.com/intl/watches/50th/Heritage/2000s/
- **Captured refs:** `/scratchpad/screenshots/casio-wmp-1v-wrist-audio-player-photo-1-flickr-russelldavies.jpg`, `/scratchpad/screenshots/casio-wmp-1v-wrist-audio-player-photo-2-flickr-russelldavies.jpg`

## Trail — Rio Cali (2003)

- **Real device:** Rio Cali 128 MB and 256 MB (256 sold as Rio Cali Sport). **63.5 × 66 × 20 mm** (nearly square), 62 g with AAA. Rubberised/grippy body with black trim; green (256) and yellow (128) colours; single AAA; SD/MMC slot in battery bay; USB 1.1, headphone jack.
- **Display:** small monochrome LCD with blue LED backlight, ID3 tags; size/resolution unpublished.
- **Controls:** one central **joystick-like 4-way button** handling playback/navigation, plus four other controls; no published label diagram verified.
- **Original UI:** external photo only; manual is the UI reference. No Rockbox/firmware dump/emulator.
- **App today → to fix:** `.sport` body **.58 vs .962** (major silhouette error); it shares the shape with Clip Sport, which is a different device; controls `.keypad` generic; display `.paper` should be blue-backlit mono. Needs its own near-square shape and joystick + 4-key layout.
- **References:** https://www.cnet.com/reviews/rio-cali-review/ · https://www.pocket-lint.com/gadgets/reviews/67723-rio-cali-sport-256mb-mp3/ · manual https://www.instructionsmanuals.com/sites/default/files/2019-06/Rio-Cali128MB-en.pdf
- **Captured ref:** `/scratchpad/screenshots/cnet-rio-cali-review-page-top-product-photo.jpg` (page capture; verify product photo)

## Origin — Diamond Rio PMP300 (1998)

- **Real device:** PMP300; introduced 15 Sep 1998; 32 MB black, later 64 MB translucent green. Sources conflict on size: RadioMuseum 68 × 93 × 20 mm, 85 g vs Wikipedia ≈89 × 64 × 16 mm; use RadioMuseum measured figures and flag. SmartMedia slot, single AA, parallel-port adapter.
- **Display:** **reflective monochrome LCD, no backlight**; shows track number and elapsed time only; no ID3; resolution unpublished.
- **Controls:** grey LCD at top with “DIGITAL” above and “VOL” below; gold circular pad with centre disc marked ⏯/◀◀/▶▶/■, four dark rubber segment keys around; labels “DIAMOND” (left), “RANDOM”, “REPEAT”, “A–B”, “Rio PMP300”; side slide switch, SmartMedia slot, proprietary connector; 4 EQ presets.
- **Original UI:** character LCD text only; no UI screenshot reference found.
- **Open source:** no Rockbox/firmware dump/emulator; software tools (rioutils, Arduino USB-to-parallel CLI).
- **App today → to fix:** `.pioneer` body .71 vs .731 is close; screen `.green` should be reflective grey/paper mono character LCD; joystick + Back/Play keys vs circular transport pad with four segment keys (play/pause, stop, prev, next) and side switches. Needs dedicated control pad/display.
- **References:** https://en.wikipedia.org/wiki/Rio_PMP300 · https://www.radiomuseum.org/r/diamond2_rio_pmp300.html · manual https://manuals.plus/m/d8fb19dbeac8e938d6da339533d2696bc95e083e2c961cc7de17582f3d38db07.pdf
- **Captured ref:** `/scratchpad/screenshots/rio-pmp300-commons-file-rio-pmp300-jpg.jpg`

## Pebble — Bang & Olufsen BeoSound 2 (2002)

- **Real device:** type 9001/9002. **73 mm disc × 23 mm**, 90 g. Polished stainless steel cabinet with hard-rubber keypad; no internal memory (MMC/SD); Li-ion ~8–10 h; USB/charging only via dock; headphone jack on player.
- **Display:** **none — no screen, no LED on the player**. Feedback is acoustic beep patterns; only the dock has a colour LED ring.
- **Controls:** rubber keypad: circular centre **GO**; four surrounding keys with single triangles (up/down = track skip) and double triangles (left/right = cue/folder, also lock combination); volume keys marked with carats; SD under back flap; reset Vol Up + Vol Down + GO 2 s.
- **Original UI:** no visual UI; firmware updated via BeoPlayer (last v2.5).
- **Open source:** no Rockbox/firmware dump/emulator found.
- **App today → to fix:** `.round` body/steel disc are right, but app draws a full `.ice` screen and a joystick with Back/Play keys. Real has GO + four triangle keys + volume carats on a rubber pad and no display. Needs screenless decision + custom keypad control.
- **References:** https://beoworld.org/catalogue/products/beosound/beosound-2-2002 · https://beocentral.com/beosound2mp3player · https://en.wikipedia.org/wiki/BeoSound_2
- **Captured ref:** `/scratchpad/screenshots/beocentral-page-for-beosound-2-mp3-player-with-product-photo.jpg`

## Jellybean — Sony Walkman Bean (2005, NW-E300 series)

- **Real device:** NW-E303 (256 MB), NW-E305 (512 MB), NW-E307 (1 GB); NW-E205/E207 non-FM siblings. 68.2 × 39 × 24.1 mm (verify dimension order), ~45 g; built-in Li-ion ~50 h; Hi-speed USB 2.0 + headphone; FM on E300. Official colour names not found (photos show white/silver).
- **Display:** **1-line organic EL (OLED) display**, blue, small lit window front-left.
- **Controls:** visible in photo: large round metal **VOL +/−** button and smaller round key beside OLED; full map in operating instructions (not fully verified). SonicStage library; folder playback modes incl. repeats/shuffles.
- **Original UI:** single-line blue OLED text/folder browsing; no screenshot gallery found.
- **Open source:** no Rockbox for this model (Sony Rockbox targets are NWZ-E360/370/380 and NW-A1000/3000); no firmware dump/emulator found.
- **App today → to fix:** `.bean` sideways 1.74 matches the landscape bean body (68 × 39 ≈ 1.74); display `.ice` is a full multi-row list, but real is a **single-line blue OLED**; joystick + Back/Play keys vs round volume button/side keys. Needs 1-line display treatment and verified control layout.
- **References:** https://www.sony-asia.com/electronics/support/digital-music-players-nwe-series/nw-e307/specifications · https://www.manualslib.com/manual/321559/Sony-Walkman-Bean-Nw-E307.html
- **Captured refs:** `/scratchpad/screenshots/commons-file-sony-walkman-bean-1-jpg.jpg`, `/scratchpad/screenshots/sony-walkman-bean-plugged-to-computer-commons.jpg`

## Yolk — Sony Rolly (2007, SEP-10 / SEP-30BT)

- **Real device:** approx **104 × 65 × 65 mm**, approx 300 g incl. battery; glossy plastic egg in black or white; Li-ion; mini-USB; Bluetooth 2.0 A2DP/AVRCP; two 20 mm speakers (1.2 W each). 1 GB (press) / 2 GB (Wikipedia) storage.
- **Display:** **no LCD/screen**. Two side **LED lamp bands** change colour by state (blue continuous play, purple shuffle, etc.).
- **Controls:** only **two buttons** (power and playback); six moving parts (2 arms, 2 shoulder joints, 2 wheels) + accelerometer: upright top wheel ring skips tracks, bottom wheel ring changes volume; rotating body adjusts volume; shake while upright + press toggles shuffle. Motion files for choreography.
- **Original UI:** light/sound/motion feedback, no visual screen. Firmware v2.00 archived at `https://archive.org/details/sep-30-bt-v-2-00`; fan site `https://sonyrolly.net/`.
- **Open source:** no Rockbox/firmware RE found.
- **App today → to fix:** `.egg` body .68 is close to upright egg; app draws a `.night` screen and a joystick with Back/Play keys; real has **no screen**, LED bands and two buttons/motorised rings. Needs screenless decision + LED band/controls treatment.
- **References:** https://www.sony.com/en/SonyInfo/News/Press/200709/07-0913/ · https://www.sony.jp/rolly/products_archive/SEP-10BT/ · https://en.wikipedia.org/wiki/Sony_Rolly
- **Captured refs:** `/scratchpad/screenshots/sony-rolly-sep-10-on-stand-commons-file-sony-rolly-on-stand-.jpg`, `/scratchpad/screenshots/sony-rolly-dancing-with-led-bands-commons-file-sony-rolly-da.jpg`

## Dice — MobiBLU DAH-1500i “Cube” (2005)

- **Real device:** DAH-1500i, 512 MB/1 GB/2 GB; **24 × 24 × 24 mm cube**, 18 g; SigmaTel STMP3520; colours incl. black/silver and colourways (official names not found); shipped with cube rubber “crate” case.
- **Display:** **96 × 64 colour OLED** on front below printed mobiBLU logo; shows icon row (volume/play/battery), filename line, bitrate/elapsed, EQ/SRS WOW tag; no backlight (OLED off = black); filenames not ID3; marquee text.
- **Controls:** right side circular cluster — skip back/forward, volume +/−, centre play/power; left side Menu and Hold buttons; bottom microphone/reset pinhole; headphone jack doubles as USB port (proprietary cable).
- **Original UI:** colour OLED icon/status UI with animated boot logo; firmware 100.100.105 → 100.600.616; boot-animation patch tool by Guillaume Tena.
- **Open source:** Rockbox stalled dev page only (`https://www.rockbox.org/wiki/MobibluPort`); no usable port/emulator.
- **App today → to fix:** `.cube` body 1:1 matches (corner already soft), but screen aspect 1.95 vs real **1.5**; `.blue` display vs colour OLED UI; `JoystickControl` with square keypad + Back/Play keys beside vs real right-side circular cluster + left Menu/Hold. Needs cube-specific controls/screen.
- **References:** https://aphnetworks.com/reviews/mobiblu_dah_1500i · https://www.macworld.com/article/178769/mobiblu.html · manual https://www.manualslib.com/manual/116731/Mobiblu-Dah-1500i.html
- **Captured ref:** `/scratchpad/screenshots/mobiblu-dah-1500i-cube-commons-file-mobiblu-dah-1500i-jpg.jpg`
