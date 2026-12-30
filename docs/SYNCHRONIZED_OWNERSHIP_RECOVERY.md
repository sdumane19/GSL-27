# GSL 27 synchronized ownership recovery

## Disconnect behavior
When a peer disconnects during an online match, the host removes that peer's player assignment and creates a new ownership revision. The host sends the revised ownership dictionary to every remaining connected peer using the reliable ownership RPC.

Each remaining client applies the snapshot and acknowledges its revision. The host emits `ownership_ready` after all currently connected peers acknowledge. The network input bridge listens for the ownership change on the host and reconfigures which footballers accept network input; unowned players return to role-aware AI.

## Reconnect scope
This pass synchronizes the ownership map after a disconnect. It does not support a client rejoining an already-running match and reclaiming its previous footballer. Mid-match rejoin requires a separate admission and ownership-recovery flow.

## Validation
No Godot parser or multi-instance runtime test was performed. Test with at least three peers: disconnect one client, verify the remaining clients receive the revised ownership map, and confirm the disconnected player's footballer returns to AI control.
