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

Change players under **Settings > Skins**, where they are grouped by style. Each one is modelled on a real
player, which the menu names. If the real one came in several colours, picking it lists them; **Settings > Colour**
gets back there. Those names belong to their owners, who have nothing to do with this app. **Settings > Full Screen** stretches a player over the whole phone,
except for the round, square and odd-shaped ones. Wide players turn the app to landscape. Every player can do the same things:

| | Scroll, or volume in Now Playing | Select | Back |
| - | - | - | - |
| Wheel | circle the wheel | middle button | MENU, or the list key |
| Touch pad | slide on the pad | tap the middle | back arrow |
| Touch strip | slide on the strip | tap the strip | back arrow |
| Keys or joystick | up / down | middle button | back arrow |
| Touchscreen | swipe the list | tap | arrow at the top |

In Now Playing, press Select to scroll through the song, and again to go back to volume. On touchscreens, drag the bar
to move through the song and use the phone's side buttons for volume.

Things the real players never had:

- Hold Select on a song, or hold the song on a touchscreen, to add it to the queue.
- Hold Back to go Home, and hold Play to jump to Now Playing.
- Scroll fast, or hold an arrow key, to skip through long lists.
- A list opens where you left it for 15 minutes, and marks the song that is playing.
- Names that are too long slide sideways, in Now Playing and on the highlighted row.
- The title bar shows the time and the phone's battery.

Each kind of control has its own haptics, set in `App/Haptics.swift`. **Settings > Haptics** changes the strength.
**Settings > Surface** changes what the player lies on. **Settings > Stay Awake** stops the phone from locking itself while the app is open.

## Layout

- `RetroPlayer/Core`: menus, playback, Spotify. No UI, so `swift test` covers it.
- `RetroPlayer/App`: SwiftUI views, sign-in, keychain.
- New skin: add an entry in `Core/Skin.swift`. It lists the shapes, finishes, displays and backdrops to pick from.
- New colour: add a `Paint` to a skin. Only add colours the real player was sold in.
- New kind of control: add it to `App/Controls.swift` and `App/DeviceView.swift`.
- `scripts/screenshots.sh` photographs every skin in the Simulator across its screens and states. The **Screenshots** workflow runs it,
  for every skin or only the ones you name.
- New streaming service: implement `MusicService`.

## Limits

Spotify's Personal tier is for non-commercial projects with the owner and up to five other users. A public release
needs its Business tier, which requires a verified, registered business.
