#!/usr/bin/env bats

# shellcheck source=test/pickers_helpers.bash
source "${BATS_TEST_DIRNAME:-.}/pickers_helpers.bash"

bats_require_minimum_version 1.5.0

sidebar_pane() {
  local panes
  panes=$(tmux list-panes -a -F '#{pane_id}|#{@fzf_revamped_sidebar_client}')
  awk -F '|' '$2 != "" { print $1; exit }' <<<"${panes}"
}

sidebar_count() {
  local panes
  panes=$(tmux list-panes -a -F '#{@fzf_revamped_sidebar_client}')
  grep -c . <<<"${panes}" || :
}

sidebars_are() {
  local now
  now=$(sidebar_count)
  [[ "${now}" == "$1" ]]
}

sidebar_is() {
  local pane now
  pane=$(sidebar_pane)
  [[ -n "${pane}" ]] || return 1
  now=$(tmux display-message -p -t "${pane}" "$1")
  [[ "${now}" == "$2" ]]
}

hook_count() {
  local session window
  session=$(tmux show-hooks -g)
  window=$(tmux show-hooks -gw)
  printf '%s\n%s\n' "${session}" "${window}" | grep -c '\[7309\]' || :
}

hooks_are() {
  local now
  now=$(hook_count)
  [[ "${now}" == "$1" ]]
}

press() {
  command tmux -S "${HOST}" send-keys -t host "$@"
}

opened() {
  bound_on sidebar_key G
  press C-b G
  wait_for host_shows "- 0 editor *"
  local pane
  pane=$(sidebar_pane)
  tmux select-pane -t "${pane}"
}

without_list_filters() {
  local real
  real=$(type -P tmux)
  cat >"${BATS_TEST_TMPDIR}/stubs/tmux" <<EOF
#!/bin/sh
{ set +x; } 2>/dev/null
case "\$1" in
list-panes | list-windows | list-sessions)
  for word in "\$@"; do
    [ "\${word}" != -f ] || { printf '%s\n' 'unknown flag -f' >&2; exit 1; }
  done
  ;;
*) ;;
esac
exec "${real}" "\$@"
EOF
  chmod +x "${BATS_TEST_TMPDIR}/stubs/tmux"
}

marked_pane() {
  local pane
  pane=$(tmux split-window -d -t test:0 -P -F '#{pane_id}' "exec sleep 300")
  tmux set-option -p -t "${pane}" @fzf_revamped_sidebar_client "$1"
  printf '%s\n' "${pane}"
}

@test "sidebar - pressing its key opens a narrow pane on the left holding the tree" {
  # Arrange
  bound_on sidebar_key G

  # Act
  press C-b G

  # Assert
  wait_for host_shows "- 1 logs"
  wait_for sidebar_is '#{pane_left} #{pane_width} #{window_index} #{pane_active}' "0 30 0 0"
  run hooks_are 13
  [[ "${status}" -eq 0 ]]
}

@test "sidebar - it moves with the client to another window" {
  # Arrange
  opened

  # Act
  press C-b 1

  # Assert
  wait_for sidebar_is '#{window_index} #{pane_left}' "1 0"
  wait_for host_shows "- 1 logs *"
  run sidebar_count
  [[ "${output}" == "1" ]]
}

@test "sidebar - it moves with the client to another session" {
  # Arrange
  local client
  opened
  client=$(first_client)

  # Act
  tmux switch-client -c "${client}" -t other

  # Assert
  wait_for sidebar_is '#{session_name} #{pane_left}' "other 0"
}

@test "sidebar - pressing its key again closes it and removes its hooks" {
  # Arrange
  opened
  tmux select-pane -t test:0.1

  # Act
  press C-b G

  # Assert
  wait_for sidebars_are 0
  wait_for hooks_are 0
}

@test "sidebar - Enter switches to the row under the cursor" {
  # Arrange
  opened
  press j
  press Down

  # Act
  press Enter

  # Assert
  wait_for client_on '#{window_name}' logs
  wait_for sidebar_is '#{window_index}' 1
}

@test "sidebar - k and Up move back up the tree" {
  # Arrange
  opened
  press k
  press Up
  press k

  # Act
  press Enter

  # Assert
  wait_for client_on '#{session_name}' other
}

@test "sidebar - h folds a window and then its session, and l unfolds" {
  # Arrange
  opened
  press h
  wait_for host_shows "+ 0 editor"
  press h
  wait_for host_shows "+ test"

  # Act
  press l

  # Assert
  wait_for host_shows "+ 0 editor"
}

@test "sidebar - w cycles through the width presets and back to the first" {
  # Arrange
  opened
  press w
  wait_for sidebar_is '#{pane_width}' 40
  press w
  wait_for sidebar_is '#{pane_width}' 60

  # Act
  press w

  # Assert
  wait_for sidebar_is '#{pane_width}' 30
}

@test "sidebar - slash filters the panes in fzf and switches to the pick" {
  # Arrange
  local pick
  opened
  pick=$(line other:0.0 "other:0")
  answers "${pick}"

  # Act
  press /

  # Assert
  wait_for client_on '#{session_name}' other
  wait_for sidebar_is '#{session_name}' other
  run grep -c 'sidebar run' "${BATS_TEST_TMPDIR}/fzf.input"
  [[ "${output}" == "0" ]]
}

@test "sidebar - q closes it" {
  # Arrange
  opened

  # Act
  press q

  # Assert
  wait_for sidebars_are 0
  wait_for hooks_are 0
}

@test "sidebar - a width from the environment rides on the key it binds" {
  # Arrange
  tmux set-environment -g PATH "${BATS_TEST_TMPDIR}/stubs:${PATH}"
  FZF_REVAMPED_SIDEBAR_WIDTHS="25 35" tool --sidebar-key G apply

  # Act
  press C-b G

  # Assert
  wait_for sidebar_is '#{pane_width}' 25
}

@test "sidebar - open twice keeps one pane, and close removes it" {
  # Arrange
  local client
  client=$(first_client)
  tool sidebar open "${client}"
  tool sidebar open "${client}"
  wait_for sidebars_are 1

  # Act
  tool sidebar close "${client}"

  # Assert
  [[ "${status}" -eq 0 ]]
  wait_for sidebars_are 0
  wait_for hooks_are 0
}

@test "sidebar - toggle opens for the current client and closes again" {
  # Arrange
  tool sidebar
  wait_for sidebars_are 1

  # Act
  tool sidebar toggle

  # Assert
  wait_for sidebars_are 0
}

@test "sidebar - follow moves a sidebar left behind, then redraws it where it is" {
  # Arrange
  local client pane
  client=$(first_client)
  pane=$(marked_pane "${client}")
  tmux select-window -t test:1
  tool sidebar follow

  # Act
  tool sidebar follow

  # Assert
  [[ "${status}" -eq 0 ]]
  run tmux display-message -p -t "${pane}" '#{window_index} #{pane_left}'
  [[ "${output}" == "1 0" ]]
}

@test "sidebar - follow leaves a zoomed window alone" {
  # Arrange
  local client pane
  client=$(first_client)
  pane=$(marked_pane "${client}")
  tmux split-window -d -t test:1
  tmux resize-pane -Z -t test:1.0
  tmux select-window -t test:1

  # Act
  tool sidebar follow

  # Assert
  run tmux display-message -p -t "${pane}" '#{window_index}'
  [[ "${output}" == "0" ]]
  run tmux display-message -p -t test:1 '#{window_zoomed_flag}'
  [[ "${output}" == "1" ]]
}

@test "sidebar - follow removes the pane of a client that is gone" {
  # Arrange
  marked_pane gone >/dev/null

  # Act
  tool sidebar follow

  # Assert
  [[ "${status}" -eq 0 ]]
  run sidebar_count
  [[ "${output}" == "0" ]]
}

@test "sidebar - the tree and the pane list leave the sidebar pane out" {
  # Arrange
  local pane
  pane=$(marked_pane gone)
  answers ''

  # Act
  tool tree

  # Assert
  run grep -c 'sleep' "${BATS_TEST_TMPDIR}/fzf.input"
  [[ "${output}" == "0" ]]
}

@test "sidebar - the pane list leaves the sidebar pane out on a tmux without list filters" {
  # Arrange
  local pane
  pane=$(marked_pane gone)
  without_list_filters
  answers ''

  # Act
  tool pane

  # Assert
  run grep -c 'sleep' "${BATS_TEST_TMPDIR}/fzf.input"
  [[ "${output}" == "0" ]]
  run cut -f 1 "${BATS_TEST_TMPDIR}/fzf.input"
  [[ "${output}" == $'other:0.0\ntest:0.0\ntest:1.0' ]]
}

@test "sidebar - the arranger leaves the sidebar pane out on a tmux without list filters" {
  # Arrange
  local pane
  pane=$(marked_pane gone)
  tmux split-window -d -t test:0
  without_list_filters
  answers ''

  # Act
  tool arrange swap

  # Assert
  run grep -c 'sleep' "${BATS_TEST_TMPDIR}/fzf.input"
  [[ "${output}" == "0" ]]
  run grep -c . "${BATS_TEST_TMPDIR}/fzf.input"
  [[ "${output}" == "3" ]]
}

@test "sidebar - its program reads every key from a pipe and closes on q" {
  # Arrange
  local client pane keys
  client=$(first_client)
  pane=$(marked_pane "${client}")
  keys=$'j\e[Bk\e[Ahhhhllw\n\r\fxq'
  answers ''

  # Act
  TMUX_PANE="${pane}" tool sidebar run "${client}" <<<"${keys}"

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"- 0 editor *"* ]]
  wait_for sidebars_are 0
}

@test "sidebar - its program filters on slash and ends when its input ends" {
  # Arrange
  local client keys=/
  client=$(first_client)
  answers ''

  # Act
  tool sidebar run "${client}" < <(printf '%s' "${keys}")

  # Assert
  [[ "${status}" -eq 0 ]]
  run grep -c 'editor' "${BATS_TEST_TMPDIR}/fzf.input"
  [[ "${output}" == "1" ]]
}

@test "sidebar - its program reads keys on a terminal" {
  # Arrange
  local client
  client=$(first_client)

  # Act
  typed sidebar run "${client}" <<<"q"

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"- 1 logs"* ]]
}

@test "sidebar - h on a pane row folds the window that holds it" {
  # Arrange
  local client
  client=$(first_client)

  # Act
  typed sidebar run "${client}" <<<"jjhq"

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"+ 0 main"* ]]
}

@test "sidebar - follow with no sidebar left removes its hooks" {
  # Arrange
  tmux set-hook -g "client-session-changed[7309]" "display-message stale"

  # Act
  tool sidebar follow

  # Assert
  [[ "${status}" -eq 0 ]]
  run tmux show-hooks -g client-session-changed
  [[ "${output}" != *"[7309]"* ]]
}

@test "sidebar - a width that is not a number falls back to the presets and doctor names it" {
  # Arrange
  local client
  client=$(first_client)
  tmux set-option -g @fzf_revamped_sidebar_widths "wide 50x"
  tool sidebar open "${client}"
  wait_for sidebar_is '#{pane_width}' 30

  # Act
  tool doctor

  # Assert
  [[ "${output}" =~ settings\ +warn\ +"unknown values: sidebar_widths=wide" ]]
}

@test "sidebar - a client that is not attached is refused" {
  # Arrange
  local client=nobody

  # Act
  tool sidebar open "${client}"

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "fzf-revamped: no client given. run 'fzf-revamped help' for usage." ]]
}

@test "sidebar - with no client attached it stops with a usage error" {
  # Arrange
  command tmux -S "${HOST}" kill-server
  wait_for sh -c "[ -z \"\$(tmux -S '${TMUX_SOCKET}' list-clients)\" ]"

  # Act
  tool sidebar toggle

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "fzf-revamped: no client given. run 'fzf-revamped help' for usage." ]]
}

@test "sidebar - an unknown action is a usage error" {
  # Arrange
  local action=sideways

  # Act
  tool sidebar "${action}"

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "fzf-revamped: unknown sidebar action 'sideways'. run 'fzf-revamped help' for usage." ]]
}
