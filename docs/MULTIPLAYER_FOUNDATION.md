# GSL 27 multiplayer foundation

Multiplayer is a core planned feature of GSL 27, developed alongside the single-player match foundation.

## Current foundation
- `GSLNetworkSession` wraps Godot's ENet multiplayer peer.
- Supports hosting a session, joining a host by address, closing a session, and connection/player status signals.
- Defaults to a small session size suitable for early testing.

## Required next stages
1. Build a lobby with player names, team selection, ready state and host controls.
2. Give each connected player a stable network identity and assign one controlled footballer.
3. Add server-authoritative match simulation: the host validates match actions and owns the official clock, score, ball state and results.
4. Replicate player movement and ball state with appropriate interpolation and authority checks.
5. Handle disconnects, reconnect policy, match completion and anti-cheat validation.
6. Test LAN sessions first, then evaluate online hosting, latency and platform networking requirements.

## Important boundaries
This is connection scaffolding only. It does not yet spawn network players, synchronize the ball, replicate match state, provide matchmaking, or guarantee internet connectivity. The host/client flow has not yet been run in Godot. Do not describe multiplayer as playable until those systems are integrated and tested.
