# Online match state replication foundation

`GSLMatchReplication` adds periodic host-to-client snapshots for the match.

## Snapshot contents
- Spawned footballer transforms and velocities, keyed by stable node name.
- Ball transform and linear/angular velocity.
- Match clock, score and running/finished flags.

## Scene setup
1. Add the same `GSLMatchReplication` node at the same scene path on host and clients.
2. Assign `ball_path` to the match ball and `match_manager_path` to the MatchManager.
3. Ensure the host spawns the same named footballers on every peer before snapshots are applied.
4. Keep match simulation and goal decisions on the host; clients should treat snapshots as display state.
5. On connected clients, the replication node disables footballer physics/AI, freezes local ball physics, disables the local match clock and turns off local goal-area monitoring. The host remains responsible for simulation and score decisions.

## Important limitations
This is an initial snapshot transport, not complete multiplayer gameplay. Late-join state transfer, prediction/reconciliation, a buffered interpolation timeline, disconnect recovery and internet relay/matchmaking remain to be implemented. RPC node paths and scene setup must match on all peers. It has not yet been run in Godot or tested over a network.
