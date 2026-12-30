# GSL 27 host-authoritative match controls and disconnect cleanup

## Added in this pass
- The ownership manager now subscribes to peer-disconnect events.
- When a peer disconnects, its pending ownership acknowledgement is removed and its ownership assignment is erased. Remaining clients are notified of the revised ownership map.
- Lobby manager now broadcasts host-authoritative match controls: pause, resume, and reset.
- In an online match, only the host processes P/R keyboard commands. Clients ignore local pause/reset input and apply the reliable control broadcast from the host.
- Offline pause and reset remain local.

## Limits and next validation
- No Godot parser, runtime, or multiplayer test was run.
- Disconnected players are not automatically reassigned to an AI or another participant. The current ownership cleanup prevents stale control ownership but leaves that player's footballer without a human owner.
- The match clock and score are still replicated through the existing snapshot mechanism; this is not a complete authoritative simulation of all match events.
- Pause/reset broadcasts and disconnect-during-handshake behavior require two-instance testing.
- Network recovery, reconnection, host migration, relay matchmaking, and rematch/lobby return remain future work.
