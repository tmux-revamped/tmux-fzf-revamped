#!/bin/sh

[ -n "${FZF_REVAMPED_NAVIGATE_LOADED:-}" ] && return 0
FZF_REVAMPED_NAVIGATE_LOADED=1

fzf_revamped_unflagged() {
  awk '/^-\t/ { print substr($0, 3) }'
}

fzf_revamped_pane_targets() {
  fzf_revamped_pane_targets_rows=$(tmux list-panes -a -F "${FZF_REVAMPED_SIDEBAR_FLAG}"'#{session_name}:#{window_index}.#{pane_index}	#{session_name}:#{window_index}.#{pane_index}  #{pane_current_command}' 2>/dev/null) || fzf_revamped_pane_targets_rows=""
  printf '%s\n' "${fzf_revamped_pane_targets_rows}" | fzf_revamped_unflagged
}

fzf_revamped_pane_format() {
  awk -F '\t' '
    {
      folder = $7
      home = ENVIRON["HOME"]
      if (length(home) > 1 && (folder == home || index(folder, home "/") == 1)) { folder = "~" substr(folder, length(home) + 1) }
      title = $8
      for (i = 9; i <= NF; i++) { title = title " " $i }
      print $1 "\t" $2 ":" $3 " " $4 "  ." $5 "  " $6 "  " title "  " folder
    }
  '
}

fzf_revamped_pane_rows() {
  fzf_revamped_pane_rows_raw=$(tmux list-panes -a -F "${FZF_REVAMPED_SIDEBAR_FLAG}"'#{session_name}:#{window_index}.#{pane_index}	#{session_name}	#{window_index}	#{window_name}	#{pane_index}	#{pane_current_command}	#{pane_current_path}	#{pane_title}' 2>/dev/null) || fzf_revamped_pane_rows_raw=""
  fzf_revamped_pane_rows_raw=$(printf '%s\n' "${fzf_revamped_pane_rows_raw}" | fzf_revamped_unflagged)
  printf '%s' "${fzf_revamped_pane_rows_raw}" | fzf_revamped_pane_format
}

fzf_revamped_goto() {
  case "$1" in
  session) tmux switch-client -t "$2" 2>/dev/null || : ;;
  window) fzf_revamped_goto_window "$2" ;;
  *) fzf_revamped_goto_pane "$2" ;;
  esac
}

fzf_revamped_goto_window() {
  tmux switch-client -t "${1%%:*}" 2>/dev/null || :
  tmux select-window -t "$1" 2>/dev/null || :
}

fzf_revamped_goto_pane() {
  fzf_revamped_goto_window "${1%.*}"
  tmux select-pane -t "$1" 2>/dev/null || :
}

fzf_revamped_zoom() {
  fzf_revamped_goto_pane "$1"
  fzf_revamped_zoom_flag=$(tmux display-message -p -t "$1" '#{window_zoomed_flag}' 2>/dev/null) || fzf_revamped_zoom_flag=1
  [ "${fzf_revamped_zoom_flag}" = 1 ] || tmux resize-pane -Z -t "$1" 2>/dev/null || :
}

fzf_revamped_link() {
  fzf_revamped_link_here=$(tmux display-message -p '#{session_id}' 2>/dev/null) || fzf_revamped_link_here=""
  [ -n "${fzf_revamped_link_here}" ] || return 0
  fzf_revamped_link_window=$(tmux display-message -p -t "$1" '#{window_id}' 2>/dev/null) || fzf_revamped_link_window=""
  fzf_revamped_link_held=$(tmux list-windows -t "${fzf_revamped_link_here}" -F '#{window_id}' 2>/dev/null) || fzf_revamped_link_held=""
  case "${REVAMPED_TMUX_NEWLINE}${fzf_revamped_link_held}${REVAMPED_TMUX_NEWLINE}" in
  *"${REVAMPED_TMUX_NEWLINE}${fzf_revamped_link_window}${REVAMPED_TMUX_NEWLINE}"*) fzf_revamped_nothing "window $1 is already in this session" ;;
  *) tmux link-window -s "$1" -t "${fzf_revamped_link_here}:" 2>/dev/null || : ;;
  esac
}
