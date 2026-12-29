#!/bin/sh

[ -n "${FZF_REVAMPED_STATE_LOADED:-}" ] && return 0
FZF_REVAMPED_STATE_LOADED=1

FZF_REVAMPED_SETTINGS='palette_key	M-f
session_key
window_key
pane_key
kill_key
tree_key
create_key
url_key
cheatsheet_key
process_key
rename_key
multikill_key
broadcast_key
zoxide_key
last_key
move_key
arrange_key
buffer_key
projects_key
zoom_key
link_key
sidebar_key	off
sidebar_widths	30 40 60
popup_width	60%
popup_height	50%
popup_border	rounded
preview
mru
projects	'
FZF_REVAMPED_PICK_NAMES='preview mru projects sidebar_widths'
FZF_REVAMPED_NAMES='palette_key session_key window_key pane_key kill_key tree_key create_key url_key cheatsheet_key process_key rename_key multikill_key broadcast_key zoxide_key last_key move_key arrange_key buffer_key projects_key zoom_key link_key sidebar_key sidebar_widths popup_width popup_height popup_border preview mru projects'
FZF_REVAMPED_S_palette_key='M-f'
FZF_REVAMPED_S_session_key=''
FZF_REVAMPED_S_window_key=''
FZF_REVAMPED_S_pane_key=''
FZF_REVAMPED_S_kill_key=''
FZF_REVAMPED_S_tree_key=''
FZF_REVAMPED_S_create_key=''
FZF_REVAMPED_S_url_key=''
FZF_REVAMPED_S_cheatsheet_key=''
FZF_REVAMPED_S_process_key=''
FZF_REVAMPED_S_rename_key=''
FZF_REVAMPED_S_multikill_key=''
FZF_REVAMPED_S_broadcast_key=''
FZF_REVAMPED_S_zoxide_key=''
FZF_REVAMPED_S_last_key=''
FZF_REVAMPED_S_move_key=''
FZF_REVAMPED_S_arrange_key=''
FZF_REVAMPED_S_buffer_key=''
FZF_REVAMPED_S_projects_key=''
FZF_REVAMPED_S_zoom_key=''
FZF_REVAMPED_S_link_key=''
FZF_REVAMPED_S_sidebar_key='off'
FZF_REVAMPED_S_sidebar_widths='30 40 60'
FZF_REVAMPED_S_popup_width='60%'
FZF_REVAMPED_S_popup_height='50%'
FZF_REVAMPED_S_popup_border='rounded'
FZF_REVAMPED_S_preview=''
FZF_REVAMPED_S_mru=''
FZF_REVAMPED_S_projects=''
FZF_REVAMPED_BROADCAST=@fzf_revamped_broadcast_text
FZF_REVAMPED_MIRRORED_SINCE=3.5
FZF_REVAMPED_RESIZE_STEPS='5 10 20'
FZF_REVAMPED_WIDTH_PRESETS='30 40 60'
FZF_REVAMPED_SIDEBAR_HOOK_INDEX=7309
FZF_REVAMPED_SIDEBAR_HOOKS='client-session-changed session-window-changed client-detached session-created session-closed session-renamed window-linked window-unlinked window-renamed after-split-window after-kill-pane after-resize-pane pane-exited'
FZF_REVAMPED_IS_SIDEBAR='#{!=:#{@fzf_revamped_sidebar_client},}'
FZF_REVAMPED_SIDEBAR_FLAG='#{?@fzf_revamped_sidebar_client,S,-}	'
FZF_REVAMPED_SIDEBAR_CLIENT=""
FZF_REVAMPED_SIDEBAR_ME=""
FZF_REVAMPED_SIDEBAR_FOLDED=" "
FZF_REVAMPED_SIDEBAR_CURSOR=""
FZF_REVAMPED_SIDEBAR_ROWS=""
FZF_REVAMPED_SIDEBAR_WIDE=""
FZF_REVAMPED_SIDEBAR_HIGH=""
FZF_REVAMPED_SIDEBAR_HERE=""
FZF_REVAMPED_CR=""
FZF_REVAMPED_REDRAW=""
FZF_REVAMPED_TAB='	'
FZF_REVAMPED_PLAN=""
FZF_REVAMPED_EMPTY="''"
FZF_REVAMPED_TMUX=""
FZF_REVAMPED_TOOL=""
FZF_REVAMPED_CARRIED=""
FZF_REVAMPED_TAKEN=""
FZF_REVAMPED_BORDER=""
FZF_REVAMPED_KINDS='preview	on 1 off 0
mru	on off
sidebar_widths	number 1'
