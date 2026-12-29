#!/usr/bin/env bats

# shellcheck source=test/pickers_helpers.bash
source "${BATS_TEST_DIRNAME:-.}/pickers_helpers.bash"

bats_require_minimum_version 1.5.0

@test "entrypoint - loading binds only the palette on prefix M-f" {
  # Arrange
  local key=M-f

  # Act
  load_plugin "${ROOT}"

  # Assert
  run tmux list-keys -T prefix
  run grep -c 'fzf-revamped' <<<"${output}"
  [[ "${output}" == "1" ]]
  run key_binding prefix "${key}"
  [[ "${output}" == *"display-popup -E"*"' palette"* ]]
}

@test "entrypoint - git tracks the entry point and the tool as executable" {
  # Arrange
  local entry=fzf-revamped.tmux tool=bin/fzf-revamped

  # Act
  run git -C "${ROOT}" ls-files --stage -- "${entry}" "${tool}"

  # Assert
  [[ "${lines[0]}" == 100755\ * ]]
  [[ "${lines[1]}" == 100755\ * ]]
}

@test "entrypoint - a checkout path with a space, a quote and a hash still runs from a binding" {
  # Arrange
  local copy="${BATS_TEST_TMPDIR}/it's #1 dir" command
  mkdir -p "${copy}"
  cp -Rf "${ROOT}/bin" "${ROOT}/lib" "${ROOT}/fzf-revamped.tmux" "${copy}/"
  command=$(TMUX="${TMUX_SOCKET},1,0" FZF_REVAMPED_LAST_KEY=L sh "${copy}/bin/fzf-revamped" list)
  command=$(sed -n 's/^bind-key L run-shell //p' <<<"${command}")

  # Act
  run tmux run-shell "${command% last} version"

  # Assert
  [[ "${output}" == "fzf-revamped "* ]]
}

@test "session - switch moves the client to the picked session" {
  # Arrange
  local pick
  pick=$(line other "other  (1 windows)")
  answers "${pick}"

  # Act
  tool session switch

  # Assert
  wait_for client_on '#{session_name}' other
  run cat "${BATS_TEST_TMPDIR}/fzf.args"
  [[ "${output}" == "--no-sort --reverse --height=100% --no-preview --delimiter "$'\t'" --with-nth 2" ]]
  run cut -f1 "${BATS_TEST_TMPDIR}/fzf.input"
  [[ "${output}" == $'other\ntest' ]]
}

@test "window - switch selects the picked window in its session" {
  # Arrange
  local pick
  pick=$(line test:1 "test:1  logs")
  answers "${pick}"

  # Act
  tool window

  # Assert
  wait_for client_on '#{window_name}' logs
}

@test "pane - switch selects the picked pane" {
  # Arrange
  local pane pick
  tmux split-window -d -t test:0
  pane=$(tmux display-message -p -t test:0.1 '#{pane_id}')
  pick=$(line test:0.1 "test:0.1  sh")
  answers "${pick}"

  # Act
  tool pane switch

  # Assert
  run tmux display-message -p -t test:0 '#{pane_id}'
  [[ "${output}" == "${pane}" ]]
}

@test "session - kill removes the picked session, window and pane alike" {
  # Arrange
  local session window pane
  tmux split-window -d -t test:0
  session=$(line other "other")
  window=$(line test:1 "test:1  logs")
  pane=$(line test:0.1 "test:0.1  sh")
  answers "${session}" -- "${window}" -- "${pane}"

  # Act
  tool session kill
  tool window kill
  tool pane kill

  # Assert
  run tmux has-session -t other
  [[ "${status}" -ne 0 ]]
  run window_names test
  [[ "${output}" == "editor" ]]
  run tmux list-panes -t test:0
  [[ "${#lines[@]}" -eq 1 ]]
}

@test "session - an empty list, an empty pick or a bad mode does nothing harmful" {
  # Arrange
  answers ''

  # Act
  tool nonsense switch

  # Assert
  [[ "${status}" -eq 1 ]]
  tool session switch
  [[ "${status}" -eq 0 ]]
  run tmux list-sessions
  [[ "${#lines[@]}" -eq 2 ]]
}

@test "session - the switch picker shows a preview when it is on" {
  # Arrange
  local pick
  pick=$(line other "other")
  tmux set-option -g @fzf_revamped_preview on
  answers "${pick}"

  # Act
  tool session switch

  # Assert
  run cat "${BATS_TEST_TMPDIR}/fzf.args"
  [[ "${output}" == *"--preview '${ROOT}/bin/fzf-revamped' preview {1} --preview-window=down:40%" ]]
}

@test "session - the list follows the last attach when mru is on" {
  # Arrange
  tmux set-option -g @fzf_revamped_mru on
  answers ''

  # Act
  tool session switch

  # Assert
  run cut -f1 "${BATS_TEST_TMPDIR}/fzf.input"
  [[ "${lines[0]}" == "test" ]]
  [[ "${lines[1]}" == "other" ]]
}

@test "preview - prints the target pane, and nothing without a target" {
  # Arrange
  tmux send-keys -t test:0 'echo preview-marker' Enter
  wait_for tmux_shows test:0 preview-marker

  # Act
  tool preview test:0

  # Assert
  [[ "${output}" == *"preview-marker"* ]]
  tool preview
  [[ -z "${output}" ]]
}

@test "tree - a pane pick selects the pane, a session pick switches to it" {
  # Arrange
  local pane session
  tmux split-window -d -t test:0
  pane=$(line test:0.1 "test:0.1  sh")
  session=$(line other "other")
  answers "${pane}" -- "${session}"

  # Act
  tool tree

  # Assert
  run tmux display-message -p -t test:0 '#{pane_index}'
  [[ "${output}" == "1" ]]
  tool tree
  wait_for client_on '#{session_name}' other
}

@test "create - a match switches, a miss creates a session named from the query" {
  # Arrange
  local match
  match=$(line other "other")
  answers 'oth' "${match}" -- '/srv/my.app'

  # Act
  tool create

  # Assert
  wait_for client_on '#{session_name}' other
  tool create
  run tmux has-session -t my_app
  [[ "${status}" -eq 0 ]]
}

@test "urls - open hands the URL to the opener, copy fills a tmux buffer" {
  # Arrange
  printf "#!/bin/sh\\nprintf \"%%s\\\\n\" \"\$1\" >\"%s\"\\n" "${BATS_TEST_TMPDIR}/opened" >"${BATS_TEST_TMPDIR}/stubs/xdg-open"
  chmod +x "${BATS_TEST_TMPDIR}/stubs/xdg-open"
  tmux send-keys -t test:0 'echo see https://github.com/tmux-revamped/tmux-fzf-revamped.' Enter
  wait_for tmux_shows test:0 'see https://github.com/tmux-revamped/tmux-fzf-revamped.'
  answers 'https://github.com/tmux-revamped/tmux-fzf-revamped' -- 'https://github.com/tmux-revamped/tmux-fzf-revamped'

  # Act
  tool urls open

  # Assert
  run cat "${BATS_TEST_TMPDIR}/opened"
  [[ "${output}" == "https://github.com/tmux-revamped/tmux-fzf-revamped" ]]
  tool urls copy
  run tmux show-buffer
  [[ "${output}" == "https://github.com/tmux-revamped/tmux-fzf-revamped" ]]
}

@test "palette - the picked command runs" {
  # Arrange
  local pick
  pick=$(line new-window "new-window  open a window")
  answers "${pick}"

  # Act
  tool palette

  # Assert
  run tmux list-windows -t test
  [[ "${#lines[@]}" -eq 3 ]]
}

@test "cheatsheet - every key binding is listed" {
  # Arrange
  answers ''

  # Act
  tool cheatsheet

  # Assert
  [[ "${status}" -eq 0 ]]
  run grep -c 'bind-key' "${BATS_TEST_TMPDIR}/fzf.input"
  [[ "${output}" -gt 50 ]]
}

@test "cheatsheet - the picked binding's command runs" {
  # Arrange
  local keys pick
  tmux bind-key -T prefix F9 new-window -d -n fromsheet
  keys=$(tmux list-keys -T prefix)
  pick=$(grep fromsheet <<<"${keys}")
  answers "${pick}"

  # Act
  tool cheatsheet

  # Assert
  [[ "${status}" -eq 0 ]]
  run window_names test
  [[ "${output}" == "editor logs fromsheet" ]]
}

@test "cheatsheet - a repeating binding with a quoted argument runs whole" {
  # Arrange
  local keys pick
  tmux bind-key -r -T prefix F8 rename-window -t test:1 "two words"
  keys=$(tmux list-keys -T prefix)
  pick=$(grep 'two words' <<<"${keys}")
  answers "${pick}"

  # Act
  tool cheatsheet

  # Assert
  [[ "${status}" -eq 0 ]]
  run window_names test
  [[ "${output}" == "editor two words" ]]
}

@test "process - the picked process gets the signal only after a yes" {
  # Arrange
  local pid
  sleep 300 >/dev/null 2>&1 3>&- &
  pid=$!
  SLEEPER="${pid}"
  answers "${pid} sleep" -- no -- "${pid} sleep" -- yes

  # Act
  tool process TERM

  # Assert
  kill -0 "${pid}"
  tool process sigterm
  wait_for sh -c "! kill -0 ${pid} 2>/dev/null"
}

@test "rename - the window is renamed through the prompt" {
  # Arrange
  local pick
  pick=$(line test:1 "test:1  logs")
  answers "${pick}"

  # Act
  typed rename window <<<"build"

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ "${output}" == *"New window name: "* ]]
  run window_names test
  [[ "${output}" == "editor build" ]]
}

@test "rename - a session is renamed through the prompt" {
  # Arrange
  local pick
  pick=$(line other "other")
  answers "${pick}"

  # Act
  typed rename session <<<"renamed"

  # Assert
  [[ "${output}" == *"New session name: "* ]]
  run tmux has-session -t renamed
  [[ "${status}" -eq 0 ]]
}

@test "multi-kill - every marked window goes after a yes, and nothing after a no" {
  # Arrange
  local marked
  tmux new-window -d -t test: -n extra
  marked=$(two_lines test:1 "test:1  logs" test:2 "test:2  extra")
  answers "${marked}" -- no -- "${marked}" -- yes

  # Act
  tool multi-kill window

  # Assert
  run window_names test
  [[ "${output}" == "editor logs extra" ]]
  tool multi-kill window
  run window_names test
  [[ "${output}" == "editor" ]]
}

@test "broadcast - the stored text is typed literally with Enter into each pane, then cleared" {
  # Arrange
  local marked
  tmux set-option -g @fzf_revamped_broadcast_text 'echo C-c'
  marked=$(two_lines test:0.0 "test:0.0  sh" other:0.0 "other:0.0  sh")
  answers "${marked}"

  # Act
  tool broadcast

  # Assert
  wait_for tmux_shows test:0 $'C-c\n'
  wait_for tmux_shows other:0 $'C-c\n'
  run tmux show-options -gqv @fzf_revamped_broadcast_text
  [[ -z "${output}" ]]
}

@test "broadcast - nothing is sent without text or without a pick" {
  # Arrange
  answers ''

  # Act
  tool broadcast

  # Assert
  [[ "${status}" -eq 0 ]]
  [[ ! -e "${BATS_TEST_TMPDIR}/fzf.args" ]]
  tool broadcast 'echo never'
  [[ "${status}" -eq 0 ]]
}

@test "zoxide - the picked folder opens as a session" {
  # Arrange
  local folder="${BATS_TEST_TMPDIR}/proj.x" real
  mkdir -p "${folder}"
  real=$(cd "${folder}" && pwd -P)
  printf '#!/bin/sh\nprintf "%%s\\n" "%s"\n' "${folder}" >"${BATS_TEST_TMPDIR}/stubs/zoxide"
  chmod +x "${BATS_TEST_TMPDIR}/stubs/zoxide"
  answers "${folder}"

  # Act
  tool zoxide

  # Assert
  wait_for session_at proj_x "${real}" "${folder}"
}

@test "zoxide - the session starts in a folder whose path holds a hash tmux reads as a format" {
  # Arrange
  local folder="${BATS_TEST_TMPDIR}/it's #S dir/projy" real
  mkdir -p "${folder}"
  real=$(cd "${folder}" && pwd -P)
  printf '%s\n' "${folder}" >"${BATS_TEST_TMPDIR}/zoxide.out"
  printf '#!/bin/sh\ncat "%s"\n' "${BATS_TEST_TMPDIR}/zoxide.out" >"${BATS_TEST_TMPDIR}/stubs/zoxide"
  chmod +x "${BATS_TEST_TMPDIR}/stubs/zoxide"
  answers "${folder}"

  # Act
  tool zoxide

  # Assert
  wait_for session_at projy "${real}" "${folder}"
}

@test "last - the client returns to the previous session" {
  # Arrange
  local client
  client=$(first_client)
  tmux switch-client -c "${client}" -t other
  wait_for client_on '#{session_name}' other

  # Act
  tool last

  # Assert
  wait_for client_on '#{session_name}' test
}

@test "move-window - the picked window moves to the typed session" {
  # Arrange
  local pick
  pick=$(line test:1 "test:1  logs")
  answers "${pick}"

  # Act
  typed move-window move <<<"other:"

  # Assert
  [[ "${output}" == *"Move to session: "* ]]
  run window_names other
  [[ "${output}" == "main logs" ]]
}

@test "move-window - the picked window links to the typed session" {
  # Arrange
  local pick
  pick=$(line test:0 "test:0  editor")
  answers "${pick}"

  # Act
  typed move-window link <<<"other:"

  # Assert
  [[ "${output}" == *"Link to session: "* ]]
  run window_names other
  [[ "${output}" == "main editor" ]]
}

@test "rename - an empty answer renames nothing" {
  # Arrange
  local pick
  pick=$(line test:1 "test:1  logs")
  answers "${pick}"

  # Act
  typed rename window <<<""

  # Assert
  [[ "${status}" -eq 0 ]]
  run window_names test
  [[ "${output}" == "editor logs" ]]
}

@test "rename - without a terminal it stops before picking" {
  # Arrange
  local pick
  pick=$(line test:1 "test:1  logs")
  answers "${pick}"

  # Act
  tool rename window </dev/null

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "fzf-revamped: no window name given. run 'fzf-revamped help' for usage." ]]
}

@test "move-window - without a terminal it stops before picking" {
  # Arrange
  local pick
  pick=$(line test:1 "test:1  logs")
  answers "${pick}"

  # Act
  tool move-window </dev/null

  # Assert
  [[ "${status}" -eq 1 ]]
  [[ "${output}" == "fzf-revamped: no session given. run 'fzf-revamped help' for usage." ]]
}

@test "entrypoint - a value of several lines in every option the loader reads keeps apply working" {
  # Arrange
  local loaded loaded_names several=$'/ 8%\n/System/Volumes/VM 3%\n/x 1%'
  loaded_names=$(sh -c '. "$1/lib/state.sh" && printf "%s\n" "${FZF_REVAMPED_SETTINGS}" | cut -f 1' sh "${ROOT}")
  while IFS= read -r loaded; do
    case "${loaded}" in
    '' | *key* | render) continue ;;
    *) tmux set-option -g "@fzf_revamped_${loaded}" "${several}" ;;
    esac
  done <<<"${loaded_names}"

  # Act
  tmux run-shell "'${ROOT}/fzf-revamped.tmux' >'${BATS_TEST_TMPDIR:?}/apply.out' 2>&1; echo \$? >'${BATS_TEST_TMPDIR}/apply.code'"

  # Assert
  run cat "${BATS_TEST_TMPDIR}/apply.code" "${BATS_TEST_TMPDIR}/apply.out"
  [[ "${output}" == "0" ]]
}

@test "entrypoint - a plan argument of several lines prints on one line and reaches tmux whole" {
  # Arrange
  local -a shell
  read -r -a shell <<<"${REVAMPED_TEST_SHELL:-sh}"
  local value=$'one\n"two" \\n' script="REVAMPED_LIB=\$1/lib; . \"\${REVAMPED_LIB}/fzf.sh\"; FZF_REVAMPED_PLAN=; fzf_revamped_emit set-option -g @several \"\$2\"; fzf_revamped_lines; fzf_revamped_json; fzf_revamped_send; FZF_REVAMPED_PLAN=; fzf_revamped_emit set-option -g @again \"\$2\"; fzf_revamped_apply_each"

  # Act
  TMUX="${TMUX_SOCKET},1,0" run "${shell[@]}" -c "${script}" sh "${ROOT}" "${value}"

  # Assert
  [[ "${lines[0]}" == 'set-option -g @several one\n"two" \\n' ]]
  [[ "${lines[1]}" == '{"bindings":[["set-option","-g","@several","one\n\"two\" \\n"]]}' ]]
  run tmux -u show-option -gqv @several
  [[ "${output}" == "${value}" ]]
  run tmux -u show-option -gqv @again
  [[ "${output}" == "${value}" ]]
}
