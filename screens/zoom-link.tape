Source common.tape
Output scratch.gif
Hide
Type "tmux -L revamped-screens attach -t demo"
Enter
Sleep 2s
Type "tmux rename-window shell; tmux split-window -d; tmux new-session -d -s api -n server; clear"
Enter
Sleep 1500ms
Show
Sleep 800ms
Hide
Ctrl+]
Type@5ms "prefix O, demo:0.1, Enter"
Enter
Show
Ctrl+B
Type@1ms "O"
Sleep 2s
Type "demo:0.1"
Sleep 800ms
Enter
Sleep 1500ms
Screenshot zoomed.png
Sleep 800ms
Hide
Ctrl+]
Type@5ms "prefix I, server, Enter"
Enter
Show
Ctrl+B
Type@1ms "I"
Sleep 2s
Type "server"
Sleep 800ms
Enter
Sleep 1500ms
Screenshot linked.png
Sleep 800ms
