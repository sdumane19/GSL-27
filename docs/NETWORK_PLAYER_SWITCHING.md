# GSL 27 — Multiplayer player switching

The network input bridge now accepts a switch-player request. The host identifies the requesting peer, looks up that peer's currently assigned footballer, selects the closest unassigned teammate within the configured switch radius of the ball, and updates the ownership registry. The ownership map is then broadcast reliably to clients.

## Important
- This is a first-pass automatic switch-to-nearest-teammate behavior.
- It is not yet tested in Godot or over a real network.
- The match scene must define the switch_player input action (the existing desktop input controller binds Q).
- Ownership changes should only be requested after squads and the ball exist.
- Disconnect recovery, reconnects, mobile controls, anti-cheat hardening, and latency handling remain outstanding.
