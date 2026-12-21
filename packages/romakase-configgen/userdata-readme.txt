ROMAKASE — your SHARE partition
===============================

Everything you own lives here. The operating system itself is read-only and
is replaced wholesale on update; this partition is never touched.

  roms/<system>/     Put games here (one folder per system, e.g. roms/snes).
  bios/              BIOS / firmware files (e.g. scph5501.bin for psx).
  saves/<system>/    In-game battery saves.
  states/<system>/   Save states (hotkey: SELECT + R1 / SELECT + L1).
  screenshots/       Screenshots.
  media/             Optional scraped artwork (<system>/covers, screenshots, ...).
  system/romakase.conf   Your settings. Open it or press START in the UI.
  system/state.json      Play history and favorites.

Hotkeys — hold SELECT, then press:
  START quit · A menu · R1 save state · L1 load state · D-pad up/down slot
  D-pad right fast-forward · D-pad left rewind (if enabled) · X pause
  Y screenshot   (Xbox labels; south/east/west/north on other pads)

On a keyboard: Right Shift is SELECT, Enter is START, Z X A S are the face
buttons (south, east, west, north), Q W are L1 R1, arrows are the D-pad.
So Right Shift + Enter quits a game and Right Shift + Z opens the menu.

Network: open http://romakase.local or the IP address in START > Upload games
from any phone or computer to upload games and BIOS files. Connect over SSH
with `ssh romakase@romakase.local` using password `romakase`. Install an SSH
key with `ssh-copy-id romakase@romakase.local`. Keys persist in
`/userdata/system/ssh-user` across reboots and updates. To keep a new password
across reboots, run `passwd`, then `romakase-save-overlay`.
