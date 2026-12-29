# Match Squad Spawner

The new `scripts/match_squad_spawner.gd` provides a reusable, lightweight squad builder.

## Current capabilities
- Reads the fictional starter teams from `TeamDatabase`.
- Reads the team's default formation from `FormationManager`.
- Creates up to eleven CharacterBody3D footballers per team.
- Applies each team's primary kit colour.
- Assigns the selected home-team player to keyboard control.
- Links each footballer to the ball through the exported NodePath.
- Provides helper methods to clear squads and retrieve players.

## Integration outline
1. Add a Node3D child to the match scene and attach `match_squad_spawner.gd`.
2. Create the ball first, then set the spawner's `ball_path` to the ball's node path.
3. Call `spawn_match("PTA_CITY", "CAPE_HARBOR")` after the ball and pitch exist.
4. Set the active camera to follow `get_user_player()`.
5. Connect match goals and match clock separately through MatchManager and GoalDetector.

## Important limitations
This is a foundation component, not a complete match implementation. It does not yet add goalkeeper-specific behaviour, passing/tackling decisions, referee logic, substitutions, animations, player models, kit textures, commentary, or match UI. The capsule visuals are temporary low-cost placeholders. The script has been committed but not run in the Godot editor or validated on device yet. Check the Godot Output panel for parser/runtime errors during integration.
