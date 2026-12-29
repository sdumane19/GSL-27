# Role-aware team AI and goalkeeper positioning

This pass adds role-specific movement to the lightweight footballer foundation.

- Goalkeepers track the ball horizontally while staying near their starting goal position.
- Defenders shift toward play but retain most of their defensive-line position.
- Midfielders offer closer support when the ball enters their support range.
- Forwards hold their shape more often and move toward play only when it approaches.

The squad spawner copies each player's role from TeamDatabase into Footballer.player_role.

Limitations: this is a first-pass positioning model, not finished tactical AI. Goalkeeper dives, shot prediction, offside, marking, passing decisions and match-scene integration remain outstanding. It has not yet been tested in Godot.
