# Romakase: tty1 boots straight into ES-DE under gamescope
# (romakase-session = `gamescope -f -- es-de`, with a cage fallback for GPUs
# gamescope cannot drive). Quitting ES-DE ends the login; getty autologin
# brings it straight back.
[ -f ~/.bashrc ] && . ~/.bashrc

if [ -z "${DISPLAY:-}" ] && [ "${XDG_VTNR:-0}" -eq 1 ]; then
  exec /usr/local/bin/romakase-session
fi
