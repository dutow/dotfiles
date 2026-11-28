# ble.sh cancels completion mid-run on keypress, task's script then
# chokes on partial output and spams errors. Wrap it, drop stderr.
_task_quiet() {
  if ! declare -F _task &>/dev/null; then
    eval "$(command task --completion bash 2>/dev/null)"
    complete -F _task_quiet task
    declare -F _task &>/dev/null || return
  fi
  _task "$@" 2>/dev/null
}
complete -F _task_quiet task
