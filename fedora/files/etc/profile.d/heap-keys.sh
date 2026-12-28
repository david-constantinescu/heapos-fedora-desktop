# Alt+Left and Alt+Right in a terminal jump from space to space (Ctrl goes by word)
if [ -n "${BASH_VERSION:-}" ] && [[ $- == *i* ]]; then
  bind '"\e[1;3D": vi-backward-bigword'
  bind '"\e[1;3C": vi-forward-bigword'
fi
