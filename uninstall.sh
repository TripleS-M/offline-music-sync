#!/data/data/com.termux/files/usr/bin/bash
# Removes offline-music-sync from Termux. Your downloaded music is NOT deleted,
# and shared packages (python, ffmpeg, nodejs, yt-dlp) are left installed.

music-auto off 2>/dev/null

for f in music-dl music-get music-ask music-clean music-scan song musicsync music-auto music-autosync; do
  rm -f "$PREFIX/bin/$f"
done
if grep -qs offline-music "$HOME/bin/termux-url-opener"; then
  rm -f "$HOME/bin/termux-url-opener"
  [ -f "$HOME/bin/termux-url-opener.bak" ] && mv "$HOME/bin/termux-url-opener.bak" "$HOME/bin/termux-url-opener"
fi
rm -f "$HOME/.shortcuts/tasks/Get song" "$HOME/.shortcuts/tasks/Sync playlist" \
      "$HOME/.shortcuts/icons/Get song.png" "$HOME/.shortcuts/icons/Sync playlist.png"

read -r -p "Also delete settings and download history (~/.offline-music)? [y/N] " yn
case "$yn" in [yY]*) rm -rf "$HOME/.offline-music"; echo "Settings deleted." ;; esac

echo "offline-music-sync removed. Your music files are untouched."
