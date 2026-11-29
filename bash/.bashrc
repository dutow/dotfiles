_dotfiles_bashrc=1

# System defaults (RHEL-likes don't source it on their own)
[[ -f /etc/bashrc ]] && . /etc/bashrc

# PATH
_path_prepend() {
  local p=":$PATH:"
  p=${p//:$1:/:}
  p=${p#:}
  p=${p%:}
  PATH="$1${p:+:$p}"
}
_path_prepend ~/.local/bin
[[ -d ~/.elan/bin ]] && _path_prepend ~/.elan/bin

# Environment
export EDITOR=nvim
# Preserve forwarded SSH agent when connected via SSH; use local agent otherwise
if [[ -z "$SSH_CONNECTION" ]] || [[ -z "$SSH_AUTH_SOCK" ]]; then
  if [[ -n "$XDG_RUNTIME_DIR" && -S "$XDG_RUNTIME_DIR/ssh-agent.socket" ]]; then
    export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/ssh-agent.socket"
  fi
fi
export DOTFILES_AICONT_DIR="${DOTFILES_AICONT_DIR:-$HOME/.aicont}"
export VAGRANT_DEFAULT_PROVIDER=libvirt

# Android SDK lives at one fixed path on host and in containers alike, so a
# project built inside dcont opens unchanged in host Android Studio (sdk.dir and
# NDK paths match everywhere). In containers ~/Android/Sdk is a symlink into the
# per-context persist dir, so the SDK still survives rebuilds.
export ANDROID_HOME="$HOME/Android/Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
_path_prepend "$ANDROID_HOME/platform-tools"
_path_prepend "$ANDROID_HOME/cmdline-tools/latest/bin"
export PATH

_in_container=
[[ -f /.dockerenv || -f /run/.containerenv ]] && _in_container=1

if [[ -n $_in_container ]]; then
  # Keep mutable Android state (gradle cache, adb keys, AVDs) in the per-context
  # persist dir so it stays isolated and survives rebuilds. These paths don't
  # leak into project files, so they don't need to match the host.
  export ANDROID_USER_HOME="$HOME/.aicontext/persist/android/user"
  export GRADLE_USER_HOME="$HOME/.aicontext/persist/android/gradle"
  if [[ -z "${JAVA_HOME:-}" ]] && command -v java &>/dev/null; then
    JAVA_HOME="$(readlink -f "$(command -v java)")"
    JAVA_HOME="${JAVA_HOME%/*/*}"
    export JAVA_HOME
  fi
fi

# Everything below is for interactive shells only
[[ $- == *i* ]] || return

# ble.sh: syntax highlighting + autosuggestions, only on a real terminal
_blesh=~/.local/share/blesh/ble.sh
if [[ -t 0 && -t 1 && $TERM != dumb && -r $_blesh ]]; then
  source "$_blesh" --noattach
  # defaults use light backgrounds, unreadable on dark themes
  ble-face auto_complete=fg=242
  ble-face region_insert=fg=74
  ble-face menu_filter_input=fg=214,bold
  # modifyOtherKeys sends shift+space separately, unbound by default
  ble-bind -f S-SP magic-space
fi
unset _blesh

# Load SSH keys into agent on first interactive shell (console/WSL)
# Desktop (Hyprland) handles this via exec-once with askpass
if [[ -n "$SSH_AUTH_SOCK" && -z "$SSH_CONNECTION" && -z "$HYPRLAND_INSTANCE_SIGNATURE" ]]; then
  if ! ssh-add -l &>/dev/null && [[ -t 0 ]]; then
    SSH_ASKPASS_REQUIRE=prefer ssh-add
  fi
fi

# History
HISTFILE=~/.bash_history
HISTSIZE=10000
HISTFILESIZE=10000
HISTCONTROL=ignoreboth
shopt -s histappend

if [[ ${BLE_VERSION-} ]]; then
  bleopt history_share=1
else
  PROMPT_COMMAND="history -a; history -n${PROMPT_COMMAND:+; $PROMPT_COMMAND}"
  bind '"\e[1;5D": backward-word'
  bind '"\e[1;5C": forward-word'
  bind '"\e[H": beginning-of-line'
  bind '"\e[F": end-of-line'
  bind '"\e[3~": delete-char'
fi

# Completion
if [[ -z ${BASH_COMPLETION_VERSINFO-} && -r /usr/share/bash-completion/bash_completion ]]; then
  . /usr/share/bash-completion/bash_completion
fi
for _f in ~/.dotfiles/bash/completions/*.bash; do
  [[ -r $_f ]] && . "$_f"
done
unset _f

# dotenv: source .env on cd, asks first (allow/deny lists remembered)
_dotenv_load() {
  local f="$PWD/${DOTENV_FILE:-.env}"
  [[ -f $f ]] || return 0
  local dir="${XDG_CACHE_HOME:-$HOME/.cache}/dotenv"
  local allowed="$dir/allowed.list" denied="$dir/disallowed.list"
  if ! grep -qxF -- "$PWD" "$allowed" 2>/dev/null; then
    grep -qxF -- "$PWD" "$denied" 2>/dev/null && return 0
    [[ -t 0 ]] || return 0
    local c
    read -r -n 1 -p "dotenv: found '${f##*/}' file. Source it? ([Y]es/[n]o/[a]lways/n[e]ver) " c
    [[ -n $c ]] && echo
    case $c in
      [nN]) return 0 ;;
      [aA]) mkdir -p "$dir" && echo "$PWD" >>"$allowed" ;;
      [eE]) mkdir -p "$dir" && echo "$PWD" >>"$denied"; return 0 ;;
    esac
  fi
  set -a
  . "$f"
  set +a
  return 0
}
# zsh-like chpwd hooks; mise defines the same cd/pushd/popd wrappers
_chpwd() {
  builtin "$@" || return
  local h
  for h in ${chpwd_functions[@]+"${chpwd_functions[@]}"}; do
    "$h" || break
  done
  return 0
}
cd()    { _chpwd cd "$@"; }
pushd() { _chpwd pushd "$@"; }
popd()  { _chpwd popd "$@"; }
chpwd_functions+=(_dotenv_load)
_dotenv_load

# git-subrepo
if [[ -f ~/.git-subrepo/.rc ]]; then
  source ~/.git-subrepo/.rc
fi

# mise (version manager)
if command -v mise &>/dev/null; then
  eval "$(mise activate bash)"
fi

# Container-only aliases (dcont / docker / podman)
if [[ -n $_in_container ]]; then
  alias yclaude='claude --dangerously-skip-permissions'
  alias ycodex='codex --dangerously-bypass-approvals-and-sandbox'
  alias yagy='agy --dangerously-skip-permissions'
fi
unset _in_container

# Starship prompt
command -v starship &>/dev/null && eval "$(starship init bash)"

[[ ${BLE_VERSION-} ]] && ble-attach

# opencode
export PATH=/home/dutow/.opencode/bin:$PATH
