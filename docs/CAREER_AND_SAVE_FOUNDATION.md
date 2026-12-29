# Career and save foundation

Added on development/full-game-build:
- Career profile initialization with manager and club identity.
- League result tracking with points, wins, draws and losses.
- Week progression and 38-week season rollover.
- Transfer and loan transaction records with a simple club-budget check.
- Versioned local JSON save/load helper using Godot user:// storage.

Important limitations:
- These are logic foundations, not a finished career mode UI.
- Transfer acceptance, player registration, contract negotiation, loan return, promotion/relegation and world league scheduling still need integration and testing.
- Save/load must be connected to menus and tested in a running Godot build before release.
