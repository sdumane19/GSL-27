# Multiplayer scene wiring pass

## Implemented
The generated matchday scene now creates these network nodes at the same root level:
- NetworkSession
- LobbyManager
- PlayerOwnershipManager
- MatchReplication
- NetworkInputBridge
- MultiplayerLobbyUI

The UI paths are assigned to the session and lobby nodes. Replication points to the scene Ball and MatchManager. The input bridge points to PlayerOwnershipManager and BallController.

The lobby match-start signal is connected to the matchday scene. The host assigns player ownership from the server roster, and the offline MatchInputController is disabled for all peers entering the online match. Both host and connected clients respond to the match-start signal by starting their local match manager. The lobby overlay is removed when the match begins.

## Important testing and correctness limitations
This integration is an initial wiring pass, not a verified multiplayer release. No Godot parser, runtime, or two-instance network test has been run.

The current scene still starts the match automatically when it loads, before the player chooses Host or Join. This needs a proper front-end state flow so online sessions do not begin with an already-running match.

The ownership RPC and match-start RPC are sent by different nodes. Reliable delivery does not by itself guarantee ordering across those different RPC paths. A robust production flow still needs an ownership-ready acknowledgement/barrier before clients enable their network input. Until that is implemented and tested, do not treat simultaneous multiplayer startup as guaranteed.

The lobby UI currently exposes direct-IP ENet on UDP 27015 only. There is no matchmaking, relay, NAT traversal, or server discovery. Host and clients need reachable network paths.

The host is authoritative for player movement and match snapshots, but match rules, goal validation, disconnect recovery, late join, and full online pause/reset authority still need work. The host/client start callback does not yet implement a full rematch or lobby return flow.
