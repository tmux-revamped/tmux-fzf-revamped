#!/bin/sh

[ -n "${FZF_REVAMPED_SIDEBAR_LOADED:-}" ] && return 0
FZF_REVAMPED_SIDEBAR_LOADED=1

# shellcheck source=SCRIPTDIR/../lib/fzf.sh
. "${REVAMPED_LIB:?}/fzf.sh"

fzf_revamped_sidebar_state() {
  tmux list-clients -F 'C	#{client_name}	#{window_id}	#{pane_id}	#{window_zoomed_flag}' \; list-panes -a -f "${FZF_REVAMPED_IS_SIDEBAR}" -F 'P	#{@fzf_revamped_sidebar_client}	#{pane_id}	#{window_id}	#{pane_width}' 2>/dev/null
}

fzf_revamped_sidebar_plan() {
  awk -F '\t' '
    $1 == "C" { window[$2] = $3; pane[$2] = $4; zoomed[$2] = $5; next }
    $1 == "P" && !seen[$3]++ {
      if (!($2 in window)) { print "kill\t" $3; next }
      if (window[$2] != $4 && zoomed[$2] != 1) { print "move\t" $3 "\t" pane[$2] "\t" $5; next }
      print "stay\t" $3
    }
  '
}

fzf_revamped_sidebar_hooks() {
  fzf_revamped_sidebar_hooks_flag="$1"
  fzf_revamped_sidebar_hooks_command="$2"
  set --
  for fzf_revamped_sidebar_hooks_name in ${FZF_REVAMPED_SIDEBAR_HOOKS}; do
    [ "$#" -eq 0 ] || set -- "$@" ";"
    set -- "$@" set-hook "${fzf_revamped_sidebar_hooks_flag}" "${fzf_revamped_sidebar_hooks_name}[${FZF_REVAMPED_SIDEBAR_HOOK_INDEX}]"
    [ -z "${fzf_revamped_sidebar_hooks_command}" ] || set -- "$@" "${fzf_revamped_sidebar_hooks_command}"
  done
  tmux "$@" 2>/dev/null || :
}

fzf_revamped_sidebar_hook() {
  fzf_revamped_sidebar_hook_tool=$(fzf_revamped_tool) || return
  fzf_revamped_sidebar_hook_run=$(fzf_revamped_double "${fzf_revamped_sidebar_hook_tool} sidebar follow") || return
  fzf_revamped_sidebar_hooks -g "run-shell -b ${fzf_revamped_sidebar_hook_run}"
}

fzf_revamped_sidebar_follow() {
  fzf_revamped_sidebar_follow_state=$(fzf_revamped_sidebar_state) || fzf_revamped_sidebar_follow_state=""
  fzf_revamped_sidebar_follow_plan=$(printf '%s\n' "${fzf_revamped_sidebar_follow_state}" | fzf_revamped_sidebar_plan) || return
  fzf_revamped_sidebar_follow_kept=0
  while IFS='	' read -r fzf_revamped_sidebar_follow_verb fzf_revamped_sidebar_follow_pane fzf_revamped_sidebar_follow_to fzf_revamped_sidebar_follow_width; do
    case "${fzf_revamped_sidebar_follow_verb}" in
    kill) tmux kill-pane -t "${fzf_revamped_sidebar_follow_pane}" 2>/dev/null || : ;;
    move)
      fzf_revamped_sidebar_follow_kept=1
      tmux join-pane -d -h -b -f -l "${fzf_revamped_sidebar_follow_width}" -s "${fzf_revamped_sidebar_follow_pane}" -t "${fzf_revamped_sidebar_follow_to}" \; send-keys -t "${fzf_revamped_sidebar_follow_pane}" C-l 2>/dev/null || :
      ;;
    stay)
      fzf_revamped_sidebar_follow_kept=1
      tmux send-keys -t "${fzf_revamped_sidebar_follow_pane}" C-l 2>/dev/null || :
      ;;
    *) : ;;
    esac
  done <<EOF
${fzf_revamped_sidebar_follow_plan}
EOF
  [ "${fzf_revamped_sidebar_follow_kept}" = 1 ] || fzf_revamped_sidebar_hooks -gu ""
}

fzf_revamped_sidebar_pane_of() {
  printf '%s\n' "$2" | FZF_REVAMPED_CLIENT="$1" awk -F '\t' '$1 == "P" && $2 == ENVIRON["FZF_REVAMPED_CLIENT"] { print $3; exit }'
}

fzf_revamped_sidebar_others() {
  printf '%s\n' "$2" | FZF_REVAMPED_CLIENT="$1" awk -F '\t' '$1 == "P" && $2 != ENVIRON["FZF_REVAMPED_CLIENT"] { count++ } END { print count + 0 }'
}

fzf_revamped_sidebar_at() {
  printf '%s\n' "$2" | FZF_REVAMPED_CLIENT="$1" awk -F '\t' '$1 == "C" && $2 == ENVIRON["FZF_REVAMPED_CLIENT"] { print $4; exit }'
}

fzf_revamped_sidebar_width() {
  awk -v list="$1" -v fallback="${FZF_REVAMPED_WIDTH_PRESETS}" -v now="$2" '
    function keep(text,    words, count, i) {
      count = split(text, words, " ")
      for (i = 1; i <= count; i++) { if (words[i] ~ /^[1-9][0-9]*$/) { width[++total] = words[i] } }
    }
    BEGIN {
      keep(list)
      if (!total) { keep(fallback) }
      for (i = 1; i <= total; i++) { if (width[i] == now) { print width[i % total + 1]; exit } }
      print width[1]
    }
  '
}

fzf_revamped_sidebar_close() {
  fzf_revamped_sidebar_close_state=$(fzf_revamped_sidebar_state) || fzf_revamped_sidebar_close_state=""
  fzf_revamped_sidebar_close_pane=$(fzf_revamped_sidebar_pane_of "$1" "${fzf_revamped_sidebar_close_state}") || return
  fzf_revamped_sidebar_close_others=$(fzf_revamped_sidebar_others "$1" "${fzf_revamped_sidebar_close_state}") || return
  [ "${fzf_revamped_sidebar_close_others}" != 0 ] || fzf_revamped_sidebar_hooks -gu ""
  [ -z "${fzf_revamped_sidebar_close_pane}" ] || tmux kill-pane -t "${fzf_revamped_sidebar_close_pane}" 2>/dev/null || :
}

fzf_revamped_sidebar_mark() {
  tmux set-option -p -t "$1" @fzf_revamped_sidebar_client "$2" \; set-option -p -t "$1" synchronize-panes off 2>/dev/null || :
}

fzf_revamped_sidebar_open() {
  fzf_revamped_sidebar_open_state=$(fzf_revamped_sidebar_state) || fzf_revamped_sidebar_open_state=""
  fzf_revamped_sidebar_open_pane=$(fzf_revamped_sidebar_pane_of "$1" "${fzf_revamped_sidebar_open_state}") || return
  if [ -n "${fzf_revamped_sidebar_open_pane}" ]; then
    fzf_revamped_sidebar_follow
    return
  fi
  fzf_revamped_sidebar_open_at=$(fzf_revamped_sidebar_at "$1" "${fzf_revamped_sidebar_open_state}") || return
  [ -n "${fzf_revamped_sidebar_open_at}" ] || fzf_revamped_usage "no client given" || return
  fzf_revamped_load || return
  fzf_revamped_sidebar_open_width=$(fzf_revamped_sidebar_width "${FZF_REVAMPED_S_sidebar_widths}" "") || return
  fzf_revamped_sidebar_open_tool=$(fzf_revamped_tool) || return
  fzf_revamped_sidebar_open_carried=$(fzf_revamped_carried) || return
  fzf_revamped_sidebar_open_client=$(fzf_revamped_quote "$1") || return
  fzf_revamped_sidebar_open_pane=$(tmux split-window -d -h -b -f -l "${fzf_revamped_sidebar_open_width}" -t "${fzf_revamped_sidebar_open_at}" -P -F '#{pane_id}' "${fzf_revamped_sidebar_open_tool}${fzf_revamped_sidebar_open_carried} sidebar run ${fzf_revamped_sidebar_open_client}") || return
  fzf_revamped_sidebar_mark "${fzf_revamped_sidebar_open_pane}" "$1"
  fzf_revamped_sidebar_hook
}

fzf_revamped_sidebar_toggle() {
  fzf_revamped_sidebar_toggle_state=$(fzf_revamped_sidebar_state) || fzf_revamped_sidebar_toggle_state=""
  fzf_revamped_sidebar_toggle_pane=$(fzf_revamped_sidebar_pane_of "$1" "${fzf_revamped_sidebar_toggle_state}") || return
  if [ -n "${fzf_revamped_sidebar_toggle_pane}" ]; then
    fzf_revamped_sidebar_close "$1"
    return
  fi
  fzf_revamped_sidebar_open "$1"
}

fzf_revamped_sidebar_query() {
  tmux list-clients -F 'C	#{client_name}	#{session_id}:#{window_id}' \; list-panes -a -F 'P	#{session_id}	#{window_id}	#{pane_id}	#{window_index}	#{pane_index}	#{pane_current_command}	#{?@fzf_revamped_sidebar_client,1,0}	#{pane_width}	#{pane_height}	#{session_name}	#{window_name}' 2>/dev/null
}

fzf_revamped_sidebar_tree() {
  FZF_REVAMPED_CLIENT="$1" FZF_REVAMPED_ME="$2" FZF_REVAMPED_FOLDED="$3" awk -F '\t' '
    function folded(id) { return index(ENVIRON["FZF_REVAMPED_FOLDED"], " " id " ") > 0 }
    function add(id, text) { rows[++total] = id "\t" text; seen[id] = 1 }
    $1 == "C" && $2 == ENVIRON["FZF_REVAMPED_CLIENT"] { here = $3 }
    $1 != "P" { next }
    {
      session = $2
      window = session ":" $3
      if ($4 == ENVIRON["FZF_REVAMPED_ME"]) { width = $9; height = $10 }
      if (!(session in seen)) { add(session, (folded(session) ? "+ " : "- ") $11) }
      if (folded(session)) { next }
      if (!(window in seen)) { add(window, "  " (folded(window) ? "+ " : "- ") $5 " " $12 (window == here ? " *" : "")) }
      if (folded(window) || $8 == 1) { next }
      add(window "." $4, "      ." $6 " " $7)
    }
    END {
      print width "\t" height "\t" here
      for (i = 1; i <= total; i++) { print rows[i] }
    }
  '
}

fzf_revamped_sidebar_step() {
  printf '%s\n' "$1" | FZF_REVAMPED_CURSOR="$2" awk -F '\t' -v by="$3" '
    { id[NR] = $1 }
    $1 == ENVIRON["FZF_REVAMPED_CURSOR"] { at = NR }
    END {
      at = (at ? at : 1) + by
      if (at < 1) { at = 1 }
      if (at > NR) { at = NR }
      print id[at]
    }
  '
}

fzf_revamped_sidebar_draw() {
  printf '\033[?7l\033[?25l\033[H\033[2J'
  printf '%s\n' "$1" | FZF_REVAMPED_CURSOR="$2" awk -F '\t' -v height="$3" '
    { id[NR] = $1; text[NR] = $2 }
    $1 == ENVIRON["FZF_REVAMPED_CURSOR"] { at = NR }
    END {
      room = height > 0 ? height : NR
      first = at > room ? at - room + 1 : 1
      for (i = first; i <= NR && i < first + room; i++) {
        printf "%s%s%s%s", (i > first ? "\n" : ""), (i == at ? "\033[7m" : ""), text[i], (i == at ? "\033[0m" : "")
      }
    }
  '
}

fzf_revamped_sidebar_read() {
  dd bs=1 count=1 2>/dev/null | tr '\000' '\001' || :
  printf '.'
}

fzf_revamped_sidebar_refresh() {
  fzf_revamped_sidebar_refresh_raw=$(fzf_revamped_sidebar_query) || fzf_revamped_sidebar_refresh_raw=""
  fzf_revamped_sidebar_refresh_tree=$(printf '%s\n' "${fzf_revamped_sidebar_refresh_raw}" | fzf_revamped_sidebar_tree "${FZF_REVAMPED_SIDEBAR_CLIENT}" "${FZF_REVAMPED_SIDEBAR_ME}" "${FZF_REVAMPED_SIDEBAR_FOLDED}") || return
  IFS='	' read -r FZF_REVAMPED_SIDEBAR_WIDE FZF_REVAMPED_SIDEBAR_HIGH FZF_REVAMPED_SIDEBAR_HERE <<EOF
${fzf_revamped_sidebar_refresh_tree}
EOF
  FZF_REVAMPED_SIDEBAR_ROWS="${fzf_revamped_sidebar_refresh_tree#*"${REVAMPED_TMUX_NEWLINE}"}"
  [ -n "${FZF_REVAMPED_SIDEBAR_CURSOR}" ] || FZF_REVAMPED_SIDEBAR_CURSOR="${FZF_REVAMPED_SIDEBAR_HERE}"
  FZF_REVAMPED_SIDEBAR_CURSOR=$(fzf_revamped_sidebar_step "${FZF_REVAMPED_SIDEBAR_ROWS}" "${FZF_REVAMPED_SIDEBAR_CURSOR}" 0)
}

fzf_revamped_sidebar_folded() {
  case "${FZF_REVAMPED_SIDEBAR_FOLDED}" in
  *" $1 "*) return 0 ;;
  *) return 1 ;;
  esac
}

fzf_revamped_sidebar_fold() {
  case "${FZF_REVAMPED_SIDEBAR_CURSOR}" in
  *.*) FZF_REVAMPED_SIDEBAR_CURSOR="${FZF_REVAMPED_SIDEBAR_CURSOR%.*}" ;;
  *) ! fzf_revamped_sidebar_folded "${FZF_REVAMPED_SIDEBAR_CURSOR}" || FZF_REVAMPED_SIDEBAR_CURSOR="${FZF_REVAMPED_SIDEBAR_CURSOR%:*}" ;;
  esac
  fzf_revamped_sidebar_folded "${FZF_REVAMPED_SIDEBAR_CURSOR}" || FZF_REVAMPED_SIDEBAR_FOLDED="${FZF_REVAMPED_SIDEBAR_FOLDED}${FZF_REVAMPED_SIDEBAR_CURSOR} "
}

fzf_revamped_sidebar_unfold() {
  fzf_revamped_sidebar_folded "${FZF_REVAMPED_SIDEBAR_CURSOR}" || return 0
  FZF_REVAMPED_SIDEBAR_FOLDED="${FZF_REVAMPED_SIDEBAR_FOLDED%%" ${FZF_REVAMPED_SIDEBAR_CURSOR} "*} ${FZF_REVAMPED_SIDEBAR_FOLDED#*" ${FZF_REVAMPED_SIDEBAR_CURSOR} "}"
}

fzf_revamped_sidebar_switch() {
  [ -z "$1" ] || tmux switch-client -c "${FZF_REVAMPED_SIDEBAR_CLIENT}" -t "$1" 2>/dev/null || :
}

fzf_revamped_sidebar_filter() {
  fzf_revamped_sidebar_filter_items=$(fzf_revamped_pane_rows) || return
  fzf_revamped_sidebar_filter_pick=$(fzf_revamped_pick_one "${fzf_revamped_sidebar_filter_items}")
  fzf_revamped_sidebar_filter_id=$(fzf_revamped_id_of "${fzf_revamped_sidebar_filter_pick}")
  fzf_revamped_sidebar_switch "${fzf_revamped_sidebar_filter_id}"
}

fzf_revamped_sidebar_cycle() {
  fzf_revamped_sidebar_cycle_to=$(fzf_revamped_sidebar_width "${FZF_REVAMPED_S_sidebar_widths}" "${FZF_REVAMPED_SIDEBAR_WIDE}") || return
  [ -z "${FZF_REVAMPED_SIDEBAR_ME}" ] || tmux resize-pane -t "${FZF_REVAMPED_SIDEBAR_ME}" -x "${fzf_revamped_sidebar_cycle_to}" 2>/dev/null || :
}

fzf_revamped_sidebar_press() {
  case "$1" in
  j | B) FZF_REVAMPED_SIDEBAR_CURSOR=$(fzf_revamped_sidebar_step "${FZF_REVAMPED_SIDEBAR_ROWS}" "${FZF_REVAMPED_SIDEBAR_CURSOR}" 1) ;;
  k | A) FZF_REVAMPED_SIDEBAR_CURSOR=$(fzf_revamped_sidebar_step "${FZF_REVAMPED_SIDEBAR_ROWS}" "${FZF_REVAMPED_SIDEBAR_CURSOR}" -1) ;;
  h)
    fzf_revamped_sidebar_fold
    fzf_revamped_sidebar_refresh
    ;;
  l)
    fzf_revamped_sidebar_unfold
    fzf_revamped_sidebar_refresh
    ;;
  w)
    fzf_revamped_sidebar_cycle
    fzf_revamped_sidebar_refresh
    ;;
  /)
    fzf_revamped_sidebar_filter
    fzf_revamped_sidebar_refresh
    ;;
  "${FZF_REVAMPED_CR}" | "${REVAMPED_TMUX_NEWLINE}")
    fzf_revamped_sidebar_switch "${FZF_REVAMPED_SIDEBAR_CURSOR}"
    fzf_revamped_sidebar_refresh
    ;;
  "${FZF_REVAMPED_REDRAW}") fzf_revamped_sidebar_refresh ;;
  *) : ;;
  esac
}

fzf_revamped_sidebar_run() {
  fzf_revamped_load || return
  FZF_REVAMPED_SIDEBAR_CLIENT="$1"
  FZF_REVAMPED_SIDEBAR_ME="${TMUX_PANE:-}"
  FZF_REVAMPED_SIDEBAR_FOLDED=" "
  FZF_REVAMPED_SIDEBAR_CURSOR=""
  FZF_REVAMPED_CR=$(printf '\r')
  FZF_REVAMPED_REDRAW=$(printf '\014')
  [ -z "${FZF_REVAMPED_SIDEBAR_ME}" ] || fzf_revamped_sidebar_mark "${FZF_REVAMPED_SIDEBAR_ME}" "$1"
  [ ! -t 0 ] || stty -icanon -echo -icrnl min 1 time 0
  fzf_revamped_sidebar_refresh || return
  while :; do
    fzf_revamped_sidebar_draw "${FZF_REVAMPED_SIDEBAR_ROWS}" "${FZF_REVAMPED_SIDEBAR_CURSOR}" "${FZF_REVAMPED_SIDEBAR_HIGH}"
    fzf_revamped_sidebar_run_key=$(fzf_revamped_sidebar_read)
    fzf_revamped_sidebar_run_key="${fzf_revamped_sidebar_run_key%.}"
    case "${fzf_revamped_sidebar_run_key}" in
    "") return 0 ;;
    q) break ;;
    *) fzf_revamped_sidebar_press "${fzf_revamped_sidebar_run_key}" ;;
    esac
  done
  fzf_revamped_sidebar_close "${FZF_REVAMPED_SIDEBAR_CLIENT}"
}

fzf_revamped_sidebar() {
  case "$1" in
  follow) fzf_revamped_sidebar_follow ;;
  run) fzf_revamped_sidebar_run "$2" ;;
  open | close | toggle)
    fzf_revamped_sidebar_named="$2"
    [ -n "${fzf_revamped_sidebar_named}" ] || fzf_revamped_sidebar_named=$(tmux display-message -p '#{client_name}' 2>/dev/null) || fzf_revamped_sidebar_named=""
    [ -n "${fzf_revamped_sidebar_named}" ] || fzf_revamped_usage "no client given" || return
    "fzf_revamped_sidebar_$1" "${fzf_revamped_sidebar_named}"
    ;;
  *) fzf_revamped_usage "unknown sidebar action '$1'" ;;
  esac
}
