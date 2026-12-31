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
6. Incoming player and ball transforms are stored in a small client-side snapshot buffer. Clients render behind the latest received state and interpolate between surrounding snapshots; the buffer is capped to prevent unbounded growth.
7. The interpolation delay adapts to measured snapshot arrival intervals and jitter, within configured bounds. Client authority setup is retried after lobby connection because the multiplayer peer is created after the match scene loads.

## Important limitations
This is an initial snapshot transport, not complete multiplayer gameplay. Prediction/reconciliation, robust clock synchronization between host and client, full disconnect recovery and internet relay/matchmaking remain to be implemented. The late-join baseline is only a reliable snapshot transfer and does not restore ownership or input authority. The fixed-delay buffer is a first jitter-tolerance step, not a guarantee against packet loss or severe latency spikes. RPC node paths and scene setup must match on all peers. It has not yet been run in Godot or tested over a network.


## Interpolation safeguards

- Render time is clamped to the oldest or newest buffered sample when it falls outside the available range; the client does not interpolate across the entire buffer in that case.
- Player nodes are cached by stable node name and refreshed if a cached node is no longer valid, avoiding a full scene-group scan for every player on every render frame.
- Player and ball rotations use quaternion spherical interpolation to avoid Euler-angle wraparound artifacts.
- These are code-level safeguards; Godot parser/runtime and two-device network tests are still required.


## Reliable initial state for late joiners

- When a peer connects while the host match is already running or finished, the host sends one reliable initial state packet after the connection callback.
- The packet seeds the client interpolation buffer and applies the current player and ball transforms, score, clock, and match flags before the client continues with the regular unreliable-ordered snapshots.
- The client acknowledges the baseline reliably; the host reports the peer as synchronized through `initial_state_sync_changed`.
- The acknowledgement includes a per-attempt token; the host ignores acknowledgements with a stale or mismatched token.
- If no acknowledgement arrives, the host retries the reliable baseline every 1.5 seconds, up to four total sends. A final failure is exposed through `initial_state_sync_failed`; a later reconnect/new peer connection can start a fresh attempt.
- This is a baseline-state transfer, not full reconnect support. It assumes the joining peer already has the matching match scene and the same named footballer nodes. It does not yet restore lobby identity, ownership, input authority, or a player who reconnects under a new peer ID.

## Snapshot health monitoring

- Clients monitor the age of the most recently received host snapshot.
- If no update arrives for two seconds, the match HUD displays a network-delay warning.
- When snapshots resume, the HUD reports that the connection has recovered.
- This is a visibility and diagnostics safeguard, not automatic reconnection or state reconciliation. A real reconnect flow still needs peer re-authentication, ownership reassignment, and a fresh authoritative state handshake.
