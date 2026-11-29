import AppKit
import Carbon
// Drives the grid on two displays for the dimOthers still images and the keyFollowsPointer clip. dev/pointerdemo.sh runs it.
//   pointerdemo still /tmp/out   opens the grid, saves out-open-d1.png and -d2.png, presses Tab, saves out-tab-d1.png and -d2.png
//   pointerdemo clip /tmp/out    records out-d1.mov and -d2.mov: open, the pointer goes to display 2, an arrow key, Shift+←, Return
let mode = CommandLine.arguments[1], out = CommandLine.arguments[2]
func key(_ k: Int, down: Bool, _ flags: CGEventFlags) { let e = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(k), keyDown: down)!; e.flags = flags; e.post(tap: .cghidEventTap); usleep(40_000) }
func press(_ k: Int, _ flags: CGEventFlags = []) { key(k, down: true, flags); key(k, down: false, flags) }
func hotkey() { key(kVK_Shift, down: true, .maskShift); key(kVK_Command, down: true, [.maskShift, .maskCommand]); key(kVK_Space, down: true, [.maskShift, .maskCommand]); key(kVK_Space, down: false, [.maskShift, .maskCommand]); key(kVK_Command, down: false, .maskShift); key(kVK_Shift, down: false, []) }
func mouse(_ type: CGEventType, _ p: CGPoint) { let e = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: p, mouseButton: .left)!; e.flags = []; e.post(tap: .cghidEventTap) }
func glide(to p: CGPoint, steps: Int = 30) {   // a stepped path, because a warp alone leaves the tracking areas a step behind
    let from = NSEvent.mouseLocation, top = NSScreen.screens[0].frame.maxY, start = CGPoint(x: from.x, y: top - from.y)
    for i in 1...steps { let q = CGPoint(x: start.x + (p.x - start.x) * CGFloat(i) / CGFloat(steps), y: start.y + (p.y - start.y) * CGFloat(i) / CGFloat(steps)); CGWarpMouseCursorPosition(q); mouse(.mouseMoved, q); usleep(20_000) }
}
let grid = NSRunningApplication.runningApplications(withBundleIdentifier: "com.zerodivisionerror.gridsnap.dev").first!
let te = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.TextEdit").first!
func panels() -> [CGRect] {
    let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    return info.filter { $0[kCGWindowOwnerPID as String] as? pid_t == grid.processIdentifier }.compactMap { CGRect(dictionaryRepresentation: $0[kCGWindowBounds as String] as! CFDictionary) }.filter { $0.width > 100 }
}
func shot(_ name: String) { for n in 1...2 { let t = Process(); t.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); t.arguments = ["-x", "-D", "\(n)", "\(out)-\(name)-d\(n).png"]; try! t.run(); t.waitUntilExit() } }
// TextEdit's document window on display 1
te.activate(); usleep(500_000)
var ref: CFTypeRef?; AXUIElementCopyAttributeValue(AXUIElementCreateApplication(te.processIdentifier), kAXFocusedWindowAttribute as CFString, &ref)
let win = ref as! AXUIElement
var pos = CGPoint(x: 560, y: 300), size = CGSize(width: 900, height: 560)
AXUIElementSetAttributeValue(win, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &pos)!); AXUIElementSetAttributeValue(win, kAXSizeAttribute as CFString, AXValueCreate(.cgSize, &size)!); AXUIElementSetAttributeValue(win, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &pos)!)
te.activate(); usleep(500_000)
glide(to: CGPoint(x: 1500, y: 880)); usleep(500_000)   // display 1, away from the panel
if mode == "still" {
    hotkey(); usleep(1_500_000)
    print("panels:", panels())
    shot("open")
    press(kVK_Tab); usleep(1_000_000)
    shot("tab")
    press(kVK_Escape); usleep(800_000)
    print("panels at end:", panels().count)
} else {
    var recs: [Process] = []
    for n in 1...2 { let t = Process(); t.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); t.arguments = ["-v", "-V", "15", "-D", "\(n)", "\(out)-d\(n).mov"]; try! t.run(); recs.append(t) }
    usleep(2_000_000)
    te.activate(); usleep(400_000); hotkey(); usleep(2_000_000)   // the keyboard starts on display 1
    guard let p2 = panels().first(where: { $0.minX < 0 }) else { print("no panel on display 2:", panels()); recs.forEach { $0.terminate() }; exit(1) }
    print("panels:", panels())
    glide(to: CGPoint(x: p2.midX, y: p2.maxY + 40), steps: 60); usleep(600_000)   // under display 2's panel: nothing changes yet
    glide(to: CGPoint(x: p2.midX, y: p2.midY), steps: 25); usleep(1_800_000)      // onto the panel: it takes the keyboard
    press(kVK_RightArrow); usleep(900_000)   // the keys act on display 2: the first arrow selects the whole display,
    for _ in 1...3 { press(kVK_LeftArrow, .maskShift); usleep(600_000) }   // and Shift+← makes the selection smaller, down to the left half
    usleep(600_000)
    press(kVK_Return); usleep(1_500_000)
    print("panels at end:", panels().count)
    recs.forEach { $0.waitUntilExit() }
    print("recorded")
}
