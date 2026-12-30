# GSL 27 Multiplayer Lobby UI

## Added
`scripts/multiplayer_lobby_ui.gd` provides a reusable CanvasLayer lobby overlay.

## Required scene setup
1. Add a `GSLNetworkSession` node.
2. Add a `GSLLobbyManager` node.
3. Add a `GSLMultiplayerLobbyUI` node.
4. Set the UI's `session_path` and `lobby_path` exports to the two nodes.
5. Keep all three nodes at matching paths in every peer's scene tree so their multiplayer RPC paths remain consistent.

## Current UI behavior
- Host starts an ENet server on UDP port 27015 and registers the host profile.
- Join connects to the entered address on UDP port 27015. The profile is submitted only after the connection callback.
- Team choice is limited to PTA_CITY and CAPE_HARBOR.
- The roster is populated from the lobby manager's server-authoritative roster.
- The host start button remains disabled until the local roster contains at least two players.

## Important limitations
This is a reusable lobby UI script, not yet a fully wired multiplayer scene. The current matchday scene still starts its match automatically and does not instantiate the network nodes, ownership manager, replication node, or network input bridge. The lobby's match-start signal is not yet connected to matchday scene loading/startup. Direct ENet hosting also requires reachable network routing; this does not add matchmaking, relay servers, or NAT traversal.

## Next integration work
- Add the session, lobby, ownership, replication and input-bridge nodes to a shared scene coordinator.
- Make online matches wait for the host's start request.
- Synchronize player ownership before enabling online controls.
- Disable offline input and local pause/reset authority during online play.
- Test two running Godot instances, then record actual results. No Godot runtime test is claimed by this commit.
