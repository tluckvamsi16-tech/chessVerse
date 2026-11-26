# ChessVerse ♞

**Play chess. Understand chess. Master chess.**
A free, fully offline Flutter app for Android and iOS that combines a strong
local chess engine with a Duolingo-style curriculum that teaches *why* moves
are played — not just which moves to memorise.

- 100% free and open source — no accounts, ads, cloud services or paid APIs
- Works completely offline — Stockfish runs on the device, data lives in Hive
- Material 3, dark mode by default, glassmorphism, smooth animations

---

## Features

| Area | What's inside |
| --- | --- |
| **Play vs Computer** | Local Stockfish, 6 levels (Beginner 800 → Grandmaster 2850) with a humanised move picker, coach mode (hint, best move, threat detection, undo), live eval bar, draw offers, resign, PGN export, rematch, post-game analysis |
| **Play with a Friend** | Pass-and-play on one phone: Blitz / Rapid / Classical / Custom / no clock, increments, pause, "pass the phone" screen, three board layouts (rotate each turn, face-to-face, fixed), take-backs, draws, match history |
| **Practice Positions** | ~400 engine-verified puzzles: mate in 1, mate in 2, back-rank mates, tactics, forks, pins, skewers, discovered attacks, decoys, clearance, zwischenzug, endgames — with puzzle rating, hints and solutions |
| **Opening Academy** | 18 openings (Ruy Lopez, Italian, Scotch, Vienna, London, Queen's Gambit, King's Gambit, English, Catalan, Sicilian, Caro-Kann, French, Scandinavian, Pirc, King's Indian, Nimzo-Indian, Dutch, Modern). Each: history, main ideas, the reason for every move, strategic goals, structures, plans, common mistakes, famous games, practice board, AI practice, quiz |
| **Gambit Academy** | King's, Queen's, Evans, Danish, Vienna, Smith-Morra, Benko, Budapest, Blackmar-Diemer, Englund — concept, benefits, risks, traps (replayable), counter-strategies, interactive lessons, quizzes, AI practice |
| **Lessons** | Tactics (forks, pins, skewers, discovered & double attacks, deflection, decoy, attraction, clearance, zwischenzug, back rank), endgames (king & pawn, opposition, Lucena/Philidor, queen, bishop, knight, mating patterns), basics, checkmate patterns and strategy |
| **Interactive teaching** | Every lesson mixes boards, explanations, "Find the best move", "Why was this move played?", quizzes, practice puzzles and mistake explanations — with hearts, XP, perfect-lesson bonuses and streaks |
| **Academy roadmap** | Beginner → Intermediate → Advanced paths with progressively unlocking nodes (lessons, openings, gambits, drills, boss games, master games) |
| **Analysis** | Accuracy per side, brilliant / best / excellent / good / book / inaccuracy / mistake / blunder classification, missed opportunities, eval graph, best-move arrows, move comments, improvement suggestions linked to lessons, "train your mistakes" mode, free analysis board with multi-PV lines and FEN/PGN import |
| **Profile** | Local Elo with history, puzzle rating, games/wins/losses/draws, learning progress per area, completed lessons, streaks, 18 achievements (First Win, Tactical Genius, Gambit Master, Opening Scholar, Endgame Expert, 7/30-day streaks, 100 wins, 1000 puzzles…) |
| **Settings** | 8 board themes, 5 piece sets, light/dark/system, glass effects toggle, coordinates, legal-move dots, animation speed, haptics, sounds, auto-queen, analysis depth, reset |

## Getting started

Prerequisites: Flutter **3.29 or newer** (Dart 3.7+), Android Studio with the
Android NDK (the Stockfish plugin compiles native code), and Xcode for iOS.

```bash
cd chessverse
./tool/setup.sh          # macOS/Linux  (Windows: powershell tool/setup.ps1)
flutter run
```

`tool/setup.sh` runs `flutter create` to generate the `android/` and `ios/`
folders (it never overwrites existing files), fetches packages, creates the
launcher icons and sets the display name to *ChessVerse*. If you prefer to do it
by hand:

```bash
flutter create --platforms=android,ios --org com.chessverse --project-name chessverse .
flutter pub get
dart run flutter_launcher_icons
```

Release builds:

```bash
flutter build apk --release          # or: flutter build appbundle
flutter build ipa                    # iOS (requires signing in Xcode)
```

> iOS needs a deployment target of 13.0+ (the setup script patches the Podfile).
> The first Android build takes a few minutes while Stockfish is compiled by the NDK.

## Architecture

Clean architecture, feature-first, Riverpod for app-wide state, Hive for storage.

```
lib/
├── main.dart / app.dart          bootstrap: Hive + bundled content → ProviderScope
├── core/
│   ├── chess/                    pure-Dart chess core (move gen, SAN/FEN/PGN, game state)
│   ├── engine/                   ChessEngine interface, Stockfish (FFI) + Dart fallback,
│   │                             UCI parsing, EngineService (bot moves, hints, threats)
│   ├── analysis/                 win%, accuracy, move classification, report builder
│   ├── storage/                  Hive boxes (JSON documents)
│   ├── theme/                    Material 3 themes, board themes, piece sets
│   └── widgets/                  glass UI kit, interactive chessboard, game widgets
└── features/
    ├── home/                     6-tab shell, onboarding, achievement toasts
    ├── play/                     vs computer, pass & play, clocks, match history
    ├── practice/                 puzzle solver + training sessions
    ├── learn/                    content models/repository, lesson player, academies
    ├── academy/                  roadmap and unlock logic
    ├── analyze/                  game review, analysis board
    ├── profile/                  profile, ratings, achievements
    └── settings/                 preferences
```

Each feature is split into `domain/` (models), `data/` (repositories),
`application/` (controllers and use-cases) and `presentation/` (screens).
Short-lived sessions (a game, a puzzle, an analysis run) are `ChangeNotifier`
controllers owned by their screen; long-lived state (settings, profile, saved
games, engine, content) is provided through Riverpod.

### Engine

`EngineService` tries the bundled **Stockfish** (via the `stockfish` FFI
plugin) on Android and iOS. If it is unavailable — for example on an
unsupported emulator or desktop — the app transparently falls back to the
built-in **ChessVerse Engine**, an alpha-beta searcher written in Dart, so every
feature keeps working offline. Bot strength combines Stockfish's *Skill Level*,
search depth, multi-PV candidates and a softmax "humaniser" with an
occasional-blunder rate for the lower levels.

### Content

The curriculum lives in `assets/content/*.json` (openings, lessons, puzzles,
academy, master games). It is generated by the Python pipeline in
`tool/content_pipeline/`, which checks every line, trap and exercise with
`python-chess` and Stockfish. Puzzles were mined from Stockfish self-play and
re-verified at depth 18 for a unique solution. To add an opening, add an entry
to `openings_a.py` and run `build.py` — no app code changes needed.

## Testing

```bash
flutter test                      # unit + widget tests
dart run tool/selftest.dart       # perft + 25k plies of SAN/FEN vs python-chess
dart run tool/contenttest.dart    # validates every bundled lesson/puzzle with the app's chess core
dart run tool/analysistest.dart   # runs the analysis builder on a Stockfish-evaluated game
```

## Licence

ChessVerse is released under the **GNU GPL v3** (see `LICENSE`), as required by
Stockfish.

Third-party assets: Stockfish (GPLv3) · piece sets from the Lichess project
contributors — *cburnett* and *merida* (GPLv2+), *chessnut* (Apache 2.0),
*fantasy* and *spatial* (MIT) · Poppins font (SIL Open Font License, see
`assets/fonts/OFL.txt`).
