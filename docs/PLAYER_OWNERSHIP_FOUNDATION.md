# GSL 27 — Player ownership foundation

## What this pass adds
- A host-authoritative ownership registry maps each connected peer ID to one unique footballer node name.
- The host builds assignments from the lobby roster after squads have spawned.
- Team selection is balanced between the two starter teams where possible.
- Clients receive the same ownership map through a reliable authority RPC.
- The local owned-player lookup is available through `get_local_owned_player()`.

## Scene setup
1. Add a `Node` named `PlayerOwnershipManager` to the online match scene.
2. Attach `scripts/player_ownership_manager.gd`.
3. After both squads are spawned and the lobby roster is ready, call:
   `$PlayerOwnershipManager.assign_match_owners($LobbyManager.get_roster())`
   on the host.
4. Read the local player's assignment with `get_local_owned_player()`.

## Important limitation
This is deliberately an ownership registry, not yet network-controlled gameplay. It keeps direct local input disabled so clients do not fight the host's authoritative simulation. The next pass must add validated input intents (movement, sprint, pass, shoot) sent to the host, then have the host apply them to the assigned footballer. Prediction/reconciliation, late joining, disconnect reassignment, and real network testing are still outstanding.
