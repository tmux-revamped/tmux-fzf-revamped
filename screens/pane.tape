Source common.tape
Output scratch.gif
Hide
Type "tmux -L revamped-screens attach -t demo"
Enter
Sleep 2s
Type "tmux rename-window shell; tmux new-session -d -s 'my work' -n feature/login -c /Users/Shared/demo/projects/api; tmux select-pane -t 'my work:0' -T build; clear"
Enter
Sleep 1500ms
Show
Sleep 800ms
Hide
Ctrl+]
Type@5ms "prefix E, login, Enter"
Enter
Show
Ctrl+B
Type@1ms "E"
Sleep 2s
Type "login"
Sleep 800ms
Screenshot pane-rows.png
Sleep 800ms
Enter
Sleep 1500ms
