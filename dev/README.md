# Dev scripts

Scripts for building and driving the app on this Mac. They assume two displays, the main one on the right, and the
`GridSnap Dev` self-signed certificate in the login keychain so the Accessibility grant survives rebuilds.

`devbuild.sh` builds the app and relabels it as `com.zerodivisionerror.gridsnap.dev` so it keeps its own settings and
Accessibility grant next to the Homebrew install. Run the result with `open build/GridSnap.app`.

The fork has no drag code of its own. Upstream keeps the edge cells for the `grace` time after a drag leaves the panel,
one second by default. The dev build sets that time very high, so that a drag past the panel always keeps the edge
cells and only Esc cancels: `defaults write com.zerodivisionerror.gridsnap.dev grace -float 100000`. `clamp.swift`
tests this.

The dev build also turns on `keyFollowsPointer`, so that the panel under the pointer takes the keyboard and, with
`dimOthers` in the theme, is the bright one: `defaults write com.zerodivisionerror.gridsnap.dev keyFollowsPointer -bool true`.

`Divvy.json` is a theme that looks like Divvy's panel. The `dimOthers` key needs this fork or a GridSnap release
after 0.1.16. Without that key it loads in GridSnap 0.1.16. To use it, copy it into
`~/Library/Application Support/GridSnap/Themes` and choose Divvy in Settings. For even gaps, also turn off **Wider gaps
at halves, thirds and quarters**.

The Swift files drive the running dev build with synthetic events. Each takes the GridSnap pid and the TextEdit pid:
`swift dev/checks.swift $(pgrep -x GridSnap) $(pgrep -x TextEdit)`. `gridtest.swift` opens the grid and drags or uses
the keyboard across displays, `checks.swift` covers presets, undo and ghosts, `record.swift` drives record mode from
Settings, `clamp.swift` releases a drag outside the panel, `menu.swift` reads the status menu to tell whether the
build is trusted. `demo.sh` records the two-display demo video: it gives TextEdit a fresh document, hides other apps, the Dock and desktop
icons, runs `demo.swift` (which records both displays with `screencapture -v` while it drives the grid: open, cursor
hand-off, a drag to each display, the clamp), then restores everything; the ffmpeg line in its comment stitches the
two clips. Run it through a terminal that holds the Accessibility and Screen Recording grants.

`clampdemo.sh` records the clamp video for the upstream discussion. It records three drags past the panel
edge two times, and both builds come from upstream's source: one time as upstream wrote it, and one time with the
drag changed to keep the edge cell. The two clips then play next to each other. The script
shows a Start dialog first. After you click Start, do not touch the mouse or the keyboard until your apps come back.
The script draws `backdrop.swift` behind the windows. The backdrop hides the wallpaper and the desktop widgets, which
can show reminders and calendar entries. Start the script through a terminal that holds the two grants, for example
`open -na Ghostty --args -e "$PWD/dev/clampdemo.sh"`. The script writes a log in `/tmp` that ends with `finished`. The
comment at the end of the script gives the ffmpeg command that adds the captions and writes the final file. Before you
share a video, look at the top left corner of the display through the full clip, because that is where the widgets are.
