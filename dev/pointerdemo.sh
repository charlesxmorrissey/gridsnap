#!/bin/sh
# Makes the pictures for the two upstream PRs of 2026-11-29, each from its own branch in ../gridsnap-pr:
#   theme-dim-others     still images of both displays with dev/Divvy.json   -> /tmp/gs-dim-{open,tab}-d{1,2}.png
#   key-follows-pointer  a clip of both displays with the Default theme      -> /tmp/gs-kfp-d{1,2}.mov
# Log: /tmp/gs-pointerdemo.log, ends with "finished". The script shows a Start dialog first. After you click Start, do
# not touch the mouse or the keyboard until your apps come back. At the end the fork's own dev build and the Divvy
# theme go back in. Needs Accessibility and Screen Recording:
#   open -na Ghostty --args -e "$PWD/dev/pointerdemo.sh"
# With the argument clip, it records the clip only.
cd "$(dirname "$0")/.." || exit 1
D=com.zerodivisionerror.gridsnap.dev; L=/tmp/gs-pointerdemo.log; : > $L; W=../gridsnap-pr
mkdir -p build
swiftc -O dev/pointerdemo.swift -o build/pointerdemo >> $L 2>&1 && swiftc -O dev/backdrop.swift -o build/backdrop >> $L 2>&1 || { echo "driver build failed" >> $L; echo finished >> $L; exit 1; }
make() {   # branch, output app: built in the PR worktree and relabelled as the dev bundle, so it uses the dev build's grant and settings
  ( cd $W && git switch -q "$1" && ./build.sh >> $L 2>&1 &&
    plutil -replace CFBundleIdentifier -string $D build/GridSnap.app/Contents/Info.plist &&
    plutil -replace CFBundleName -string "GridSnap Dev" build/GridSnap.app/Contents/Info.plist &&
    plutil -replace CFBundleDisplayName -string "GridSnap Dev" build/GridSnap.app/Contents/Info.plist &&
    codesign --force --sign "GridSnap Dev" build/GridSnap.app >> $L 2>&1 && rm -rf "$2" && ditto build/GridSnap.app "$2" )
}
install() { pkill -x GridSnap; sleep 1; rm -rf "/Applications/GridSnap Dev.app"; ditto "$1" "/Applications/GridSnap Dev.app"; open "/Applications/GridSnap Dev.app"; sleep 3; }
make theme-dim-others /tmp/gs-dim.app && make key-follows-pointer /tmp/gs-kfp.app || { echo "builds failed" >> $L; echo finished >> $L; exit 1; }
A=$(osascript -e 'display dialog "GridSnap recording for the upstream PRs: under one minute. After you click Start, leave the mouse and keyboard alone until your apps come back." with title "GridSnap recording" buttons {"Cancel", "Start"} default button "Start" giving up after 420' 2>&1)
case "$A" in *"Start, gave up:false"*) ;; *) echo "cancelled: $A" >> $L; echo finished >> $L; exit 0;; esac
THEME=$(defaults read $D theme)
osascript -e 'tell application "TextEdit" to quit' 2>/dev/null; sleep 1
open -a TextEdit; sleep 2
osascript -e 'tell application "TextEdit" to close every document saving no' 2>/dev/null; sleep 1
osascript -e 'tell application "TextEdit" to make new document' >/dev/null; sleep 1
swift dev/hideothers.swift >> $L 2>&1
defaults write com.apple.dock autohide -bool true; killall Dock
defaults write com.apple.finder CreateDesktop -bool false; killall Finder
build/backdrop all & B=$!
sleep 2
[ "$1" = clip ] || { echo "== still (theme-dim-others, $THEME)" >> $L; install /tmp/gs-dim.app; build/pointerdemo still /tmp/gs-dim >> $L 2>&1; }
echo "== clip (key-follows-pointer, Default)" >> $L; pkill -x GridSnap; sleep 1; defaults write $D theme Default; install /tmp/gs-kfp.app; build/pointerdemo clip /tmp/gs-kfp >> $L 2>&1
kill $B
defaults write $D theme "$THEME"
defaults write com.apple.dock autohide -bool false; killall Dock
defaults write com.apple.finder CreateDesktop -bool true; killall Finder
sh dev/devbuild.sh >> $L 2>&1   # the fork's own build again
swift dev/hideothers.swift show >> $L 2>&1
echo finished >> $L
