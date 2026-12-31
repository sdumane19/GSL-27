# GSL 27 synchronized ownership recovery

## Disconnect behavior
When a peer disconnects during an online match, the host removes that peer's player assignment and creates a new ownership revision. The host sends the revised ownership dictionary to every remaining connected peer using the reliable ownership RPC.

Each remaining client applies the snapshot and acknowledges its revision. The host accepts an acknowledgement only from a peer currently awaiting that exact revision, preventing an unrelated or stale acknowledgement from completing the barrier. The host emits `ownership_ready` after all currently connected peers acknowledge. The ownership manager immediately clears the released footballer's network movement vector and sprint flag, disables remote input, and leaves user control off. The network input bridge then reconfigures which footballers accept network input; unowned players return to role-aware AI.

## Reconnect scope
This pass synchronizes the ownership map after a disconnect. It does not support a client rejoining an already-running match and reclaiming its previous footballer. Mid-match rejoin requires a separate admission and ownership-recovery flow.

## Validation
No Godot parser or multi-instance runtime test was performed. Test with at least three peers: disconnect one client, verify the remaining clients receive the revised ownership map, and confirm the disconnected player's footballer returns to AI control.


## Ownership acknowledgement timeout
The host now tracks how long it waits for the current ownership revision to be acknowledged. If one or more connected peers do not acknowledge within eight seconds, the pending barrier is cleared and `ownership_sync_timed_out` reports the peer IDs that did not respond. The match HUD displays a synchronization timeout warning. The host does not silently treat those peers as synchronized and does not start the match from this timeout path; the lobby/session flow must decide whether to remove or retry those peers.

## Validation
This timeout path has not been run in Godot or tested with multiple devices.