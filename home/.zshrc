eval "$(/opt/homebrew/bin/brew shellenv)"
# Keep nix-darwin packages ahead of Homebrew (brew shellenv prepends /opt/homebrew/bin).
export PATH="/run/current-system/sw/bin:$PATH"

# sops: point GUI apps (IntelliJ) at the key file, never the key. Shells find it via XDG_CONFIG_HOME.
launchctl setenv SOPS_AGE_KEY_FILE "$HOME/.config/sops/age/keys.txt"
export GOPATH=$HOME/Development/workspace
export PATH=$PATH:$HOME/Library/Android/sdk/platform-tools
export PATH=$PATH:$HOME/Development/flutter/bin
export PATH=$PATH:$HOME/bin
export PATH=$PATH:$HOME/.jetbrains
export XDG_CONFIG_HOME=$HOME/.config
export PATH="${KREW_ROOT:-$HOME/.krew}/bin:$PATH"
alias kfilt="kubectl kfilt"
eval "$(fnm env --use-on-cd)"

# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:/usr/local/bin:$PATH

# TODO: Fix long term to completion-dependent directories permissions
ZSH_DISABLE_COMPFIX="true"

# Path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time oh-my-zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="robbyrussell"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment the following line to disable bi-weekly auto-update checks.
# DISABLE_AUTO_UPDATE="true"

# Uncomment the following line to automatically update without prompting.
# DISABLE_UPDATE_PROMPT="true"

# Uncomment the following line to change how often to auto-update (in days).
# export UPDATE_ZSH_DAYS=13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git colored-man-pages colorize gh jira vagrant virtualenv pip python brew macos fasd docker kubectl helm aws fzf npm gradle)

source $ZSH/oh-my-zsh.sh

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='mvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch x86_64"

# Set personal aliases, overriding those provided by oh-my-zsh libs,
# plugins, and themes. Aliases can be placed here, though oh-my-zsh
# users are encouraged to define aliases within the ZSH_CUSTOM folder.
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"
# SourceGit only opens a repo when given a path; default to the current dir like Sourcetree's stree did
function stree { sourcegit "${${1:-$PWD}:A}" &>/dev/null &! }
alias vim="nvim"
alias vi="nvim"

function one() {
 eval $(security find-generic-password -w -s "1password" | op signin --account grannec)
}

function kall {
  for i in $(kubectl api-resources --verbs=list --namespaced -o name | grep -v "events.events.k8s.io" | grep -v "events" | sort | uniq); do
    echo "Resource:" $i
    kubectl -n ${1} get --ignore-not-found ${i}
  done
}

# Move a file from $HOME into the dotfiles repo ($DOTFILES/home, set by nix-darwin) at the
# same relative path, symlink it back, and stage it. Usage: dot-adopt ~/.config/foo/bar.toml
dot-adopt() {
  [[ -n "$DOTFILES" && -d "$DOTFILES/.git" ]] || { echo "DOTFILES is unset or not a git checkout" >&2; return 1; }
  local f rel
  for f in "$@"; do
    f="${f:a}"                       # absolute path, symlinks left alone
    rel="${f#$HOME/}"
    [[ "$rel" == /* ]]   && { echo "not under \$HOME: $f" >&2; return 1; }
    [[ -L "$f" ]]        && { echo "already a symlink: $f" >&2; return 1; }
    [[ -f "$f" ]]        || { echo "not a regular file: $f" >&2; return 1; }
    grep -qiE 'token|secret|password|api_key|private' "$f" &&
      echo "warning: $rel may contain a credential, review before committing" >&2
    mkdir -p "$DOTFILES/home/${rel:h}"
    mv "$f" "$DOTFILES/home/$rel"
    ln -s "$DOTFILES/home/$rel" "$f"
    git -C "$DOTFILES" add "home/$rel"
    echo "adopted $rel"
  done
}


export PATH="$HOME/.jenv/bin:$PATH"
eval "$(jenv init -)"


GPG_TTY=$(tty)
export GPG_TTY

source $HOME/.oh-my-zsh/custom/plugins/fzf-tab-completion/zsh/fzf-zsh-completion.sh

# Generate tenv completion at startup instead of tracking a generated file.
command -v tenv >/dev/null && source <(tenv completion zsh)

# oh-my-zsh already ran compinit; aws-sso-cli's bash-style completion needs bashcompinit too.
autoload -Uz +X bashcompinit && bashcompinit
# BEGIN_AWS_SSO_CLI
# Generated by `aws-sso setup completions --install`, with the baked-in /nix/store
# path replaced by plain `aws-sso` so it survives nix updates.

# AWS SSO requires `bashcompinit` which needs to be enabled once and
# only once in your shell.  Hence we do not include the two lines:
#
# autoload -Uz +X compinit && compinit
# autoload -Uz +X bashcompinit && bashcompinit
#
# If you do not already have these lines, you must COPY the lines
# above, place it OUTSIDE of the BEGIN/END_AWS_SSO_CLI markers
# and of course uncomment it

__aws_sso_profile_complete() {
     local _args=${AWS_SSO_HELPER_ARGS:- -L error}
    _multi_parts : "($(aws-sso ${=_args} list --csv Profile))"
}

aws-sso-profile() {
    local _args=${AWS_SSO_HELPER_ARGS:- -L error}
    local _sso=""
    local _profile=""

    if [ -n "$AWS_PROFILE" ]; then
        echo "Unable to assume a role while AWS_PROFILE is set"
        return 1
    fi

    # Parse arguments
    while [ $# -gt 0 ]; do
        case "$1" in
            -S|--sso)
                shift
                if [ -z "$1" ]; then
                    echo "Error: -S/--sso requires an argument"
                    return 1
                fi
                _sso="$1"
                shift
                ;;
            -*)
                echo "Unknown option: $1"
                echo "Usage: aws-sso-profile [-S|--sso <sso-instance>] <profile>"
                return 1
                ;;
            *)
                if [ -z "$_profile" ]; then
                    _profile="$1"
                else
                    echo "Error: Multiple profiles specified"
                    return 1
                fi
                shift
                ;;
        esac
    done

    if [ -z "$_profile" ]; then
        echo "Usage: aws-sso-profile [-S|--sso <sso-instance>] <profile>"
        return 1
    fi

    # Build and execute the eval command with optional SSO flag
    if [ -n "$_sso" ]; then
        eval $(aws-sso ${=_args} -S "$_sso" eval -p "$_profile")
    else
        eval $(aws-sso ${=_args} eval -p "$_profile")
    fi

    if [ "$AWS_SSO_PROFILE" != "$_profile" ]; then
        return 1
    fi
}

aws-sso-clear() {
    local _args=${AWS_SSO_HELPER_ARGS:- -L error}
    if [ -z "$AWS_SSO_PROFILE" ]; then
        echo "AWS_SSO_PROFILE is not set"
        return 1
    fi
    eval $(aws-sso ${=_args} eval -c)
}

compdef __aws_sso_profile_complete aws-sso-profile
complete -C aws-sso aws-sso

# END_AWS_SSO_CLI

# Added by Antigravity
export PATH="$HOME/.antigravity/antigravity/bin:$PATH"

# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end

# MLX-LM server for OpenCode on :8080. Models used before:
#   mlx-community/Qwen2.5-Coder-32B-Instruct-4bit, mlx-community/Mixtral-8x7B-Instruct-v0.1-4bit,
#   mlx-community/Meta-Llama-3.1-70B-Instruct-4bit (~48GB RAM, 8k context)
stop_mlx() { pkill -f mlx_lm.server && echo stopped || echo 'not running'; }
mlx_start() {
  [[ -n "$1" ]] || { echo "usage: mlx_start <hf-model>" >&2; return 1; }
  stop_mlx
  nohup mlx_lm.server --model "$1" --port 8080 > /tmp/mlx_server.log 2>&1 &
  sleep 2; tail -f /tmp/mlx_server.log
}


