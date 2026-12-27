#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/MacroscopImageDownloader/bin/Release/net10.0-windows/linux-x64/publish"
r="$HOME/.local/share/macroscop-wsl"
export LD_LIBRARY_PATH="$r/usr/lib/x86_64-linux-gnu${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export FONTCONFIG_FILE="$r/fonts.conf"
export VK_DRIVER_FILES="$r/lvp.json"
export XKB_CONFIG_ROOT="$r/usr/share/X11/xkb"
exec ./MacroscopImageDownloader
