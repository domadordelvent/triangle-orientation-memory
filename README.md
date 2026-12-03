# Triangle Orientation Memory

A visual memory game built with **Godot 4.7.2** and **GDScript**. Remember a sequence of triangle orientations, then reproduce it in order. Each triangle has the same color, size, and shape; only its rotation changes.

The game shares the visual identity of Triangle Sequence and Memory Squares, with a clean slate palette, rounded controls, and programmatically drawn gold triangles.

## Screenshots

![Triangle Orientation Memory gameplay showing the six orientation choices during recall](screenshots/gameplay.png)

*The running game's recall phase: select the orientations in the order they appeared.*

## Video demonstration

[Watch Triangle Orientation Memory on YouTube](https://youtu.be/27cqveu-54E)

## How to play

1. Press **Start Game** once.
2. Watch the **3–2–1 countdown**, then memorize the triangles shown one at a time in the same central position.
3. Reproduce the sequence using the six orientation buttons. Selections are disabled during the countdown and presentation.
4. After success or failure, feedback appears for **1.5 seconds**, followed automatically by the next round's countdown.
5. Continue for unlimited rounds, or choose **Restart Game** to reset the session. **Finish Game / Save Score** ends the session and offers leaderboard submission when eligible.

The six orientations are **0°, 45°, 90°, 135°, 180°, and 225°**, measured clockwise from upward. Every round generates a fresh random sequence; repeated orientations are allowed. There are no arithmetic tasks.

Use the mouse, **keys 1–6** in reading order, or **Tab + Enter**. **Mute/Unmute** controls all feedback sounds.

## Features and difficulty

- Start with a sequence of **two orientations**.
- Earn **10 points** for each successful round.
- After **three consecutive successes**, increase the sequence length by one and reset the success counter.
- A failure resets only the success counter, preserving accumulated points and difficulty.
- Automatic rounds with cancellation guards against duplicate transitions and input outside recall.
- Distinct success/failure messages, visual selection feedback, and synthesized interaction sounds.
- Local **top-three leaderboard** with player names, preserved between launches.
- Resizable interface with vertical scrolling on smaller windows.
- One main scene, separate game-state logic, and no external assets, plugins, or audio libraries.

Triangles rotate around their exact geometric centroid. The isosceles shape makes all six orientations distinguishable. The orientation catalog is centralized for future expansion.

## Requirements

- **Godot 4.7.2**, standard edition with GDScript support.
- A graphics environment supporting Godot's **Compatibility renderer**.
- Git to clone the repository, or download the ZIP from GitHub.

No .NET SDK or additional dependencies are required. Desktop import, gameplay tests, and screenshot capture were verified with Godot 4.7.2. Web export has not yet been tested.

## Installation and running

```sh
git clone https://github.com/domadordelvent/triangle-orientation-memory.git
cd triangle-orientation-memory
```

In the Godot Project Manager, choose **Import**, select `project.godot`, and open the project. Press **F5** to play.

If Godot is available as `godot` on your PATH:

```sh
# Play directly
godot --path .

# Open the editor
godot --path . --editor
```

Use the path to your Godot executable if it has a different name on your system.

## High scores

Choose **Finish Game / Save Score** or **Restart Game** to submit a qualifying positive score. Enter a name and choose **Save Score**, or select **Skip** to continue without saving. Blank names become `Player`; names are limited to 24 characters. Equal scores retain their submission order; a tie with third place does not replace an entry on a full board.

Scores are stored in this project's `user://high_scores.cfg`. In Godot, choose **Project → Open User Data Folder** to locate it. A save failure leaves the dialog open for retry. Submit your score before closing the application; closing does not automatically save the current session.

## Verification

Run from the repository root:

```sh
godot --headless --path . --editor --quit
godot --headless --path . --script tests/game.gd
```

The automated suite covers countdowns, presentation and recall, blocked input, correct and incorrect answers, repeated orientations, scoring, difficulty progression, automatic rounds, duplicate-input protection, restart cancellation, mute controls, triangle geometry, leaderboard ranking and persistence, and layouts at **360×480**, **720×900**, and **1200×800**. Tests use separate score files and leave player scores untouched.

Capture the real recall interface after its countdown and presentation with a graphical Godot session:

```sh
godot --path . --script tests/preview.gd
```

This updates `screenshots/gameplay.png`. Headless audio tests verify playback state; audible quality requires listening on the target device.

## Project structure

| File | Purpose |
| --- | --- |
| `project.godot`, `main.tscn` | Project configuration and main scene |
| `main.gd` | Interface, presentation, automatic transitions, score submission |
| `game_state.gd` | Sequence generation, recall validation, scoring, difficulty |
| `triangle.gd` | Programmatic triangle drawing and rotation |
| `visuals.gd` | Shared visual theme |
| `feedback_audio.gd` | Synthesized sounds and mute state |
| `high_scores.gd` | Leaderboard ranking and local persistence |
| `tests/` | Automated checks and gameplay screenshot capture |

## Odoo Integration

Play inside [Cognitive Games for Odoo 18 Community](https://github.com/domadordelvent/odoo-cognitive-games) from **Cognitive Games → Play**. Completed sessions sync to the signed-in account and appear in **Results** and **Statistics**.

![Game running inside Cognitive Games Play](screenshots/odoo/play.png)

*Play shows the original game running inside Odoo 18 Community.*

![Odoo Results showing fictional game sessions](screenshots/odoo/results.png)

*Results lists fictional sessions and the metrics recorded by the game.*

![Odoo Statistics showing score and average accuracy over time](screenshots/odoo/statistics.png)

*Statistics shows the native charts for score and average accuracy side by side.*

## License

Released under the [MIT License](LICENSE). Copyright © 2026 Jordi Prim.
