_dcont() {
  local cur prev cmd
  cur=${COMP_WORDS[COMP_CWORD]}
  prev=${COMP_WORDS[COMP_CWORD-1]}
  cmd=${COMP_WORDS[1]}

  if (( COMP_CWORD == 1 )); then
    COMPREPLY=($(compgen -W "build run list clean cache help" -- "$cur"))
    return
  fi

  case $prev in
    --distro)  COMPREPLY=($(compgen -W "ubuntu-26.04 ubuntu-24.04 ubuntu-22.04 tumbleweed oracle-9 oracle-8" -- "$cur")); return ;;
    --runtime) COMPREPLY=($(compgen -W "docker podman" -- "$cur")); return ;;
    --audit)   COMPREPLY=($(compgen -W "strict soft off" -- "$cur")); return ;;
    --mount)   compopt -o filenames 2>/dev/null; COMPREPLY=($(compgen -d -- "$cur")); return ;;
    --sets|--tag|--context|--shell|--network) return ;;
  esac

  local opts
  case $cmd in
    build) opts="--distro --sets --tag --runtime --incremental" ;;
    run)   opts="--tag --mount --network --context --shell --gpu --systempaths-unconfined --nested --audit --runtime" ;;
    list|clean) opts="--runtime" ;;
    cache)
      if (( COMP_CWORD == 2 )); then
        COMPREPLY=($(compgen -W "ls clear" -- "$cur"))
        return
      fi
      opts="--tag"
      ;;
  esac
  COMPREPLY=($(compgen -W "$opts" -- "$cur"))
}
complete -F _dcont dcont
