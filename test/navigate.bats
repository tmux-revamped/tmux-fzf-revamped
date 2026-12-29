#!/usr/bin/env bats

# shellcheck source=test/pickers_helpers.bash
source "${BATS_TEST_DIRNAME:-.}/pickers_helpers.bash"

bats_require_minimum_version 1.5.0

zoom_state() {
  tmux display-message -p -t test:0 '#{window_zoomed_flag} #{pane_index}'
}

zoom_is() {
  local now
  now=$(zoom_state)
  [[ "${now}" == "$1" ]]
}

spaced_session() {
  mkdir -p "${BATS_TEST_TMPDIR}/home/src"
  FOLDER_HOME=$(cd "${BATS_TEST_TMPDIR}/home" && pwd -P)
  tmux new-session -d -s "my work" -n feature/login -c "${FOLDER_HOME}/src" "exec /bin/sleep 300"
  tmux select-pane -t "my work:0.0" -T build
}

@test "pane - a row shows the session, window, pane, command, title and folder of a spaced session" {
  # Arrange
  local pick
  spaced_session
  pick=$(line "my work:0.0" "my work")
  answers "${pick}"

  # Act
  HOME="${FOLDER_HOME}" tool pane

  # Assert
  wait_for client_on '#{session_name}' "my work"
  run grep -F "my work:0.0" "${BATS_TEST_TMPDIR}/fzf.input"
  [[ "${output}" == $'my work:0.0\tmy work:0 feature/login  .0  sleep  build  ~/src' ]]
}

@test "zoom - pressing its key switches to the picked pane and zooms it" {
  # Arrange
  local pick
  tmux split-window -d -t test:0
  pick=$(line test:0.1 "test:0.1")
  bound_on zoom_key O
  answers "${pick}"

  # Act
  command tmux -S "${HOST}" send-keys -t host C-b O

  # Assert
  wait_for zoom_is "1 1"
}

@test "zoom - a window zoomed on another pane ends zoomed on the picked one" {
  # Arrange
  local pick
  tmux split-window -d -t test:0
  tmux resize-pane -Z -t test:0.0
  pick=$(line test:0.1 "test:0.1")
  answers "${pick}"

  # Act
  tool pane zoom

  # Assert
  run zoom_state
  [[ "${output}" == "1 1" ]]
}

@test "zoom - a pane already zoomed stays zoomed" {
  # Arrange
  local pick
  tmux split-window -d -t test:0
  tmux resize-pane -Z -t test:0.0
  pick=$(line test:0.0 "test:0.0")
  answers "${pick}"

  # Act
  tool pane zoom

  # Assert
  run zoom_state
  [[ "${output}" == "1 0" ]]
}

@test "link - pressing its key links the picked window into the session under the popup" {
  # Arrange
  local pick
  pick=$(line other:0 "other:0  main")
  bound_on link_key I
  answers "${pick}"

  # Act
  command tmux -S "${HOST}" send-keys -t host C-b I

  # Assert
  wait_for windows_are "editor logs main"
  run window_names other
  [[ "${output}" == "main" ]]
}

@test "link - the command links the picked window into the current session" {
  # Arrange
  local pick
  pick=$(line other:0 "other:0  main")
  answers "${pick}"

  # Act
  tool window link

  # Assert
  [[ "${status}" -eq 0 ]]
  run window_names test
  [[ "${output}" == "editor logs main" ]]
}

@test "link - a window already in the session is not linked again, and a message says so" {
  # Arrange
  local pick
  pick=$(line test:1 "test:1  logs")
  answers "${pick}"

  # Act
  tool window link

  # Assert
  [[ "${status}" -eq 0 ]]
  wait_for said "fzf-revamped: window test:1 is already in this session"
  run window_names test
  [[ "${output}" == "editor logs" ]]
}
