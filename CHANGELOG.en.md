# Changelog

## 0.6.1 — 2026-12-08

**Fixed**
- Menu bar: with an external display that has no notch, hidden icons showed up in the middle of the bar and the macOS « sat halfway across, far from the menus. Now the space is measured on each display and extra icons are hidden right next to the app's menus. It also copes with a change of display scaling.
- Closed lid: if OmniMac quit suddenly with the mode on, the Mac couldn't sleep until you restarted it. Now a small watchdog restores normal sleep as soon as the app is gone.
- Notch: the timer and pomodoro survive a relaunch, and the file shelf no longer empties when you plug in or remove a display. With a full screen app on another display, the notch no longer hides on the laptop screen.
- Clipboard: history is saved without slowing the app down, and what you copy from a password manager stays out of history even if you edit it later.
- App cleaner: it no longer offers to trash files that belong to another installed app with a similar name, and won't trash an app that's running. Matches by name alone come unticked.
- ⌘Tab: if the key release got lost, the switcher could stay open. Now it closes by itself, and it opens on the display under your mouse.
- Windows and sound: dragging a window is no longer mistaken for a resize, a layout that left a window where there's no longer a display brings it back to one that's there, and the mixer doesn't list itself as an output.
- .dmg installer: if an image looks suspicious, it shows it in Finder instead of opening it, and it doesn't hang waiting on a disk that won't answer.
- Settings and What's New: they fit on small screens (down to 1024×640), and What's New respects Reduce Motion. On macOS 27 the command bar slipped out of the module list on Home, the notes under each section came out large and right aligned, and in the small window the Keep awake buttons got cut off. Not anymore.

## 0.6.0 — 2026-11-15

**New**
- Notch: while music plays, the artwork sits left of the notch and a little waveform moves on the right, without covering anything on screen. It goes away when you pause. The waveform is animated by Core Animation, so with music on OmniMac stays at 0% CPU. Notices (new song, charger, "Text copied"…) can also show up beside the notch instead of below it: pick it in Settings › Notch › Notices. Requested by teddy-k9 in issue #4.
- Volume and brightness: the keys show their own bar up top, by the camera, instead of the macOS overlay. The mute key works, and ⌥⇧ gives fine steps. It's off by default (Settings › Notch › Volume and brightness) and needs the Accessibility permission. With the notch open, in full screen, on an external display or with an audio output that has no volume of its own, macOS still shows its own.
- Relaunch OmniMac: if something gets stuck, it closes OmniMac and opens it again in a second, leaving your settings alone. It's in the menu bar menu (⌘R), the command bar and Settings › General. It waits until the old copy has really quit and, if it's frozen, forces it out after 5 seconds. Changing the language uses the same thing, so it can no longer get stuck halfway.

## 0.5.9 — 2026-10-12

**Changed**
- Notch: the song's progress bar now slides continuously, and the time ticks every second. It used to jump every 2–3 seconds, which is how often OmniMac asks Spotify again. The sliding is drawn by Core Animation outside the app, so it costs less than before: with the notch open and music playing, from 2.8% to 1.3% CPU. And pausing and resuming no longer makes it readjust: it stays exactly where it was and carries on from there.
- Scrolling capture: you scroll now. You pick the area and nothing moves by itself: scroll down or up at your own pace, with the wheel or the trackpad, OmniMac stitches what passes through the area, and you finish with “Done” (or ⇧⌘8 again); Esc cancels. OmniMac used to scroll by itself and the screen moved without you knowing which way. And you can go fast, in one swipe: it records the area at 30 frames per second and stitches each frame to the previous one, so there's no need to stop every so often. If it still loses track, the notice asks you to scroll back a little.

**Fixed**
- Scrolling capture: in apps with several panes (Claude, Mail, Slack, Settings) it stitched nothing and copied only what was visible. If the area also took in a pane next to it that doesn't move, no row matched; and each scrolling area's scrollbar sits on its own edge, not on the edge of the area you picked. Still panes are now left out of the matching and removed from the image when they sit at an edge, and the scrollbar is ignored wherever it is. If nothing could be stitched in the end, the notice says so instead of quietly copying a normal screenshot.
- Screenshots: the app held on to the memory of every capture. After a few scrolling captures it went from 32 MB to over 250 and stayed there, because macOS 27 doesn't hand freed large blocks back to the system. Capture images are now allocated and returned separately: after four long captures it stays at about 50 MB.
- Clipboard: when you copied an image, the history made an uncompressed TIFF just to check whether it was too big, 14 MB or more per image that never came back either. It now works it out from the pixels.

## 0.5.8 — 2026-10-10

**Fixed**
- What's New: when you open it by hand from the menu, every fix gets its own screen. In 0.5.7 two of them were merged (both talked about windows) and it said “2 fixes” when there were three.

## 0.5.7 — 2026-10-10

**Fixed**
- Screenshots, OCR and colour picker: if you had an OmniMac window open behind (What's New, Settings), it jumped to the middle of the screen when they started, over whatever you were about to capture: from the menu bar it looked as if “Scrolling capture” opened What's New and wouldn't let you capture, and the colour picker could grab that window's colour. The overlay no longer brings anything of OmniMac to the front.
- Screenshots and OCR: a single click, without dragging, closed the overlay doing nothing. It now keeps waiting for you to drag; Esc leaves.
- ⌘Tab by windows: from an OmniMac window (Settings, What's New), the switcher skipped the last window you used and took you to the one before. It now goes back to the last one.

## 0.5.6 — 2026-10-10

**New**
- Performance: the battery, inside out. Maximum capacity (the same figure System Settings shows), today's mAh against the factory figure, cycles against the rated count, whether it's charging and how long it has left, the charger's watts and the temperature. One reading a day builds up the history: how much capacity it has lost and how many cycles it has added since the first one. Everything is read without permissions, and a button takes you to macOS's charge limit (26.4 or later), which is what actually sets it: OmniMac doesn't control charging.
- Battery alerts: “You can unplug now” at the level you choose, also below 80% (where macOS's limit doesn't reach), once per charge and off by default; “The battery is getting hot” above 40 °C while plugged in; and the low-battery one now lets you pick the level. OmniMac asks for permission to notify you as soon as an alert is on, and if notifications are off, Settings tells you and takes you to turn them on.
- Notch: plugging in the charger shows a notice with the watts and the charge (“Charging · 30 W · 57%”). You can turn it off in Settings › Notch › Notices.
- Tools: screenshots to the clipboard. ⇧⌘7 captures an area, and ⇧⌘8 takes a **scrolling capture**: pick the area that scrolls (a web page, a long chat), OmniMac scrolls to the end by itself and stitches it all into one image, without repeating a website's fixed header or footer. Esc or “Done” to stop earlier. The scrolling one needs Accessibility to turn the wheel.

**Fixed**
- ⌘Tab by windows: if the mouse sat still where the switcher appears, it picked the window underneath instead of the previous one. Now the mouse only counts when it moves, even by a pixel. And moving it fast no longer misses the cell you point at, which sometimes didn't change before.
- Performance alerts: if macOS wouldn't show notifications, they were lost without a word. The page now says so, and a “Send a test alert” button sends one right away so you can see how they reach you (with a Focus on, macOS keeps it in Notification Center without showing it).
- Notifications: with an OmniMac window in front (Settings, for instance), macOS didn't show its alerts. They now show anyway.
- If a second copy of OmniMac was opened (another one with the same identifier, such as a fresh download), both stayed open: two notches, two icons and the shortcuts registered twice. The second one now asks the first to show its Settings and quits.

## 0.5.5 — 2026-10-01

**Changed**
- Keep awake: closed-lid mode now starts off, and updating turns it off even if you had it on. When you turn it on, OmniMac explains which administrator rule it needs (the file `/etc/sudoers.d/omnimac-lid`, your user and exactly two `pmset` commands) and what it costs (any program running as your user could use them), and asks your permission before asking for your password. If you say no, nothing is installed. If you already have the rule from an earlier version it isn't installed again, but it isn't used either until you accept.
- .dmg installer: before copying anything it shows who signed the app (its Team ID) and warns you if it isn't the same as the one you already have or if there's no signature to rely on; with a warning, the default button is “Don’t install”. A broken signature is refused and the `.dmg` stays where it is. It also no longer loses the “downloaded from the Internet” mark: the installed app keeps the `.dmg`'s (without any approval you gave the disk), so Gatekeeper checks it when you open it. There are two prompts in a row: the first asks permission to mount the disk and the second shows the Team ID.
- .pkg installer: it no longer installs the closed-lid administrator rule (it used to create it on every Mac, whether you used the mode or not), and its welcome and final screens appear in Spanish or English according to the system language.

**Fixed**
- Settings › Home: the date of the last update check was always shown in Spanish, even with the app in English. It now follows the app's language.
- Sound: the equalizer could read a half-updated set of coefficients that the main thread was changing (a data race between threads). They are now published without locks and the audio thread always sees a complete set.
- What the documentation said about the network and private APIs was incomplete: it isn't true that nothing leaves your Mac (while Spotify plays, the cover art is downloaded from the address Spotify reports) or that only one private API is used (there are four: two are linked directly, and if macOS removed them the app would crash; the other two are looked up at run time and would only switch off temperature and haptic feedback). README, SECURITY, CONTRIBUTING and the website now say so plainly, and also that the Accessibility permission is requested at launch if an enabled module needs it.
- If you have the closed-lid rule from an earlier `.pkg`, it is still on your disk even if you no longer use it. To remove it: `sudo rm /etc/sudoers.d/omnimac-lid`.

## 0.5.4 — 2026-09-29

**Fixed**
- Menu bar: OmniMac's own icons are now forced visible when created. macOS stores each icon's visibility alongside its position, and that state can get stuck on "hidden": the icon then wouldn't come back even after restarting the app or the Mac. Now OmniMac's icons always show up, no matter what.

## 0.5.3 — 2026-09-18

**Fixed**
- **macOS 27**: on a notched laptop, hiding the menu bar icons made them reappear on the other side of the notch, next to the app's menus, instead of tucking away. The expander grew to 45% of the screen, but the area to the right of the notch is narrower than that, so it crossed over and dragged the icons with it. It now measures how much room there is up to the notch's edge and stops there: the icons slip under the notch and vanish.

## 0.5.2 — 2026-09-17

**New**
- **Clipboard: the apps whose copies are never saved.** Settings › Clipboard now has a list of apps whose copies never make it into the history, with an app picker, plus a switch for the well-known password managers (1Password, Bitwarden, KeePassXC, Enpass, Dashlane, LastPass, Strongbox, Keychain Access and Passwords), on by default. It's a switch rather than a copy of identifiers, so a manager you install tomorrow is covered without going back to Settings; below it you see the ones you actually have installed, instead of promising a list of apps you don't. Anything an app marks as confidential is never saved, list or no list.

**Fixed**
- Clipboard: opening the history from the menu bar icon or the command bar left OmniMac in front, so it ate the ⌘V itself: the item was copied but never pasted anywhere. It now goes back to the app you were in.
- Clipboard: copying two things in a row lost the first one, because the clipboard was only checked once per second. While you are copying it is checked four times a second, settling down again after four seconds; at rest it is checked exactly as before and idle cost doesn't change.
- Clipboard: in the panel, a motionless mouse stole the selection from the keyboard whenever the list scrolled. The mouse now only wins if you actually move it.
- Clipboard: you couldn't search for anything starting with a digit, because the number pasted that item outright. Digits now search, and picking by number is ⌘1–⌘9, which also works while searching.
- Clipboard: the panel stayed floating above everything when you clicked another app, and not even Esc closed it there. It now closes when it loses focus.
- Clipboard: text longer than 20,000 characters was trimmed silently; the row now says so. And Settings no longer claims that nothing touches the disk with "save to disk" off: pinned items are always saved.
- What's new: in a version that only fixed things, "What's new…" did nothing at all — the tour skips fixes on purpose and was left without a single screen. Asked for by hand it now shows the fixes too, and if there were nothing to show, it says so.
- Menu bar: the icons jumped around. When a status icon is removed, macOS forgets where you had left it, so rebuilding them lost the position of the line and the arrow. They are now saved and put back, their order is kept at launch, and "Put the icons back" no longer moves the line, which is the boundary you set: moving it revealed everything you had hidden.
- **macOS 27**: the menu bar hider hid nothing and its divider vanished. The menu bar is now a single window and macOS discards any icon that reaches half the screen's width instead of clamping it as before; the expander was 10,000 points wide. On macOS 27 it is now 45 % of the narrowest screen, recalculated when displays change, and not drawn while collapsed.
- **macOS 27**: picking an item in the clipboard history didn't paste, and after closing the panel with Esc what you typed never reached your app. When the panel closed, AppKit made the notch panel the key window and the keyboard stayed with OmniMac. The notch can now only be the key window while it shows something, and the paste's ⌘V waits until no window of ours has focus and until you release ⌥, ⇧ and ⌃ (with ⌥⇧⌘V it went out with the keys still held).
- **macOS 27**: the AirPods card showed no battery. macOS 27 writes the level with a non-breaking space before the "%" ("100 %"), which was left stuck to the number so it couldn't be parsed. It now reads the digits only. Added the product id of the newest AirPods Pro too.
- **Keyboard lock**: brightness, volume and media keys still worked. They arrive as a different event type (regular keys don't), and the system handles them before a session-level tap sees them. The tap now sits at the lowest level (HID) and catches them too, and re-enables itself if macOS disables it under load.
- Updates: Sparkle 2.10.0, which fixes applying delta updates on macOS 27.

## 0.5.1 — 2026-09-11

**Fixed**
- Performance: some app names showed up with garbled letters, like “m√°quina” instead of “máquina”. macOS hands the name over already broken; OmniMac now repairs it before showing it and leaves correctly written names alone. Same in the volume mixer, ⌘Tab by windows, the ⌘Q warning and the app cleaner.
- Notch: clicking the battery opened System Settings on General. It now opens Battery.

## 0.5.0 — 2026-09-09

**New**
- **The notch works on any Mac.** The geometry comes from the screen, not the model: where there's no physical notch it draws a floating island sized to the display. Works on an iMac, on a Mac mini with an external monitor, and on a pre-2021 MacBook.
- **A real performance monitor, not three charts.** Per-core CPU with efficiency and performance cores in different colours, GPU, memory with pressure and swap, disk (read, write and free space), network and **temperature**. Plus the thing you actually want when your Mac drags: **which apps are eating the CPU and the memory**, by name.
- **Temperature**: chip average, hottest diode, SSD, battery and every sensor on the chip, one by one. The system's thermal state is always there; the degrees only if macOS lets us read them.
- **Alerts** when the CPU has been maxed out for a while, memory is critical, disk is running low, the Mac heats up or the battery gets low. Each fires once and won't repeat until things are back to normal.
- **10-band equaliser**, global or per app, with nine ready-made presets (more bass, voice and podcast, rock, night mode…).
- **Boost past 100 %** (up to 400 %) with a peak limiter, so it doesn't crackle when several apps add up.
- **Output priority**: plug in headphones and they take over on their own; unplug them and the previous one comes back.
- **Standalone mixer** on ⌃⌥⌘V: one shortcut, sliders for whatever is playing, done.
- **Menu bar hider**: click the arrow and the icons you don't use every day appear; click again and they tuck away.
- **App cleaner**: uninstalls an app with everything it leaves behind, and finds the leftovers of apps you already deleted. Everything goes to the Trash; nothing is deleted outright.
- **Command bar** on ⌥Space: type and run any OmniMac feature, or open any app. It matches letters in order, even scattered (“slmi” finds “Silence the microphone”). **Off by default**, because ⌥Space is Raycast's and Alfred's shortcut.
- **Paste as plain text** with ⌥⇧⌘V.
- **Strip tracking from links** as you copy them: out go utm_source, fbclid, Spotify's si. Only when what you copied is a whole link, and it never touches parameters it doesn't know.
- **Brightness below macOS's minimum** with ⌃⌥⌘− and ⌃⌥⌘+, for working at night.
- **.dmg installer**: when a download finishes, OmniMac asks whether to mount the image, copy the app to Applications, eject it and move the .dmg to the Trash. It never acts without asking.
- The notch's icons reorder by dragging, and the performance charts can go in the notch, in the menu bar or nowhere.
- A **What's New** window when it updates, which you can skip.
- **Every shortcut can be changed**, one by one, in Settings. And when another app already owns a combination, OmniMac **says so** instead of staying quiet: `RegisterEventHotKey` used to fail with no warning at all, and the feature simply did nothing. Anyone with Rectangle or Magnet pressed ⌃⌥→ and nothing happened, with no explanation.

**Fixed**
- **Keep awake no longer switches itself off without telling you.** A session can stop on its own — low battery, the timer, the app quitting or updating — and with the lid closed that puts the Mac to sleep right then: you opened the laptop, found the lock screen, and had no way to know why. The notification didn't help, because it's sent exactly as the Mac is going to sleep and may never be delivered. The reason is now **saved to disk** and told to you when you come back, in Settings and with an orange coffee cup in the notch. It also warns **ten points before** the battery cut-off, while the warning can still be seen, and the rule is checked when the session starts (before, if you were already below the threshold, the session began anyway and died later on its own).
- **The menus were stuttering.** The cause was the notch's global mouse monitor: while it exists, macOS wakes the app on every mouse move across the whole system. It's now removed while a menu is open.
- The menu bar icon is now the same sparkle as the app icon; they used to be two different drawings.
- The menu bar hider was swallowing OmniMac's own icons.
- The cleaner said “freed X MB” even when it had moved nothing. It now counts only what actually reached the Trash, and it tells you macOS won't let any app touch Containers folders: those have to go from Finder.
- With the charts in the menu bar it was measuring **everything** (GPU, disk, sensors and all 445 processes) just to draw one CPU line: 1.9 % CPU at idle. The icon now asks only for what it shows.
- Eighteen translations fixed, and the Settings sidebar is wider so it no longer overlaps long labels.

## 0.4.2 — 2026-09-06

- Settings › Home › Storage: shows how much space the app and its cache take up (downloaded artwork and leftovers from Sparkle updates), a "Clean now" button that tells you how much it freed, and an automatic clean once a day (on by default, can be turned off). The web cache is capped at 16 MB on disk.

## 0.4.1 — 2026-09-05

- Settings: changing the language restarts OmniMac and reopens Settings already in the new language; the pickers in each row are vertically centred.
- Settings: closing the window destroys its content, so the Performance and Sound pages really stop sampling (they used to keep measuring with the window hidden: 0.37% CPU).
- Notch: the click tap is invalidated when it collapses (each opening used to leak a Mach port and a run loop source), and the panel is reframed only once the collapse animation has finished.
- Music: AppleScript now runs on its own thread with a run loop (`ScriptThread`) instead of on GCD, which piled up run loops and sources with every poll.
- Power use measured again (`docs/PERFORMANCE.md`): 0.02% CPU idle, under one wake-up per second, no memory growth after opening and closing the notch.
- Code: header comments in every file, test tools in `scripts/dev` (`quickbuild.sh`, `wakeups.sh`, `measure.sh`…) and the English site generator in `docs/site/tools`.

## 0.4.0 — 2026-09-04

- **English and Spanish interface**: it follows the Mac's language and can be pinned in Settings › Home › General › Language (changing it restarts the app). Permission prompts are localised too.
- Notch: the AirPods card opens in a smaller, centred panel (440×172) and collapses sooner (3.2 s; 2.2 s once the battery arrives); the shadow no longer jumps during the animation.
- Install with Homebrew: `brew install --cask BySergiMM/tap/omnimac`.
- English screenshots for the site (`--snapshots … --lang en`).

## 0.3.1 — 2026-09-04

- Notch: connecting AirPods or Beats unfolds it with an animated iPhone-style card (model and battery of each piece) and it folds back on its own; there's an option to dismiss the macOS banner (experimental). No permissions needed.

## 0.3.0 — 2026-09-04

**New**
- Notch: Calendar, Sound (per-app volume), Timer/Pomodoro (configurable) and Performance tabs; every tab and every header button can be turned on or off.
- Notch: a quick peek when the song changes, "unfolding the notch" notices (optional), it hides for full-screen apps, the battery is clickable, and there's AirDrop and a drop tray with a file picker.
- Window shortcuts: thirds, top/bottom halves, almost maximise, bigger/smaller, restore, move to another screen, drag-to-edge snapping, size cycling and **layouts** (⌃⌥1…9 saves/applies, hold to free, ⌃⌥0 undoes).
- ⌘Tab: type to search, ⌘W/⌘M/⌘H/⌘Q, optional ⌥Tab.
- Clipboard: images and files, search, pinned items (⌥P), pause, optional history on disk.
- Keep awake: until a given time, more durations, remaining time in the menu bar, a notice when it ends, stop on low battery, triggers (charger, external display) and closed-lid mode (one password, also from the installer).
- Tools: copy text from the screen (OCR, ⇧⌘2), copy a colour (⇧⌘6), mute the microphone (⌃⌥⌘M), lock the keyboard (⌃⌥⌘L), hide desktop icons, prevent an accidental ⌘Q.
- Sound: output/input, volume, balance, mute, per-app volume, ⌃⌥⌘O to cycle outputs; kept in sync with the volume keys in real time.
- Performance: three graphs (CPU, memory, network) in Settings and in the notch.
- Automatic updates (Sparkle + GitHub Releases) and a `.pkg` installer.
- Universal binary (Apple silicon and Intel), macOS 14.2 or later.
- The notch panel adapts to each screen's notch width: the tabs never end up underneath it.
- A website with real screenshots generated by the app itself (`OmniMac --snapshots <folder>`).
- Settings in the style of System Settings.

**Fixes**
- The notch draws above the menu bar, matches the physical notch exactly and doesn't show when switching desktops; it opens when you reach the top edge; AirDrop works with a single drop target.

## 0.2.0
- First version, with Keep awake, window-level ⌘Tab, Notch, Window shortcuts and Clipboard.
