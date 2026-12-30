# GSL 27 startup and ownership acknowledgement pass

## Changes
- Removed automatic match start from matchday scene initialization.
- Added a Play Offline button to the lobby overlay.
- Offline Play closes any active network session, enables the offline keyboard controller, starts the match, and closes the lobby overlay.
- Host match start is now split into a request and a later broadcast.
- The host assigns player ownership and waits for each connected client to apply the assignment map and acknowledge its revision.
- Only after all connected peers acknowledge does the host broadcast match start.
- Clients receive the start broadcast after acknowledging ownership, then start their local match manager.
- Fixed the ownership-ready signal connection to occur after the ownership manager is instantiated.

## Remaining risks
- No Godot runtime or two-instance multiplayer test has been performed.
- Host/client scene startup still assumes identical deterministic scene trees and squad spawn order.
- Disconnect during an ownership handshake removes that peer from the pending acknowledgement set; this needs testing.
- Match pause/reset input remains local and must be restricted to host authority for online sessions.
- ENet remains direct-IP only; no relay, matchmaking, NAT traversal, or server discovery.
- The network match still needs authoritative rule validation, late-join policy, reconnection, and rematch flow.
