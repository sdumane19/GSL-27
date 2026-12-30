# GSL 27 — Multiplayer Lobby Integration Plan

## Current code wiring
The repository has separate foundations for:
- ENet session hosting and joining (`GSLNetworkSession`)
- Server-owned player roster (`GSLLobbyManager`)
- Team-aware player ownership (`GSLPlayerOwnershipManager`)
- Host-authoritative match snapshots (`GSLMatchReplication`)
- Validated movement and action intents (`GSLNetworkInputBridge`)

These systems are not yet connected to the generated match scene. The current match scene starts immediately and uses the offline input controller, so it must not be presented as a completed online lobby.

## Required scene lifecycle

1. Build the pitch, ball, goal sensors, match manager and deterministic squads on every peer.
2. Create one session, lobby, ownership manager, replication node and network input bridge at identical scene paths on every peer.
3. Keep the match clock stopped while an online lobby is waiting. Preserve immediate start only for offline mode.
4. Host creates the ENet server and registers peer 1's display name and team.
5. Clients join the host, then submit their profile after the connection is confirmed.
6. Host starts only when at least two roster entries exist.
7. Before enabling network input, all peers must have the same squad node names and the same ownership mapping. The start handshake must acknowledge ownership application on each client; do not assume reliable RPC ordering across different nodes.
8. In online mode, disable the offline `MatchInputController` so both input systems cannot process the same key press.
9. The host alone advances match simulation and sends snapshots. Clients send validated input intents and render received snapshots.
10. Disconnects remove the peer from the lobby and clear or reassign its player ownership safely.

## UI requirements
- Display name field and team selector.
- Host session and join session controls.
- Address field for joining and a visible connection status.
- Live roster with each player's team.
- Host-only Start Match control, disabled until the roster has at least two connected players.
- Clear errors for invalid address, connection failure, host disconnect and session close.

## Validation checklist
- Run two local game instances and host/join successfully.
- Confirm roster updates on both instances after join and disconnect.
- Confirm host cannot start with fewer than two players.
- Confirm both peers receive identical ownership assignments before kickoff.
- Confirm each peer controls only its assigned footballer.
- Confirm clients cannot directly change authoritative transforms or score.
- Confirm offline keyboard controls and match start still work.
- Run Godot parser and runtime tests; record actual results before calling the feature playable.

## Known limitation
The current codebase has not yet been validated in the Godot runtime. This document is an integration plan, not evidence that online play is complete.
