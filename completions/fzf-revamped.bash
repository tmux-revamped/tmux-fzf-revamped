# shellcheck shell=bash

_fzf_revamped_reply() {
  local words
  words=$(compgen "$@") || :
  IFS=$'\n' read -r -d '' -a COMPREPLY <<<"${words}" || :
}

_fzf_revamped() {
  local cur prev
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev="${COMP_WORDS[COMP_CWORD - 1]}"

  case "${prev}" in
  --theme)
    _fzf_revamped_reply -W "kodougu catppuccin-mocha catppuccin-latte dracula nord gruvbox tokyo-night mono" -- "${cur}" || :
    return
    ;;
  --popup-border)
    _fzf_revamped_reply -W "rounded single double heavy simple padded none" -- "${cur}" || :
    return
    ;;
  --preview)
    _fzf_revamped_reply -W "on off" -- "${cur}" || :
    return
    ;;
  --mru)
    _fzf_revamped_reply -W "on off" -- "${cur}" || :
    return
    ;;
  session)
    _fzf_revamped_reply -W "switch kill" -- "${cur}" || :
    return
    ;;
  window)
    _fzf_revamped_reply -W "switch kill link" -- "${cur}" || :
    return
    ;;
  pane)
    _fzf_revamped_reply -W "switch kill zoom" -- "${cur}" || :
    return
    ;;
  sidebar)
    _fzf_revamped_reply -W "toggle open close" -- "${cur}" || :
    return
    ;;
  urls)
    _fzf_revamped_reply -W "open copy" -- "${cur}" || :
    return
    ;;
  move-window)
    _fzf_revamped_reply -W "move link" -- "${cur}" || :
    return
    ;;
  arrange)
    _fzf_revamped_reply -W "join break swap layout resize" -- "${cur}" || :
    return
    ;;
  buffers)
    _fzf_revamped_reply -W "paste delete" -- "${cur}" || :
    return
    ;;
  --projects)
    _fzf_revamped_reply -f -- "${cur}" || :
    return
    ;;
  rename)
    _fzf_revamped_reply -W "session window" -- "${cur}" || :
    return
    ;;
  multi-kill)
    _fzf_revamped_reply -W "session window pane" -- "${cur}" || :
    return
    ;;
  --palette-key | --session-key | --window-key | --pane-key | --kill-key | --tree-key | --create-key | --url-key | --cheatsheet-key | --process-key | --rename-key | --multikill-key | --broadcast-key | --zoxide-key | --last-key | --move-key | --arrange-key | --buffer-key | --projects-key | --zoom-key | --link-key | --sidebar-key | --sidebar-widths | --popup-width | --popup-height)
    return
    ;;
  *) ;;
  esac

  _fzf_revamped_reply -W "apply list session window pane tree create urls palette cheatsheet process rename multi-kill broadcast zoxide last move-window arrange buffers projects preview sidebar doctor version help --json --theme --palette-key --session-key --window-key --pane-key --kill-key --tree-key --create-key --url-key --cheatsheet-key --process-key --rename-key --multikill-key --broadcast-key --zoxide-key --last-key --move-key --arrange-key --buffer-key --projects-key --zoom-key --link-key --sidebar-key --sidebar-widths --popup-width --popup-height --popup-border --preview --mru --projects" -- "${cur}" || :
}

complete -F _fzf_revamped fzf-revamped
