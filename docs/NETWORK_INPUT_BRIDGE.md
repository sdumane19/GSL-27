# GSL 27 — Network input bridge foundation

## Added
- Clients send bounded movement vectors to the host at a configurable update rate.
- The host checks the sender's assigned footballer before applying movement.
- Sprint is processed by the host.
- Pass and shoot requests are checked against ownership and ball-control distance on the host.
- Clients do not send transforms or directly apply ball impulses.

## Scene setup
1. Add a Node named NetworkInputBridge to the online match scene.
2. Attach scripts/network_input_bridge.gd.
3. Assign ownership_manager_path and ball_controller_path in the Inspector.
4. Ensure ownership assignments, both squads, and the ball controller exist before input starts.
5. Keep the bridge at the same scene node path on host and clients for RPC routing.

## Current limitations
This is an early input foundation, not verified online gameplay. It needs Godot parser/runtime checks and a real two-device test. Player switching is not network-enabled yet. Input rate limiting, latency compensation, prediction/reconciliation, late join, disconnect reassignment, secure match hosting, and robust action validation remain future work. The host must remain the only authority that simulates player and ball physics.
