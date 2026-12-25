# Read by every zsh, including scripts and IDE subprocesses. Interactive config lives in .zshrc.
export XDG_CONFIG_HOME=$HOME/.config
if [[ -r ~/.config/personal/zshenv ]]; then source ~/.config/personal/zshenv; fi
