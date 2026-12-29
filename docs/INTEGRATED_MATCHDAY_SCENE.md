# Integrated Matchday Scene

The startup scene now launches `scripts/matchday_scene.gd`, which assembles a lightweight match environment and connects the existing match systems.

## Included in this integration pass
- Pitch geometry, field markings and basic goal frames.
- Ball rigid body and football group membership for goal detection.
- Two goal sensors with defending-team IDs.
- Two fictional 11-player squads created by MatchSquadSpawner.
- BallController, MatchManager, MatchdayController and MatchInputController wired by NodePaths.
- Follow camera and live score/clock HUD.
- Keyboard actions for movement, sprint, player switching, passing, shooting, pause and reset.

## Controls
- WASD / arrow keys: move
- Shift: sprint
- Q: switch to nearest teammate
- E: pass
- Space: shoot
- P: pause / resume
- R: reset and restart

## Important limitations
This is an integration scaffold using simple 3D geometry, not final player models, animations, broadcast presentation or realistic football physics. The existing goal sensor awards a goal when the ball enters the goal volume; goal-line crossing validation and match rules remain future work.

The scene and scripts have been committed to the development branch but have not been run in the Godot editor or runtime in this environment. Treat this as an untested integration pass until a Godot import and play test is completed. Multiplayer is not wired into this offline startup scene yet.
