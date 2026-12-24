# SanDisk Sansa / Clip reference

Back to [README](README.md).

## Halo — SanDisk Sansa e200 series (2006)

- **Real device:** e250 (2 GB), e260 (4 GB), e270 (6 GB), e280 (8 GB); e200R Rhapsody edition (Oct 2006); v2 hardware Dec 2007. 88.9 × 43 × ~13–15 mm (thickness sources conflict), 76 g. Glossy black front, brushed alloy back; a silver version is mentioned by owners but no official colour names found.
- **Display:** 1.8 in TFT, **176 × 220 portrait**, colour, upper half; 12 brightness levels.
- **Controls:** **mechanical, gear-like scroll ring** (not touch), bright-blue backlight while rolling, centre select button; **separate round Menu/Power button** (power glyph + “menu”) above-left of the wheel; printed ring legends: up/down arrows and ⏮/⏭. Left side: quick-record button + microSD slot. Hold switch and 30-pin dock on body; 3.5 mm jack.
- **Original UI:** blue/lilac gradient menus with animated slide transitions and a blue icon-grid Music menu; Now Playing has header, album art, title/time, progress bar. Firmware v1 01.02.24 / v2 03.01.16 / e200R 1.0.2.165; FLAC/Ogg via Rockbox only.
- **Open source:** Rockbox **stable** (v1/v2/e200R) — `apps/keymaps/keymap-e200.c`, config `firmware/export/config/sansae200.h`; wiki `https://www.rockbox.org/wiki/SansaE200Port.html`.
- **App today → to fix:** `.halo` shape uses `.wheel` (generic MENU/play/prev/next labels) and no separate Menu/Power key; real is a mechanical blue glowing ring with scroll arrows + track keys and a separate Menu button. Display `.azure` should be brighter Sansa blue gradient; screen 176 × 220 portrait (app screen aspect 0.895 vs 0.8). UI should be Sansa icon grid/blue chrome.
- **References:** https://www.rockbox.org/wiki/SansaE200Port.html · https://en.wikipedia.org/wiki/SanDisk_portable_media_players · https://www.ifixit.com/Document/k2XSf2hwAFO4JEfJ/SanDisk-Sansa-e200-User-Guide.pdf
- **Captured refs:** `/scratchpad/screenshots/wikimedia-commons-sansa1-jpg.jpg` (blue-lit ring + Music icon menu), `/scratchpad/screenshots/wikimedia-commons-sansa-e260-video-jpg-e200-playing-video.jpg`

## Beacon — SanDisk Sansa Fuze (2008)

- **Real device:** 2/4/8 GB; v1 (AS3525) and v2 (AS3525v2). ~79 × 48 × 8 mm, ~60 g. Glossy plastic face, rubberised back. Colours (Wikipedia): black, blue, pink, red, silver, **white**.
- **Display:** 1.9 in TFT, **220 × 176**, colour, top of face. Screen aspect 1.25.
- **Controls:** mechanical scroll wheel with **blue-lit ring**, centre select; **separate round Home button** top-right of wheel with house glyph. Printed ring legends: play/pause top, ⏮ left, ⏭ right, list/options bottom. Proprietary dock connector shared with e200/c200; line-out capable; microSD beside mic.
- **Original UI:** Sansa UI language like e200, faster; album thumbnails beside album names; Music/Photo/Radio/Record/Settings. Now Playing reference from photo: blue “Music” header, cover art, “Pink Floyd / The Wall / One of My Turns”, “◀ 7/7 ▶”, play glyph over progress bar, elapsed 01:53 / −01:44, clock + battery. Firmware 01.02.31/01.03.33 (v1), 02.03.31/02.03.33 (v2); FLAC/Ogg from 1.01.15/1.01.22.
- **Open source:** Rockbox **stable** — `apps/keymaps/keymap-fuze.c`, `https://www.rockbox.org/wiki/SansaFuze.html`.
- **App today → to fix:** `.card` shape + `.homeWheel` layout now match the physical wheel/home-button arrangement and screen aspect (1.21 vs 1.25). Add **White** paint. Tune display/UI toward the blue Sansa header/Now Playing layout (app `.azure` is close in mood).
- **References:** https://www.rockbox.org/wiki/SansaFuze.html · https://en.wikipedia.org/wiki/Sansa_Fuze · https://www.rockbox.org/wiki/SansaAMS.html
- **Captured ref:** `/scratchpad/screenshots/wikimedia-commons-sansafuze-jpg-sansa-fuze.jpg` (Now Playing + lit ring + Home key)

## Dash — SanDisk Sansa c200 series (2006)

- **Real device:** c240 (1 GB), c250 (2 GB); v1 and v2. 80 × 35 × 15 mm, 40 g. Colours: black, red, pink, blue.
- **Display:** 1.4 in 64k-colour LCD, **132 × 80**, on the **left** when held horizontally; keypad on the right.
- **Controls:** keypad right of screen: square centre Select with ⏮/⏭ either side; **separate round Power/Menu button** bottom-right; two white slider switches on one long edge (volume rocker; record/hold). Removable Li-ion, proprietary dock/USB, 3.5 mm jack, microSD.
- **Original UI:** nearly identical to e200: same icon language, scrolling vertical lists, album art, JPEG/BMP slideshows. Firmware 01.01.07 / 03.02.05.
- **Open source:** Rockbox **stable** — `apps/keymaps/keymap-c200.c`, `https://www.rockbox.org/wiki/SansaC200Port.html`.
- **App today → to fix:** `.tablet` sideways body 2.1 vs real 2.29, screen aspect 1.42 vs 1.65; `JoystickControl` does not match c200's keypad (Select + ⏮/⏭ + separate Menu button) nor the edge sliders. Needs a dedicated c200 control layout and blue icon-grid UI.
- **References:** https://en.wikipedia.org/wiki/SanDisk_portable_media_players · archive review https://web.archive.org/web/20160828073917/http://anythingbutipod.com/2006/11/sandisk-sansa-c200-review/
- **Captured ref:** `/scratchpad/screenshots/wikimedia-commons-c200-jpg-sansa-c200-front.jpg`

## Vista — SanDisk Sansa View (2007)

- **Real device:** 8/16 GB, announced Sep 2007; microSDHC. **108 × 49.5 × 8.8 mm**, 82.2 g. Glossy black; no colour options found.
- **Display:** 2.4 in TFT, **320 × 240** colour (screen orientation/aspect needs confirmation from manual: 4:3 landscape panel vs app's portrait-ish 0.85).
- **Controls:** backlit **scroll wheel** plus a **separate Home button**; wheel perimeter and Home light blue, with play/pause, options and home icons lit; icons/controls rotate in landscape video mode. Left side: mic + power/hold slider; right side: microSD/SDHC slot; 30-pin Sansa connector; 3.5 mm jack.
- **Original UI:** circular icon menu with three icons visible at once (current at bottom, next behind) — Gear Diary; menu switches to text list (Music, Photo, Voice, Video, Extras, Settings). Firmware 1.03.02; nVidia GoForce 6100.
- **Open source:** Rockbox **not usable** (LCD/GPIO unsolved, no View keymap) — `https://www.rockbox.org/wiki/SansaView.html`; original firmware uses the same dummy DSA signature as e200v1 and can be modified/flashed.
- **App today → to fix:** `.vista` body .49 vs .458; screen aspect .845 likely wrong orientation; generic wheel lacks separate Home button/lit perimeter icons. Needs wheel + Home layout and Sansa menu styling.
- **References:** https://geardiary.com/2008/01/11/review-sandisk-sansa-view-could-this-be-perfection-in-a-box/ · https://www.engadget.com/2007-09-10-the-sandisk-sansa-view-returns.html · https://www.rockbox.org/wiki/SansaView.html

## Relay — SanDisk Sansa Connect (2007)

- **Real device:** 4 GB, US only, engineered by Zing with Yahoo!. 91 × 52 × 16 mm, 77–79 g. Black; no official colour names found. Built-in speaker; microSD under shell; no FM.
- **Display:** 2.2 in QVGA colour TFT (Rockbox: CT022TND4 V.6 M1-B).
- **Controls:** mechanical scroll wheel; **volume rocker** on side; separate Previous and Right keys above the wheel; dock connector with I²C/UART pins; holding PREV boots original firmware.
- **Original UI:** Linux 2.6.4 + Busybox/uClibc; UI written in .NET on **Mono** plus LUA scripts and PNG assets, GPG-signed; boot splash with five colour balls; Wi-Fi streaming from Yahoo! LAUNCHcast, Flickr photos, on-device store. Firmware 1.2.0.53385. Original UI source notes: `https://www.rockbox.org/wiki/SansaConnectOriginalFirmware.html`.
- **Open source:** Rockbox port **in progress/unusable** (LCD 100%, keys 90%, Wi-Fi 5%); keymap `apps/keymaps/keymap-sansa-connect.c`; bootloader `https://github.com/desowin/zsitool`; wiki `https://www.rockbox.org/wiki/SansaConnect.html`.
- **App today → to fix:** `.antenna` adds an **external antenna that the real Connect does not have** — remove. Body aspect .56 matches .571; screen aspect 1.09 vs 1.33. Wheel layout needs mechanical wheel + side keys; UI was a full touch-ish Yahoo service UI, so matching the generic list is only an approximation.
- **References:** https://www.rockbox.org/wiki/SansaConnectOriginalFirmware.html · https://en.wikipedia.org/wiki/SanDisk_portable_media_players · review https://technogog.com/review/sandisk-sansa-connect-4gb-usb-20-mp4mp3-w22-lcd/
- **Captured ref:** `/scratchpad/screenshots/rockbox-wiki-sansa-connect-front-photo.jpg` (PCB photo, not front casing)

## Glide — SanDisk Sansa Fuze+ (2010)

- **Real device:** 4/8/16 GB. 97.0 × 51.6 × 10.9 mm, 63.8 g. Colours: black, blue, purple, red, white (capacity varies by colour). No dock connector; micro-USB 2.0, microSDHC, 3.5 mm.
- **Display:** 2.4 in QVGA colour LCD, 320 × 240 (4:3).
- **Controls:** **capacitive Synaptics touchpad** covering the front below the screen (RMI3, not a wheel); **no Back/Play side keys**; physical **Power button** and **Volume rocker** on the side.
- **Original UI:** horizontally scrolling **tile/carousel** interface (one panel per function with sub-panels); status bar with 12-hour time, Now Playing indicator, shuffle/repeat icons, battery. Firmware 02.38.06.
- **Open source:** Rockbox **stable** — `apps/keymaps/keymap-fuzeplus.c`, `https://www.rockbox.org/wiki/SansaFuzePlus.html`; original firmware mirror `https://download.rockbox.org/sansa_fw/fuzeplus02.38.06.zip`.
- **App today → to fix:** `.pad` gives a square touch pad between round Back and Play keys; the real device has **touchpad only** and no front keys. Body .58 vs .532; screen aspect .928 vs 1.333. Needs dedicated touchpad control (gesture taps for back/select/play), Fuze+ tile carousel UI, status bar.
- **References:** https://www.rockbox.org/wiki/SansaFuzePlus.html · https://www.legitreviews.com/sandisk-sansa-fuze-8gb-mp3-player-review_1528/3 · https://en.wikipedia.org/wiki/SanDisk_portable_media_players
- **Captured ref:** `/scratchpad/screenshots/legit-reviews-fuze-page-3-original-ui-screens.jpg`

## Snippet — SanDisk Sansa Clip (2007, m300)

- **Real device:** 55.9 × 35.6 × 12.7 mm (without clip), ~25 g. Finishes: black (1 GB), red, pink, ice blue, silver/black (4 GB), black/silver (8 GB).
- **Display:** 1.0 in, **128 × 64**, dual-colour passive OLED — **one yellow line and three cyan/blue lines** on black; right rear photo shows that split. No album art.
- **Controls:** round **4-way ring** with centre Select, and a **separate Home key** beside the “sansa” logo under the screen; volume rocker + 3.5 mm jack on right spine; power/HOLD slider + mini-USB on left spine; clip on back.
- **Original UI:** cyan text UI with yellow status line (time/date/battery), title/artist/time, progress bar; ring is backlit blue with ▶⏸ / ⏮ / ⏭ / menu glyphs; “Writing” transfer screen. Firmware v1/v2.
- **Open source:** Rockbox **stable** — `apps/keymaps/keymap-clip.c`, `firmware/target/arm/as3525/lcd-ssd1303.c`, `button-clip.c`, `https://www.rockbox.org/wiki/SansaClip`.
- **App today → to fix:** `.clip` uses `JoystickControl` (round pad + Back/Play keys below); real has a 4-way ring + centre + separate Home key. Screen aspect app 1.66 vs real 2.0. Display `.blue` single colour cannot show the real yellow+cyan dual-colour OLED — add a two-colour OLED display style or approximate. Body .66 vs .637.
- **References:** https://www.rockbox.org/wiki/SansaClip · https://www.cnet.com/reviews/sandisk-sansa-clip-review/
- **Captured refs:** `/scratchpad/screenshots/sansa-clip-front-photo-from-wikimedia-commons-png.jpg` (Now Playing + lit ring), `/scratchpad/screenshots/sansa-clip-front-photo-from-wikimedia-commons.jpg`, `/scratchpad/screenshots/sansa-clip-original-photo-from-wikimedia-commons.jpg`

## Zipper — SanDisk Sansa Clip Zip (2011)

- **Real device:** ~57.2 × 36.1 × 14.7 mm, 25–27 g. Colours: black, grey, purple, blue, red, orange, white, plus lime/teal in some listings; 8 GB black/grey.
- **Display:** 1.1 in, **96 × 96 square** full-colour OLED.
- **Controls:** front **5-way D-pad** + **raised Back key above-left**; Power/Lock on top; volume keys + micro-USB on left; microSD + 3.5 mm on right; mic on top; clip on back.
- **Original UI:** seven-item main menu (Music, Radio, Books, Voice, Card, Sport, Settings) as horizontally scrolling colour pages with rounded fonts/animations; Now Playing = album art, title, artist, progress bar, play/pause, shuffle, repeat, battery; about four text lines per list.
- **Open source:** Rockbox **stable** — `https://www.rockbox.org/wiki/ClipZip`; target dir `firmware/target/arm/as3525/sansa-clipzip`; keymap shared `keymap-clip.c`.
- **App today → to fix:** `.zip` uses square `JoystickControl` with arrows + back/play below; real is 5-way D-pad + raised Back key above-left. Screen aspect 1.56 vs square 1.0; display `.night` likely wrong for bright colour UI. Colours missing red/lime/teal according to listings.
- **References:** https://www.trustedreviews.com/reviews/sandisk-clip-zip · https://uk.pcmag.com/mp3-players/20371/sandisk-sansa-clip-zip · manual https://downloads.sandisk.com/downloads/um/clipzip-um.pdf
- **Captured ref:** `/scratchpad/screenshots/sansa-clip-zip-black-photo-from-wikimedia-commons.jpg` (may be mis-captioned; verify against real front)

## Sprint — SanDisk Clip Sport (2014)

- **Real device:** SDMX24, 4/8 GB, microSDHC, 25 h. Official colours: 4 GB black/red/yellow; 8 GB blue/black/lime/pink/yellow. Exact mm/weight not found in surviving sources.
- **Display:** 1.44 in TFT, **128 × 128 square**, colour.
- **Controls:** **six front keys in a row** — back arrow, ⏮, wide centre Select, ⏭, ▶⏸, list; contoured **volume rocker on side**; belt clip; microSD right edge; no lock switch.
- **Original UI:** bright colour UI with album art dominating playback; file browser, timer/stopwatch, document reader.
- **Open source:** no Rockbox (Actions ATJ2127).
- **App today → to fix:** `.sport` uses `.keypad` (square joystick pad + Back/Play keys) — real has six keys in a row; screen square vs app 1.16; display `.day` may be closer to bright TFT than other Sansa skins but needs colour UI. Shares `.sport` with Trail (Rio Cali) which is a different shape family — split them.
- **References:** https://web.archive.org/web/20160705184300/https://www.sandisk.com/home/mp3-players/clip-sport · https://www.trustedreviews.com/reviews/sandisk-clip-sport · https://www.manua.ls/sandisk/clip-sport-8gb/manual
- **Captured ref:** `/scratchpad/screenshots/sandisk-clip-sport-photo-from-wikimedia-commons.jpg`

## Shuttle — SanDisk Sansa Express (2007)

- **Real device:** SDMX6, 1/2 GB. USB-stick with cap over direct plug, lanyard eyelet, glossy mirror-black inlay over brushed-silver back; no named colour range found. Dimensions/weight not found.
- **Display:** tiny **4-line dual-colour OLED** (orange + blue on black), SSD1303-compatible; no album art.
- **Controls:** square pad to the right of screen (centre Select surrounded by ⏮⏮, ▶▶⏭, ▶⏸, and contextual Sub-menu/Down); **volume +/− on the bottom edge**; Power/Menu key and HOLD (orange when locked) on side/top; left side: 3.5 mm jack, mic, microSD.
- **Original UI:** icon-driven top menu (Music, FM Radio, Voice, Settings), orange/blue text; playback shows track n/total, artist, title, time, repeat/shuffle/play icons, battery, progress bar.
- **Open source:** no Rockbox build (STMP3630 analysis only) — `https://www.rockbox.org/wiki/SansaExpress`; PCB scans there.
- **App today → to fix:** `.plug` is a sideways joystick with Back/Play keys beside; real is a USB stick with square pad and bottom volume keys. Display dual colour vs `.blue` single colour. Needs dedicated layout + no invented dimensions.
- **References:** manual https://archive.org/details/manualsbase-id-441719 · https://www.cnet.com/reviews/sandisk-sansa-express-review/ · https://www.rockbox.org/wiki/SansaExpress
- **Captured ref:** `/scratchpad/screenshots/sansa-express-photo-from-wikimedia-commons.jpg`

## Nugget — SanDisk Sansa m200 series (2005)

- **Real device:** m230 512 MB, m240 1 GB, m250 2 GB, m260 4 GB. **23.4 × 35 × 78.6 mm**, 1.5 oz (42.5 g) with AAA; **portrait**. Brochure colour-by-model: m230 Blue, m240 Silver, m250 Black, m260 Slate Blue (verify against own unit; front face on m250 photos is silver with black sides). Four hardware revisions (v1–v3 TCC770, v4 AS3525).
- **Display:** backlit monochrome multi-line LCD (resolution not published in sources); text lists by title/artist/album/genre; blue-white backlight in product photos (an “orange-on-dark” note in one source is unverified).
- **Controls:** **X-shaped cross pad** around round Select: ▶⏸/Up top, “REPEAT/AB”/Down bottom, ⏮ left, ⏭ right; **Power/Menu and volume on the right side**; Hold switch on left; AAA battery, top headphone jack + USB.
- **Original UI:** text list menus in mono LCD; FM/voice, PlaysForSure.
- **Open source:** Rockbox only for m200v4, “in development/unusable”: `apps/keymaps/keymap-m200.c`, target `firmware/target/arm/as3525/sansa-m200v4`.
- **App today → to fix:** `.nugget` currently draws the m200 **sideways as a 2.1:1 landscape player with a joystick** — the biggest Sansa silhouette error. The real m200 is portrait 0.445 with a cross pad and side controls, i.e. the same family as Chip. Needs portrait `.crossPad` shape (or shared family shape) and correct colours.
- **References:** brochure https://archive.org/details/manualsbase-id-221070 · manual https://www.manua.ls/sandisk/sansa-m250/manual · https://www.rockbox.org/wiki/SansaAMSHardwareMappings
- **Captured ref:** `/scratchpad/screenshots/sansa-m240-m200-series-photo-from-wikimedia-commons.jpg`

## Chip — SanDisk Sansa m250 (2005)

- **Real device:** 2 GB m200-series model; same 23.4 × 35 × 78.6 mm chassis, 1.5 oz with AAA; brochure lists m250 as **Black** (photos show silver face/black sides — verify before changing the body colour). TCC770 in v1–v3; AS3525 in v4.
- **Display:** same mono backlit multi-line LCD as m200; no colour, no album art.
- **Controls:** X-shaped cross pad with centre Select; labels in the photos: `>||` top, `|<<` left, `>>|` right, `REPEAT/AB` bottom; the pad itself and centre button are **silver/grey with dark legends** on the silver face. Power/Menu + volume on right side, Hold on left.
- **Original UI:** same text-list Sansa firmware as m200. No m250-specific screenshot/teardown/Rockbox build exists; use the m240 photo and m200 manual.
- **Open source:** Rockbox m200v4 only (same caveat as Nugget).
- **App today → to fix:** `.chip` portrait body 0.45 matches real 0.445 and cross pad is right, but the pad is drawn **black with white icons**; real face is silver/grey with dark printed legends. Check body colour vs brochure Black. Display `.ice` blue-white is plausible. No m200 photo shows an orange UI.
- **References:** manual https://www.manua.ls/sandisk/sansa-m250/manual · drivers CD https://archive.org/details/sandisk-m200-cd · firmware 4.1.08 https://archive.org/details/sansa-m-200-plus-e-4-1-08
- **Captured ref:** `/scratchpad/screenshots/sansa-m240-m200-series-photo-from-wikimedia-commons.jpg` (closest real photo; m250 identical layout)

## Maraca — SanDisk Sansa Shaker (2007)

- **Real device:** SDMX9N, no internal memory (SD card incl.; cards up to 2/4 GB); ~76 mm tall × ~38 mm diameter hourglass tube, plastic, colours blue, red, white, pink. Weight not found.
- **Display:** **none**; front round Play/Pause button ringed by a **blue LED** (blinks paused; 5× on low battery).
- **Controls:** top twist ring = volume (hold to ramp); bottom twist ring = next/prev (hold = scan); built-in speaker top; two headphone jacks; bottom cap hides mini-USB, AAA and SD slot; hold Play + shake = random skip.
- **Original UI:** audio feedback only — drum-roll on/off, UH-OH (missing/damaged card/low battery), POP on card insert, SHAKE/LASER/boing; no screen or menus.
- **Open source:** none found (no Rockbox/firmware mods).
- **App today → to fix:** `.shaker` body/caps are a good start (aspect .56 vs ~.5), but app draws a full display and a joystick with Back/Play keys. Real has single Play button/LED + twist rings. Needs screenless-display decision and twist-ring control look.
- **References:** manual https://archive.org/details/sandisk-sansa-shaker_201707 · https://www.cnet.com/reviews/sandisk-sansa-shaker-review/ · https://en.wikipedia.org/wiki/SanDisk_portable_media_players
- **Captured ref:** `/scratchpad/screenshots/sansa-shaker-photo-from-wikimedia-commons.jpg`
