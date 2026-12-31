# GSL 27 host-disconnect fallback

## Client behavior
If the host disconnects during a match, the network session reports the loss and returns the multiplayer peer to offline mode. The match scene pauses the match, restores the local keyboard controller, selects a home-team footballer, and displays an on-screen message. The player can press P to continue the match offline.

If the host disconnects before a match starts, the scene displays a return-to-lobby message instead.

## Limitations
This is a graceful local fallback, not network reconnection. The client cannot rejoin the departed host's running match, recover authoritative match state, or resume online play. A new host/lobby session must be created separately. Match results after the fallback are local and are not synchronized or submitted to a server.

## Validation
No Godot parser or multi-instance runtime test was performed. Test both host loss during a match and host loss while the lobby is open.
