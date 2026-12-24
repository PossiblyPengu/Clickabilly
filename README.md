# Clickabilly

An iPhone app that looks and feels like an old MP3 player and controls Spotify.

This app is a remote control: the Spotify app makes the sound.

## Set up

1. At https://developer.spotify.com/dashboard, create an app. The account that owns it needs Spotify Premium.
   - Redirect URI: `retroplayer-login://callback` (exactly this)
   - API: Web API
2. To let someone else test, add them under **User Management** (five people at most).
3. Paste the app's Client ID into `RetroPlayer/App/SpotifyConfig.swift`.
4. With a Mac: open `RetroPlayer.xcodeproj` in Xcode 16 or later. Under **Signing & Capabilities**, choose your team and
   change the bundle identifier to something unique.
5. Run it. **Try the Demo** works without an account, but is silent.

The Simulator can't run the Spotify app, but it can control Spotify playing on your Mac.

## Install with FlareStore (no Mac needed)

In FlareStore, open Repositories, tap add, and paste:

```
https://raw.githubusercontent.com/PossiblyPengu/Clickabilly/flarestore/apps.json
```

Every push to `main` that changes more than Markdown files publishes a new build there. The IPAs are also under
**Releases**.

The IPA is unsigned, so it can't be installed until something signs it. If a certificate is revoked, the app stops
opening until it is signed again with another one. Depending on the certificate, the keychain may be unavailable, and
you would then have to sign in to Spotify each time the app starts.

## Controls

Every player is a copy of a real one, which the player list names: its size and shape, its keys, and the menus and
screens of its own software. So they work the way the real ones did, and differ from each other. `Docs/Players.md`
says where the measurements came from, and `Docs/PlayerReferences` holds the research behind them. The names belong to their owners, who have nothing to do with this app, and the
players carry no logos.

**Tap the table** next to the player to change players, colours, size and surface, for the haptics and key clicks, the
backlight, the volume limit and the sleep timer, to keep the phone awake, and for sign-in. In full screen there is no table, so look for **Clickabilly** in the player's own
menu.

- **Fitted** makes the player as big as fits, **Actual Size** as big as the real one, and **Full Screen** stretches it over
  the whole phone, for the shapes that allow it. Wide players turn the app to landscape.
- **Hold** locks everything on the player. Slide the switch on its edge, where the real one had it: colour shows while it
  is on. The iriver T10 turns the ring round its keys instead. The table has the switch too.
- Shuffle, Repeat, the backlight and the key clicks are in each player's own settings, by the name it used. The iPods add
  a clock, a sleep timer and a volume limit, and those that had it, Cover Flow.
- The sleep timer pauses the music only while the app is open, so it keeps the phone awake until then.
- In Now Playing, a wheel, pad, or up and down change the volume. Press the middle to move through the song instead.
- Players that never had menus (the shuffle, Shaker, PMP300, BeoSound 2, eXpanium, Rolly and wrist player) get their
  music from the table: **Choose Music**.
- Shaking the nanos and the Shaker plays something else. On the Rolly, press Play twice first.

Players with an FM tuner have a radio, each with its own display and keys:

- Spotify's DJ is live on 88.1. Your playlists are the other stations, shuffled, each always in the same place.
- In between stations it is silent, because Spotify's songs may not be mixed with other sound.
- Next and Previous go from station to station or along the dial, as on the real one. Hold one to search. The Options or
  Menu key lists the stations, and Play mutes.
- DJ needs Premium, and isn't in every country and language. If Spotify won't start it from here, its page opens in
  Spotify: start it there and come back. Its mood can only be changed there too.

The iPod touches of 2010 and 2012 and the Palm Zire 71 had a camera, and theirs works too:

- Open it with the Camera icon, or on the Palm by pushing the front up. The live picture shows on the player's own
  display. Close it with Home, or by pushing the front down.
- Photos have the size and quality of the real one's: 960 × 720 and 2592 × 1936 for the touches, 640 × 480 for the Palm.
- They go to the Photos app when you close the camera, so throw away the bad ones before that. Without a phone's
  permission to add photos, they wait in the app until it has it.
- Music goes on playing. The phone makes its own shutter sound. They can't film.

Things the real players never had:

- Hold the middle on a song, or hold the song on a touchscreen, to add it to the queue.
- Hold Menu or Back for the main menu, and hold Play for Now Playing.
- Scroll fast, or hold an arrow key, to skip through long lists.
- A list opens where you left it for 15 minutes.
- Names that are too long slide sideways.

Keys for something Spotify can't do, such as recording or bass boost, shuffle or say the song instead.

## Layout

- `RetroPlayer/Core`: menus, playback, Spotify, and what every player looks like. No UI, so `swift test` covers it.
  - `Device.swift` describes a player: its case, display and keys in millimetres, and its software's menus and keys.
  - `Players+*.swift` draw the cases, `Firmware+*.swift` the screens, both as lists of steps from `Drawing.swift`.
  - `Radio.swift` is the dial and what each tuner can do.
  - `Lens.swift` is what each camera could do, and `Firmware+Camera.swift` its screens.
  - `Skin.swift` lists the players, with their colours and tables.
- `RetroPlayer/App`: draws those steps, passes touches on, and does sign-in, haptics and the keychain.
  `PlayerView` is the case and its keys, `GlassView` the display, `Drawer` the settings.
  `PhoneCamera` stands in for the players' cameras: its `Darkroom` makes pictures look like theirs, and `Album` keeps them.
- `scripts/preview` draws players without a Mac, as SVG:
  `swift run Preview <folder> pearl:home sorbet/green:playing`.
- `scripts/screenshots.sh` photographs players in the Simulator. The **Screenshots** workflow runs it, for every player or
  only the ones you name.
- New player: measure a real one, add it to `Docs/Players.md`, draw it in `Players+*.swift`, give it a firmware, then list
  it in `Blueprint.all` and `Skin.all`. The tests press its keys and draw all of its screens.
- New colour: add a `Paint` to a skin. Only add colours the real player was sold in.
- New streaming service: implement `MusicService`.

## Limits

Spotify's Personal tier is for non-commercial projects with the owner and up to five other users. A public release
needs its Business tier, which requires a verified, registered business.
