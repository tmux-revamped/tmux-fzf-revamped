Source common.tape
Output scratch.gif
Hide
Type "tmux -L revamped-screens attach -t demo"
Enter
Sleep 2s
Type "tmux rename-window shell; tmux new-window -d -n logs; tmux new-session -d -s api -n server; tmux select-window -t demo:0; clear"
Enter
Sleep 1500ms
Show
Sleep 800ms
Hide
Ctrl+]
Type@5ms "prefix G"
Enter
Show
Ctrl+B
Type@1ms "G"
Sleep 2s
Screenshot sidebar.png
Sleep 800ms
Hide
Ctrl+]
Type@5ms "prefix 1"
Enter
Show
Ctrl+B
Type@1ms "1"
Sleep 2s
Screenshot sidebar-follow.png
Sleep 800ms
Hide
Ctrl+]
Type@5ms "prefix Left"
Enter
Show
Ctrl+B
Left
Sleep 1s
Hide
Ctrl+]
Type@5ms "h"
Enter
Show
Type "h"
Sleep 1500ms
Screenshot sidebar-folded.png
Sleep 800ms
Hide
Ctrl+]
Type@5ms "l"
Enter
Show
Type "l"
Sleep 1s
Hide
Ctrl+]
Type@5ms "w"
Enter
Show
Type "w"
Sleep 1500ms
Hide
Ctrl+]
Type@5ms "k"
Enter
Show
Type "k"
Sleep 800ms
Hide
Ctrl+]
Type@5ms "Down"
Enter
Show
Down
Sleep 800ms
Hide
Ctrl+]
Type@5ms "/, server, Enter"
Enter
Show
Type "/"
Sleep 1500ms
Type "server"
Sleep 800ms
Enter
Sleep 2s
Hide
Ctrl+]
Type@5ms "prefix Left"
Enter
Show
Ctrl+B
Left
Sleep 1s
Hide
Ctrl+]
Type@5ms "k, Enter"
Enter
Show
Type "k"
Sleep 500ms
Enter
Sleep 2s
Hide
Ctrl+]
Type@5ms "prefix Left"
Enter
Show
Ctrl+B
Left
Sleep 1s
Hide
Ctrl+]
Type@5ms "q"
Enter
Show
Type "q"
Sleep 1500ms
