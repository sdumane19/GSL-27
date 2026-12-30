# GSL 27 AI takeover after a player disconnects

## Behavior
- The server removes a disconnected peer's ownership entry.
- Ownership changes trigger the network input bridge to rebuild its controlled-player flags.
- Players with no human owner have network input disabled, their movement vector cleared, sprint input cleared, and local user control disabled.
- Those unowned footballers therefore return to the existing role-aware AI movement path in `Footballer._physics_process()`.

## Scope
This is a basic AI takeover using the existing team-position AI, not a new tactical decision-making system. It does not reassign the disconnected player's footballer to another human, and no reconnect-to-same-player flow is implemented.

## Validation
No Godot parser or two-instance runtime test was performed in this pass. Test disconnecting a client during a live match and confirm its footballer resumes AI movement on the host and remote clients.
