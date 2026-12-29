# Match Input Controller

`scripts/match_input_controller.gd` adds the first keyboard action bridge for the match prototype.

## Keyboard actions
- **WASD / arrow keys:** movement (uses the existing movement actions in the project).
- **Q:** switch control to the nearest teammate near the ball.
- **E:** attempt a short forward pass to a nearby teammate.
- **Space:** attempt a shot toward the opponent's goal.

## Scene wiring
Add a Node using this script to the match scene. Assign:
- `squad_spawner_path` to the MatchSquadSpawner node.
- `ball_controller_path` to the BallController node.
- `opponent_goal_position` to the centre of the opponent goal in world coordinates.

The squad spawner must have created both teams before the input controller reads its active player. The BallController must have a valid ball reference. The ball should have collision and physics configured separately.

## Current limitations
This is an early keyboard prototype. Passing selects a nearby forward teammate rather than using a tactical pass system. Switching selects the nearest teammate to the ball. There is no through-ball, lob, cross, tackle, skill move, controller support, mobile touch HUD, or goalkeeper-specific control yet. The script has been committed but has not been run in Godot; verify input bindings, NodePaths, and ball references in the editor before calling it playable.
