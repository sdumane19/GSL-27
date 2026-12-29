# Multiplayer lobby foundation

`GSLLobbyManager` provides the first server-owned lobby roster for GSL 27.

## Setup
1. Add `network_session.gd` and `lobby_manager.gd` as nodes in the multiplayer scene.
2. Connect `GSLNetworkSession` status and connection signals to the lobby UI.
3. After hosting or joining, call `set_local_profile(display_name, team_id)`.
4. Render `get_roster()` when `roster_changed` fires.
5. The host calls `request_start_match()` after at least two players have joined.

## Included
- Player display names with a short length limit.
- Selection between the two current fictional starter teams.
- Server-owned peer roster and host-only match-start request.
- Roster refresh when players join or disconnect.

## Not included yet
This is not matchmaking, an internet relay, account authentication, anti-cheat, or a complete online match. The current starter team list is deliberately small. Test RPC authority and scene wiring in Godot before relying on it in a live session.
