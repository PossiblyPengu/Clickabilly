# Retro Player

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

1. Do steps 1 to 3 above. You can edit `SpotifyConfig.swift` on github.com.
2. Every push builds an IPA. On GitHub, open **Actions**, then the latest **Build IPA** run, and download
   **RetroPlayer-ipa**.
3. Unzip the download to get `RetroPlayer.ipa`.
4. In FlareStore, import the IPA, sign it and install it.

The IPA is unsigned, so it can't be installed until something signs it. If a certificate is revoked, the app stops
opening until it is signed again with another one. Depending on the certificate, the keychain may be unavailable, and
you would then have to sign in to Spotify each time the app starts.

## Controls

| | Wheel skins | Brick skin |
| - | - | - |
| Scroll, or seek in Now Playing | circle the wheel | up / down |
| Select | middle button | middle button |
| Back | MENU | back arrow |
| Play, next, previous | edges of the wheel | labelled keys |

## Layout

- `RetroPlayer/Core`: menus, playback, Spotify. No UI, so `swift test` covers it.
- `RetroPlayer/App`: SwiftUI views, sign-in, keychain.
- New colours: add an entry in `Core/Skin.swift`. New shapes: also add a layout in `App/DeviceView.swift`.
- New streaming service: implement `MusicService`.

## Limits

Spotify's Personal tier is for non-commercial projects with the owner and up to five other users. A public release
needs its Business tier, which requires a verified, registered business.
