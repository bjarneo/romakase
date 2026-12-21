# Romakase: tty1 boots straight into romakase-ui under gamescope
# (romakase-session = `gamescope -f -- romakase-ui`, with a cage fallback for
# GPUs gamescope cannot drive). Quitting romakase-ui ends the login; getty
# autologin brings it straight back.
[ -f ~/.bashrc ] && . ~/.bashrc

if [ -z "${DISPLAY:-}" ] && [ "${XDG_VTNR:-0}" -eq 1 ]; then
  exec /usr/local/bin/romakase-session
fi
