#!/usr/bin/env bats

# shellcheck source=test/helpers.bash
source "${BATS_TEST_DIRNAME:-.}/helpers.bash"

setup() {
  harness_setup
  for name in $(compgen -v FZF_REVAMPED_); do
    unset "${name}"
  done
}

option() {
  printf '%s' "$2" >"${REVAMPED_TEST_TMUX_DIR}/$(printf '%s' "g.-.@fzf_revamped_$1" | tr -c 'A-Za-z0-9_.-' '_')"
}

@test "pickers - the arrange, buffer and projects keys open their pickers" {
  # Arrange
  option arrange_key A
  option buffer_key B
  option projects_key J
  option palette_key off
  export REVAMPED_TEST_TMUX_VERSION=3.4

  # Act
  lib_run fzf 'fzf_revamped_plan; fzf_revamped_lines'

  # Assert
  [[ "${#lines[@]}" -eq 3 ]]
  [[ "${lines[0]}" == "bind-key A display-popup -E -b rounded -w 60% -h 50% "*"' arrange" ]]
  [[ "${lines[1]}" == "bind-key B display-popup -E -b rounded -w 60% -h 50% "*"' buffers paste" ]]
  [[ "${lines[2]}" == "bind-key J display-popup -E -b rounded -w 60% -h 50% "*"' projects" ]]
}

@test "pickers - a projects file given in the environment rides on every picker key" {
  # Arrange
  option projects_key J
  option palette_key off
  export FZF_REVAMPED_PROJECTS="/srv/my list"

  # Act
  lib_run fzf 'fzf_revamped_plan; fzf_revamped_lines'

  # Assert
  [[ "${lines[0]}" == *"' --projects '/srv/my list' projects" ]]
}

@test "pickers - a tmux before 3.5 is offered no mirrored layout" {
  # Arrange
  local script='FZF_REVAMPED_TMUX=3.4; fzf_revamped_arrange_layouts | cut -f1 | paste -sd " " -'

  # Act
  lib_run arrange "${script}"

  # Assert
  [[ "${output}" == "even-horizontal even-vertical main-horizontal main-vertical tiled" ]]
}

@test "pickers - arrange does nothing when tmux names no pane" {
  # Arrange
  local tmux_fail=1
  local tmux_log="${BATS_TEST_TMPDIR}/tmux.log"

  # Act
  REVAMPED_TEST_TMUX_FAIL="${tmux_fail}" REVAMPED_TEST_TMUX_LOG="${tmux_log}" lib_run arrange 'fzf_revamped_arrange join; printf "%s\n" done'

  # Assert
  [[ "${output}" == "done" ]]
  REVAMPED_TEST_TMUX_FAIL="${tmux_fail}" REVAMPED_TEST_TMUX_LOG="${tmux_log}" run grep -c -e join-pane -e list-panes "${tmux_log}"
  [[ "${output}" == "0" ]]
}

@test "pickers - a buffer is not pasted when tmux names no pane" {
  # Arrange
  local tmux_fail=1
  local tmux_log="${BATS_TEST_TMPDIR}/tmux.log"

  # Act
  REVAMPED_TEST_TMUX_FAIL="${tmux_fail}" REVAMPED_TEST_TMUX_LOG="${tmux_log}" lib_run pickers 'fzf_revamped_buffers_act paste note; printf "%s\n" done'

  # Assert
  [[ "${output}" == "done" ]]
  REVAMPED_TEST_TMUX_FAIL="${tmux_fail}" REVAMPED_TEST_TMUX_LOG="${tmux_log}" run grep -c paste-buffer "${tmux_log}"
  [[ "${output}" == "0" ]]
}

@test "pickers - a session is named after the last part of its folder, with dots, colons and spaces replaced" {
  # Arrange
  local script='printf "%s\n" "/home/user/my.project/" "a b:c" "/" "/srv/api//" | fzf_revamped_session_names | tr "\t\n" "|,"'

  # Act
  lib_run fzf "${script}"

  # Assert
  [[ "${output}" == "my_project|/home/user/my.project/,a_b_c|a b:c,/|/,api|/srv/api//," ]]
}

@test "pickers - the zoom and link keys open their pickers, and the sidebar key runs without a popup" {
  # Arrange
  option zoom_key O
  option link_key I
  option sidebar_key G
  option palette_key off
  export REVAMPED_TEST_TMUX_VERSION=3.4

  # Act
  lib_run fzf 'fzf_revamped_plan; fzf_revamped_lines'

  # Assert
  [[ "${#lines[@]}" -eq 3 ]]
  [[ "${lines[0]}" == "bind-key O display-popup -E -b rounded -w 60% -h 50% "*"' pane zoom" ]]
  [[ "${lines[1]}" == "bind-key I display-popup -E -b rounded -w 60% -h 50% "*"' window link" ]]
  [[ "${lines[2]}" == "bind-key G run-shell '"*"/bin/fzf-revamped' sidebar toggle '#{client_name}'" ]]
}

@test "pane - the home folder is written as a tilde and a neighbour of it is not" {
  # Arrange
  local script='HOME=/home/user; printf "a\ts\t0\tw\t0\tsh\t%s\tt\n" /home/user /home/user/src /home/username | fzf_revamped_pane_format | sed "s/.*  //" | tr "\n" " "'

  # Act
  lib_run fzf "${script}"

  # Assert
  [[ "${output}" == "~ ~/src /home/username " ]]
}

@test "pane - a title holding a tab stays in the shown column" {
  # Arrange
  local script='HOME=/; printf "a\ts\t0\tw\t0\tsh\t/srv\tone\ttwo\n" | fzf_revamped_pane_format'

  # Act
  lib_run fzf "${script}"

  # Assert
  [[ "${output}" == $'a\ts:0 w  .0  sh  one two  /srv' ]]
}

@test "link - nothing is linked when tmux names no session" {
  # Arrange
  local tmux_fail=1
  local tmux_log="${BATS_TEST_TMPDIR}/tmux.log"

  # Act
  REVAMPED_TEST_TMUX_FAIL="${tmux_fail}" REVAMPED_TEST_TMUX_LOG="${tmux_log}" lib_run fzf 'fzf_revamped_link other:0; printf "%s\n" done'

  # Assert
  [[ "${output}" == "done" ]]
  REVAMPED_TEST_TMUX_FAIL="${tmux_fail}" REVAMPED_TEST_TMUX_LOG="${tmux_log}" run grep -c link-window "${tmux_log}"
  [[ "${output}" == "0" ]]
}
