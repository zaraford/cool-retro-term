#!/bin/sh
# Install an in-tree Linux build and its QML plugin for the current user.
set -eu
cd "$(dirname "$0")/.."
prefix="$HOME/.local"
app="$prefix/lib/cool-retro-term"
launcher="$prefix/share/applications/cool-retro-term.desktop"
icon="$prefix/share/icons/hicolor/256x256/apps/cool-retro-term.png"
module=qmltermwidget/QMLTermWidget
test -x ./cool-retro-term && test -f "$module/libqmltermwidget.so" || {
    echo "Build cool-retro-term and qmltermwidget first." >&2
    exit 1
}
command -v update-desktop-database >/dev/null
command -v desktop-file-validate >/dev/null
install -d "$app/qmltermwidget" "$prefix/bin" "$(dirname "$launcher")"
if [ -e "$prefix/bin/cool-retro-term" ] && [ ! -L "$prefix/bin/cool-retro-term" ]; then
    echo "An existing executable occupies $prefix/bin/cool-retro-term" >&2
    exit 1
fi
install -m755 ./cool-retro-term "$app/cool-retro-term"
cp -a "$module" "$app/qmltermwidget/"
ln -sfn "$app/cool-retro-term" "$prefix/bin/cool-retro-term"
install -Dm644 app/icons/256x256/cool-retro-term.png "$icon"
entry=$(mktemp --suffix=.desktop)
trap 'unlink "$entry"' EXIT
cat >"$entry" <<DESKTOP
[Desktop Entry]
Type=Application
Name=CoolRetroTerm
GenericName=Terminal emulator
Exec="$prefix/bin/cool-retro-term"
TryExec=$prefix/bin/cool-retro-term
Icon=$icon
Terminal=false
Categories=System;TerminalEmulator;
Keywords=shell;prompt;command;commandline;
StartupWMClass=cool-retro-term
Actions=NewWindow;

[Desktop Action NewWindow]
Name=New Window
Exec="$prefix/bin/cool-retro-term"
DESKTOP
desktop-file-validate "$entry"
install -m755 "$entry" "$launcher"
update-desktop-database "$(dirname "$launcher")"
