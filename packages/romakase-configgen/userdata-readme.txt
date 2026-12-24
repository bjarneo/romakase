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
  system/state.json      Play history, favorites and the games for kids.

Hotkeys — hold SELECT, then press:
  START quit · A menu · R1 save state · L1 load state · D-pad up/down slot
  D-pad right fast-forward · D-pad left rewind (if enabled) · X pause
  Y screenshot   (Xbox labels; south/east/west/north on other pads)

On a keyboard: Right Shift is SELECT, Enter is START, Z X A S are the face
buttons (south, east, west, north), Q W are L1 R1, arrows are the D-pad.
So Right Shift + Enter quits a game and Right Shift + Z opens the menu.
In DOS, Commodore 64 and Amiga games, F12 opens the menu and all other keys go
to the game.

Kids mode: open START > Kids mode, pick the games and choose a PIN. You can also
set the play time for each day. If you forget the PIN, put an empty file with
the name reset-password on the ROMAKASE partition and restart. This also removes
the password.

Network: to upload games and BIOS files, open START > Upload games and scan
the QR code. On a computer, open http://romakase.local and type the login code
from the screen.

SSH starts when you set a password in START > Remote access. The user name is
`romakase`. The same password opens Web Drop. To use an SSH key, run
`ssh-copy-id romakase@romakase.local`. The password and the keys stay after
reboots and updates.
