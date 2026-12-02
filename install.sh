#!/data/data/com.termux/files/usr/bin/bash
# offline-music-sync installer for Termux (Android)
# Usage:  bash install.sh
# Optional: MUSIC_DIR=/storage/emulated/0/Music/Offline bash install.sh

SRC="$(cd "$(dirname "$0")" && pwd)"
D="$HOME/.offline-music"
MUSIC_DIR="${MUSIC_DIR:-/storage/emulated/0/Music}"

say()  { printf '\n\033[1m== %s ==\033[0m\n' "$1"; }
ok()   { printf '  \033[32mOK\033[0m      %s\n' "$1"; }
bad()  { printf '  \033[31mBROKEN\033[0m  %s\n' "$1"; FAILED=1; }
die()  { printf '\n\033[31mError:\033[0m %s\n' "$1"; exit 1; }

[ -d /data/data/com.termux ] || die "This needs to run inside Termux on Android."
[ -f "$SRC/bin/music-dl" ]   || die "Run this from inside the offline-music-sync folder."

# ---------------------------------------------------------------- packages
say "Updating Termux packages (a few minutes)"
pkg update -y || die "pkg update failed. Try: termux-change-repo, then run this again."
# Full upgrade matters: a partial upgrade breaks ffmpeg with 'CANNOT LINK EXECUTABLE'
pkg upgrade -y -o Dpkg::Options::=--force-confold || die "pkg upgrade failed. Run 'pkg upgrade' by hand, then run this again."

say "Installing tools"
pkg install -y python ffmpeg nodejs termux-api || die "Package install failed."
pip install -U "yt-dlp[default]" yt-dlp-ejs mutagen || die "Installing yt-dlp failed."
hash -r

# ---------------------------------------------------------------- storage
say "Storage access"
if ! touch "$MUSIC_DIR/.oms-test" 2>/dev/null; then
  echo "Tap 'Allow' on the permission popup..."
  termux-setup-storage
  for _ in $(seq 1 30); do
    mkdir -p "$MUSIC_DIR" 2>/dev/null && touch "$MUSIC_DIR/.oms-test" 2>/dev/null && break
    sleep 1
  done
fi
rm -f "$MUSIC_DIR/.oms-test"

# ---------------------------------------------------------------- files
say "Installing scripts"
mkdir -p "$D" "$HOME/bin" "$HOME/.shortcuts/tasks" "$HOME/.shortcuts/icons" "$MUSIC_DIR"

# Settings
printf 'MUSIC_DIR=%q\n' "$MUSIC_DIR" > "$D/env"
{
  echo '--js-runtimes node'
  echo '-f "bestaudio[ext=m4a]/bestaudio"'
  echo '-x'
  echo '--audio-format m4a'
  echo '--embed-metadata'
  echo '--embed-thumbnail'
  echo '--convert-thumbnails jpg'
  echo '--no-playlist'
  echo '--ignore-errors'
  echo '--no-overwrites'
  echo "--download-archive \"$D/archive.txt\""
  echo "--print-to-file \"after_move:%(id)s %(filepath)s\" \"$D/map\""
  echo "-o \"$MUSIC_DIR/%(title).150B.%(ext)s\""
} > "$D/yt-dlp.conf"

# Keep any share handler that isn't ours
if [ -f "$HOME/bin/termux-url-opener" ] && ! grep -q offline-music "$HOME/bin/termux-url-opener"; then
  mv "$HOME/bin/termux-url-opener" "$HOME/bin/termux-url-opener.bak"
  echo "  (backed up your old termux-url-opener to termux-url-opener.bak)"
fi

for f in "$SRC"/bin/*; do
  [ -f "$f" ] || continue
  name=$(basename "$f")
  if [ "$name" = "termux-url-opener" ]; then dest="$HOME/bin/$name"; else dest="$PREFIX/bin/$name"; fi
  install -m 755 "$f" "$dest"
  sed -i 's/\r$//' "$dest"   # in case the files picked up Windows line endings
done
for f in "$SRC"/shortcuts/*; do
  [ -f "$f" ] || continue
  install -m 755 "$f" "$HOME/.shortcuts/tasks/$(basename "$f")"
  sed -i 's/\r$//' "$HOME/.shortcuts/tasks/$(basename "$f")"
done
cp "$SRC"/icons/*.png "$HOME/.shortcuts/icons/"
chmod -R a-x,u=rwX "$HOME/.shortcuts/icons"

# ---------------------------------------------------------------- upgrade from early versions
if grep -qs 'music-archive' "$HOME/.config/yt-dlp/config"; then
  mv "$HOME/.config/yt-dlp/config" "$HOME/.config/yt-dlp/config.old-offline-music"
fi
[ -s "$HOME/.music-playlist" ] && [ ! -s "$D/playlist" ] && mv "$HOME/.music-playlist" "$D/playlist"
rm -f "$HOME/.music-archive.txt" "$HOME/.music-map" "$HOME/.music-queue" "$HOME/.music-share" \
      "$HOME/.music-count" "$HOME/bin/music-autosync" \
      "$HOME/.shortcuts/Get song" "$HOME/.shortcuts/Sync playlist"
rmdir "$HOME/.music-lock" 2>/dev/null
touch "$D/map"

# ---------------------------------------------------------------- playlist + auto-sync
say "Playlist sync (optional)"
if [ -s "$D/playlist" ]; then
  echo "Using your saved playlist: $(cat "$D/playlist")"
else
  echo "Paste a YouTube Music playlist link to keep it synced (set it to Unlisted first),"
  read -r -p "or just press Enter to skip: " URL
  [ -n "$URL" ] && echo "$URL" > "$D/playlist"
fi
if [ -s "$D/playlist" ]; then
  read -r -p "Download new songs from it automatically every hour on Wi-Fi? [Y/n] " yn
  case "$yn" in [nN]*) music-auto off >/dev/null ;; *) music-auto on ;; esac
fi

# ---------------------------------------------------------------- checks
say "Check"
FAILED=0
command -v yt-dlp >/dev/null && ok "yt-dlp $(yt-dlp --version)" || bad "yt-dlp"
ffmpeg -version >/dev/null 2>&1 && ok "ffmpeg" || bad "ffmpeg (try: pkg upgrade)"
nv=$(node --version 2>/dev/null | sed 's/^v//; s/\..*//')
[ -n "$nv" ] && [ "$nv" -ge 22 ] && ok "node v$nv" || bad "node 22+ (try: pkg install nodejs)"
command -v termux-dialog >/dev/null && ok "termux-api tools" || bad "termux-api (pkg install termux-api)"
touch "$MUSIC_DIR/.oms-test" 2>/dev/null && { rm -f "$MUSIC_DIR/.oms-test"; ok "Music folder: $MUSIC_DIR"; } \
  || bad "can't write to $MUSIC_DIR (Settings > Apps > Termux > Permissions > Files)"
for f in music-dl music-get music-ask music-clean music-scan song musicsync music-auto music-autosync; do
  [ -x "$PREFIX/bin/$f" ] && [ -s "$PREFIX/bin/$f" ] || bad "$f"
done
[ -x "$HOME/bin/termux-url-opener" ] && ok "share-to-Termux handler" || bad "termux-url-opener"
[ -x "$HOME/.shortcuts/tasks/Get song" ] && [ -x "$HOME/.shortcuts/tasks/Sync playlist" ] \
  && ok "home screen buttons" || bad "home screen buttons"

echo
if [ "$FAILED" = 0 ]; then
  printf '\033[32mAll set!\033[0m\n'
else
  printf '\033[31mSome checks failed - see above.\033[0m\n'
fi
echo
echo 'Next steps:'
echo '  1. Install the Termux:API and Termux:Widget apps (same source as Termux).'
echo '  2. Settings > Apps > Termux:API > Appear on top > Allow   (for the popups)'
echo '  3. Settings > Apps > Termux and Termux:API > Battery > Unrestricted'
echo '  4. Add home screen buttons: Widgets > Termux:Widget > "Termux shortcut"'
echo '     > tasks/Get song   (and again for tasks/Sync playlist)'
echo
echo 'Use it:'
echo '  Share a song from YouTube Music to Termux   -> downloads in the background'
echo '  Tap "Get song"                              -> type names or links'
echo '  Tap "Sync playlist" / musicsync             -> grab new songs from your playlist'
echo '  song "artist - title"                       -> terminal version with progress'
