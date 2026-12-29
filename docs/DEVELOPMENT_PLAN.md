# GSL 27 development and delivery plan

## Delivery rule
Do not ask the player to download every development snapshot. Keep development on GitHub and publish a single release ZIP only after the release candidate has been opened and tested.

## Current hardware target
- Development machine: Intel Mac with 4 GB RAM.
- Renderer: Godot Compatibility.
- Prioritize stable frame rate, low memory use, small textures and simple collision geometry.
- High-end visual fidelity is not a realistic target for this machine; improve presentation within the hardware budget.

## Build sequence
1. Project architecture, team data and match clock.
2. Full 11-a-side match scene, player movement and opponent/team AI.
3. Ball control, passing, shooting, goals, throw-ins, corners and match rules.
4. Match presentation: broadcast camera, scoreboard, pause and result screens.
5. Menus, team selection, squad management and local save data.
6. Career progression, contracts, transfers and loans.
7. League and cup competition framework, tournament records and awards.
8. Performance pass, regression testing and PC release candidate.
9. Android and iOS export setup and device testing.

## Asset and rights policy
Use original or properly licensed player models, club marks, league branding, audio and stadium assets. Do not use real-player likenesses or protected club assets in a public release without the required permissions.

## Release checklist
- Project imports in the target Godot version without parse errors.
- Main scene launches from a clean project import.
- A complete match can start, play, score, end and show a result.
- Core input works with keyboard and touch where supported.
- Save/load survives an application restart.
- No known blocking errors in the output log.
- Release ZIP is generated from the verified release tag, not a development snapshot.
