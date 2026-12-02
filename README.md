# offline-music-sync

A hands-off offline music setup for Android, built on [Termux](https://termux.dev) and [yt-dlp](https://github.com/yt-dlp/yt-dlp).

Add songs to a YouTube Music playlist from anywhere. When your phone is on Wi-Fi, they show up as real audio files in your Music folder, with cover art and titles, ready to play offline in any music app (including YouTube Music's **Device files** tab).

It was built for remixes, sped-up versions and edits that are easy to find on YouTube but often missing from Spotify.

<p align="center"><img src="docs/icons-preview.png" width="320" alt="Get song and Sync playlist home screen icons"></p>

## Features

- **Share to download:** in YouTube Music (or YouTube), tap *Share → Termux*. The song downloads in the background and a notification tells you when it's ready.
- **"Get song" button:** a home screen button that opens a popup. Type song names or paste links, one per line.
- **Playlist sync:** keep one YouTube Music playlist synced to your phone. Tap *Sync playlist*, or let it run by itself.
- **Automatic Wi-Fi sync:** checks your playlist about once an hour, only on Wi-Fi and only when the battery isn't low. It only notifies you when something new arrived.
- **No duplicates, self-cleaning:** it remembers what it downloaded. Delete a file and it becomes downloadable again.
- **Proper audio files:** `.m4a` with embedded cover art and metadata, saved to your normal Music folder.
- **Free:** no subscription and no account needed beyond a free YouTube Music account for the playlist.

## Requirements

- An Android phone (no root needed)
- Three free apps, **all from the same source**, either [F-Droid](https://f-droid.org) or GitHub. Mixing sources breaks them.
  - [Termux](https://github.com/termux/termux-app/releases) (on GitHub, pick the `arm64-v8a` APK for most phones)
  - [Termux:API](https://github.com/termux/termux-api/releases) (popups, notifications, media scanning, scheduling)
  - [Termux:Widget](https://github.com/termux/termux-widget/releases) (home screen buttons)

> Don't use the Termux builds from the Play Store, because they're outdated. On Samsung phones you may need to turn off **Auto Blocker** (Settings → Security and privacy) to install APKs. If Play Protect warns you, choose **More details → Install anyway**.

## Install

Open Termux and run:

```bash
pkg install -y git
git clone https://github.com/TripleS-M/offline-music-sync
cd offline-music-sync
bash install.sh
```

The installer updates Termux, installs everything it needs (Python, ffmpeg, Node.js, yt-dlp), asks for storage access, and optionally asks for a playlist link and whether to sync it automatically. It ends with a check list where every line should say **OK**.

Then:

1. **Settings → Apps → Termux:API → Appear on top → Allow.** The popups need this.
2. **Settings → Apps → Termux** and **Termux:API → Battery → Unrestricted.** Otherwise Android (Samsung especially) may stop the background sync.
3. **Add the buttons:** long-press your home screen → Widgets → Termux:Widget → **Termux shortcut** → `tasks/Get song`. Do the same for `tasks/Sync playlist`.
4. **YouTube Music:** turn on **Settings → Library & downloads → Show device files**, and allow **Music and audio** access in Android's app settings.

> For playlist sync, set the playlist's privacy to **Unlisted** in YouTube Music so it can be read without logging in.

## Usage

| Want to… | Do this |
|---|---|
| Download a song you're looking at | *Share → Termux* in YouTube Music |
| Download by name | Tap **Get song** and type e.g. `artist - song sped up` |
| Download several at once | Tap **Get song** and put one name or link per line |
| Grab new songs from your playlist now | Tap **Sync playlist**, or run `musicsync` |
| Watch the progress in the terminal | `song "artist - song"` or `song "https://..."` |
| Change the synced playlist | `musicsync --set "https://music.youtube.com/playlist?list=..."` |
| Turn auto-sync on/off | `music-auto on` · `music-auto on 3` (every 3 h) · `music-auto off` · `music-auto status` |
| See what happened | `tail ~/.offline-music/log` |

Name searches download the top YouTube result, which works well for remixes but isn't always right. A link is exact.

### Custom music folder

```bash
MUSIC_DIR=/storage/emulated/0/Music/Offline bash install.sh
```

## How it works

```
YouTube Music playlist ──(hourly, Wi-Fi only)──▶ musicsync ─┐
Share → Termux ─────────────────────────────▶ music-get ────┼─▶ yt-dlp ─▶ ffmpeg ─▶ Music/*.m4a ─▶ media scan ─▶ music apps
"Get song" popup ───────────────────────────▶ music-get ────┘          (cover art + metadata)
```

- `music-dl` runs yt-dlp with this project's own config (`~/.offline-music/yt-dlp.conf`) and never touches your global yt-dlp settings.
- Every download is recorded in `archive.txt`, and `map` records which file belongs to which video. Before each run, `music-clean` drops entries whose file was deleted.
- The hourly job is an Android JobScheduler job (`termux-job-scheduler`) that requires an unmetered network and survives reboots.
- Node.js is used as yt-dlp's JavaScript runtime, which YouTube downloads have required since late 2025.

## Troubleshooting

| Problem | Fix |
|---|---|
| Downloads suddenly fail / HTTP 403 | Update yt-dlp: `pip install -U "yt-dlp[default]" yt-dlp-ejs` |
| `CANNOT LINK EXECUTABLE "ffmpeg"` | Run `pkg upgrade`. A partial upgrade leaves libraries out of date. |
| Songs don't appear in YouTube Music | Allow *Music and audio* for YouTube Music, then run `music-scan`. Restarting the phone also works. |
| Buttons/popups do nothing | Give Termux:API *Appear on top*, and make sure all three Termux apps are from the same source |
| Share opens Termux but nothing happens | Re-run `bash install.sh` |
| Auto-sync never runs | Set Termux and Termux:API battery to *Unrestricted*, then check `music-auto status` |
| `pkg` errors about mirrors | Run `termux-change-repo`, choose *All mirrors* |

## Uninstall

```bash
bash uninstall.sh
```

This removes the scripts, buttons and scheduled job. Your music files are kept.

## Please use responsibly

This is a personal tool for building an offline library of music you listen to. Downloading from YouTube may go against YouTube's Terms of Service, and copyright rules depend on where you live. Support the artists you love, and don't redistribute what you download.

## Credits

Built on [yt-dlp](https://github.com/yt-dlp/yt-dlp), [Termux](https://termux.dev), Termux:API, Termux:Widget and ffmpeg. Made with help from Claude (Anthropic).

## License

[MIT](LICENSE)
