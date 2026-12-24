# Zune, iRiver and Creative reference

Back to [README](README.md).

## Campfire — Zune 30 (2006)

- **Real device:** model 1089/1090/1091 etc. 112 × 61 × 14.7 mm, 158.8 g. Doubleshot plastic body: brown/green, black/blue, pearly white translucent glow layer; limited pink/red/magenta/orange variants existed.
- **Display:** 3.0 in 4:3 QVGA LCD, **320 × 240**, 65k colours, centred upper front.
- **Controls:** **circular pressable D-pad ring** (4 direction presses) + centre select; curved **Back** button left of ring and **Play/Pause** right of ring; Hold switch + 3.5 mm jack on top; proprietary sync port bottom; no side buttons. Firmware 3.3.
- **Original UI:** Zune “twist” interface — black background, lowercase text-only section list (music, videos, pictures, social, radio, marketplace, settings, sfm…), thin vertical selection marker, battery glyph bottom-right. Now Playing uses album art/title/progress.
- **Open source:** no Rockbox port (only a forum topic). Community: Nezu Zune 30 emulator (`github.com/ZuneDev/Nezu`), `CUB3D/zuneslayer` kernel exploit, `zunes/ZuneModdingFirmwareWebServer`.
- **App today → to fix:** `.zune` body .546 matches .545, but screen aspect .939 vs real 1.333; `PadControl` is a **touch pad** with slide gesture, while Zune 30 has a pressable D-pad ring + separate Back/Play buttons (visually similar placement but different interaction/legends). UI black twist is right in `.night`; refine fonts/lowercase list.
- **References:** https://en.wikipedia.org/wiki/Zune_30 · archive spec https://web.archive.org/web/20080725090309/http://www.zune.net/en-us/meetzune/techspecs/player.htm · CNET review https://reviews.cnet.com/mp3-players/zune-30gb-brown/4505-6490_7-32103045.html
- **Captured refs:** `/scratchpad/screenshots/zune-30-screen-showing-original-twist-ui-main-menu.jpg`, `/scratchpad/screenshots/zune-30-1st-gen-hardware-photo-from-wikimedia-commons.jpg`, `/scratchpad/screenshots/zune-30-os-screenshot-emulated-on-ce-runtime.jpg`

## Duet — Zune 4 (2007, 2nd-gen flash Zune)

- **Real device:** 4 GB model 1124 (8 GB 1125 / 16 GB 1126). **41.4 × 91.5 × 8.5 mm**, 47 g. Glossy plastic front + glass screen; colours black, green, red, pink, blue (16 GB glossy black).
- **Display:** 1.8 in 4:3 colour LCD, **320 × 240**, upper portion.
- **Controls:** **touch-sensitive Zune Pad** — squircle ring (4-way press + capacitive slide) with centre select; back glyph key left, play/pause glyph key right; Hold switch + headphone jack top; sync port bottom.
- **Original UI:** same twist UI as Zune 30 with second-gen art; Now Playing with album art, title/artist, elapsed/remaining progress, status icons top-right, thin scrollbar. Firmware 3.3.
- **Open source:** no Rockbox target.
- **App today → to fix:** `.pad` body **.58 vs real .452**; screen **.928 vs 1.333**; PadControl square pad + round Back/Play keys is close to Zune Pad + glyph keys, but the real Zune Pad is a rounded **squircle** and the body is much narrower. Needs dedicated Zune 4 shape/geometry; `.night` twist look is appropriate.
- **References:** https://en.wikipedia.org/wiki/Zune_4,_8,_16 · archive specs https://web.archive.org/web/20101206143951/http://www.zune.net/en-us/products/mp3players/zune8/specs.htm · https://en.wikipedia.org/wiki/Zune_Pad
- **Captured ref:** `/scratchpad/screenshots/zune-4-gb-2nd-gen-flash-zune-hardware-photo.jpg` (red Zune 4 with Now Playing screen)

## Facet — Zune HD (2009)

- **Real device:** 16 GB model 1395 / 32 GB 1402 / 64 GB 1449. 52.7 × 102.1 × 8.9 mm, 74 g. Aluminium body with black glass front; colours black, platinum, plus Originals red/blue/green/purple/magenta.
- **Display:** 3.3 in OLED capacitive multi-touch, 480 × 272 (16:9), fills front.
- **Controls:** **no front button** — only top power button cover and side media button/volume controls; 3.5 mm jack + dock/HDMI via dock. Firmware 4.5.
- **Original UI:** Metro ancestor: black background, white Zegoe (modified Segoe) type, round white back button top-left, underline tab markers (HD1/HD2), uppercase grey metadata, bottom icon bar, status icons top-right. Rotates for video.
- **Open source:** no Rockbox. OpenZDK (archived zunedevwiki.org), `project-lyra-zune/project-lyra` persistent jailbreak, `CUB3D/zuneslayer`.
- **App today → to fix:** `.slab` body .54 vs .516 and screen .606 vs .567 are close, but it draws a `.bar` **Home key** under the screen — Zune HD has no front hardware button. Display `.neon` black/pink should become Metro white type on black/grey with underline tabs/back circle; remove Home bar.
- **References:** https://en.wikipedia.org/wiki/Zune_HD · archive spec https://web.archive.org/web/20090922191134/http://www.zune.net/en-us/products/zunehd/zunehd32/techspecs.htm · teardown https://www.ifixit.com/Teardown/Microsoft+Zune+HD/1170
- **Captured refs:** `/scratchpad/screenshots/zune-hd-hardware-photo-commons.jpg`, `/scratchpad/screenshots/zune-hd-original-metro-ui-on-its-hd-radio-screen.jpg`

## Groove — iriver H10 (2005)

- **Real device:** H10 5/6 GB microdrive. 95 × 54 × 15 mm, ~96 g. Aluminium body; colours red, blue, silver, grey (NA 5/6 GB: dark grey or red).
- **Display:** 1.5 in **128 × 128** TFT, 260k colours, square and centred upper front.
- **Controls:** under the screen “iriver” wordmark; **left button ← (back)** and **right button O**, and a flush **vertical touch strip** (scrollpad) with up/down chevrons and five centre dots between/below them. Other buttons on left edge. 3.5 mm jack/line-in via cradle; 5 GB/20 GB Rockbox support.
- **Original UI:** iRiver colour UI (no original screenshot found; square 128×128 colour interface). Firmware decrypt scripts available.
- **Open source:** Rockbox **stable** for H10 5 GB/20 GB — `apps/keymaps/keymap-h10.c`, `https://www.rockbox.org/wiki/IriverH10Port` (scrollpad slide, buzzer/alarm missing in Rockbox); PCB scans `https://www.rockbox.org/wiki/IriverH10Info`.
- **App today → to fix:** `.strip` body .6 vs .568, screen .1.118 vs 1.0; `StripControl` draws two columns of **four** keys around the strip, but the real H10 has only the **← and O** labelled keys (plus the touch strip with five dots). Needs dedicated H10 layout and square screen.
- **References:** https://en.wikipedia.org/wiki/Iriver_H10 · manual https://manuals.plus/iriver/h10-5gb-color-user-manual · https://www.rockbox.org/wiki/IriverH10Port
- **Captured ref:** `/scratchpad/screenshots/iriver-h10-hardware-photo-from-wikimedia-commons.jpg`

## Fizz — iriver T10 (2005)

- **Real device:** T10 “Music Clip”, 256 MB–2 GB. Published sizes conflict (~86 × 41 × 30 mm, 48–74 g); landscape stick with built-in sport clip on back, red/other colours.
- **Display:** small colour TFT (blue matrix-style UI; clock, battery, track, progress time visible in photo).
- **Controls:** metallic **circular D-pad ring at the right end** (⏮ left, ▶‖ right, ± volume on ring) with centre button; black side buttons on left edge; mic at left end; no Rockbox target (only T60 dev page).
- **Original UI:** colour blue playback screen with status; no UI screenshot gallery found.
- **Open source:** no Rockbox; no firmware dumps found.
- **App today → to fix:** `.stick` sideways 1.95 approximates the landscape body; `JoystickControl` draws a round pad + separate Back/Play row, while real T10 has a single circular ring at one end with volume/track function and side buttons. Display `.night` vs blue colour UI; screen aspect unknown. Needs dedicated T10 control layout.
- **References:** https://uk.pcmag.com/mp3-players/12764/iriver-t10 · https://www.rockbox.org/wiki/IriverT60Port · https://en.wikipedia.org/wiki/IRiver
- **Captured ref:** `/scratchpad/screenshots/iriver-t10-red-hardware-photo-from-wikimedia-commons.jpg`

## Prism — iriver iFP-100 (2002)

- **Real device:** first iRiver DAP series: iFP-120/140/180/190/195 (T variants). Triangular “prism” plastic shell, silver/champagne; size/weight sources conflict (PCMag iFP-180T: 1.1 × 3.8 × 1.0 in, 1.6 oz; Newegg 1.3 × 3.1 × 1.0 in, 1.1 oz; ixbt iFP-120/140 29 g bare/32 g with AA).
- **Display:** 4-line monochrome LCD with backlight, centred upper front above printed “MP3/WMA/FM TUNER”; “iriver” embossed vertically at left; MIC top-left; lanyard loop right end.
- **Controls:** round **NAVI/MENU/VOL** ring (printed `NAVI • MENU • VOL`, −/+ volume) with centre button, plus side buttons; proprietary data port + 3.5 mm jack.
- **Original UI:** 4-line mono text menus; no screenshot found. Firmware cryptanalysis and `.wma` patcher existed; iFP emulator by Tomek Malesinski.
- **Open source:** no Rockbox for iFP-100 (old iFP-7xx port removed) — `https://www.rockbox.org/wiki/IriverIfpPort`, `https://www.rockbox.org/wiki/IfpCryptanalysis`.
- **App today → to fix:** `.prism` is drawn sideways 2.3 with `JoystickControl` + Back/Play keys; real is a triangular stick with a NAVI ring and 4-line mono display. Verify orientation against a real unit; display `.ice` should be 4-line monochrome text; controls need ring layout.
- **References:** https://en.wikipedia.org/wiki/IRiver_iFP_series · manual https://manualzz.com/doc/2127095/iriver-ifp-100-manual · https://www.rockbox.org/wiki/IriverIfpPort
- **Captured ref:** `/scratchpad/screenshots/iriver-ifp-190tc-ifp-100-prism-series-hardware-photo-from-wi.jpg`

## Marshmallow — Creative Zen Micro (2004)

- **Real device:** 4/5/6 GB microdrive. 51 × 84 × 19 mm, 108 g with battery. Translucent glowing shell in 10 colours (official names not verified).
- **Display:** **160 × 104 monochrome, white-LED backlight** (warm white glow in photo); upper-centre.
- **Controls:** “CREATIVE” above screen; below it a **vertical touch panel** with blue-lit inline icons: play/pause top, ⏮ left / ⏭ right, four dots/up-down scroll zone centre, back/menu bottom-left, list bottom-right; tap to select (no OK button). Hold on top; 3.5 mm/mini-USB ends.
- **Original UI:** white-backlit monochrome Now Playing screen: title, elapsed/remaining, progress bar; Creative firmware. No original screenshot gallery found beyond photo.
- **Open source:** no Rockbox for Zen Micro (TMS320DA25x family not supported; Rockbox has Zen/X-Fi/Zen V/VM ports only). No free compiler for that DSP family.
- **App today → to fix:** `.strip` body .6 matches .607; display `.ice` should be warm white mono (paper/white), not blue. Controls: app has four separate keys in columns around a capsule strip; real is a single black touch panel with inline blue icons (no separate keys). Needs dedicated Zen Micro touch-panel control/layout.
- **References:** https://www.cnet.com/reviews/creative-zen-micro-5gb-review/ · https://www.radioandtelly.co.uk/zenmicro.html · https://en.wikipedia.org/wiki/Creative_Zen
- **Captured ref:** `/scratchpad/screenshots/creative-zen-micro-hardware-photo-commons.jpg`

## Flint — Creative MuVo TX (2004)

- **Real device:** NOMAD MuVo TX (TX FM adds radio), 128/256/512 MB. **36.7 × 74 × 16 mm**, 43 g with AAA (31.5 g bare). USB-stick with bare USB-A plug, black/silver-white variants (official colour names unverified).
- **Display:** small monochrome LCD strip below printed MuVo TX FM logo; no album art/ID3 details verified.
- **Controls:** one oval side/top button with play/pause/power symbol, small round corner button, printed key legend panel (play/pause, +, −, A-B, hold) on front; no touchpad.
- **Original UI:** segment/mono text LCD (screen blank in only Commons photo); no screenshot found. Plays WMA/MP3, FM on TX FM.
- **Open source:** no Rockbox target; SigmaTel chipset notes say no free compiler.
- **App today → to fix:** `.stick` is drawn sideways with `JoystickControl` + Back/Play keys; real is a USB stick with tiny mono display and simple side buttons. Display `.ice` should be simple mono LCD; needs dedicated stick layout and small display treatment.
- **References:** manual listing https://www.manualslib.com/products/Creative-Muvo-Tx-256mb-3376671.html · https://www.ixbt.com/news/2004/01/06/creative-releases-512mb-nomad-muvo-tx.html · https://en.wikipedia.org/wiki/Creative_MuVo
- **Captured ref:** `/scratchpad/screenshots/creative-muvo-tx-fm-hardware-photo-from-wikimedia-commons.jpg`
