# Matchday Integration Fix

The squad spawner previously passed its own ball NodePath directly to each spawned Footballer. Because each Footballer is nested under the SquadSpawner, that relative path did not resolve to the match root's Ball node. The spawner now assigns `../../Ball` to spawned players when a ball path is configured, allowing the basic role-aware AI to find and react to the ball.

This is a code-level path correction. It still requires a Godot editor/runtime test.
