# Content pipeline

All curriculum content shipped in `assets/content/*.json` is generated and
validated here. Nothing in the app depends on these scripts at runtime.

Requirements: Python 3.10+, `pip install chess`, and a Stockfish binary on your
`PATH` (or set `STOCKFISH=/path/to/stockfish`).

| File | Purpose |
| --- | --- |
| `openings_a.py`, `openings_b.py` | Opening Academy courses (history, ideas, move-by-move reasons, plans, mistakes, games, quizzes) |
| `gambits.py` | Gambit Academy courses (concept, benefits, risks, traps, counter-play) |
| `lessons.py` | Interactive lessons: basics, checkmates, tactics, endgames, strategy |
| `masters.py` | Annotated master games |
| `academy.py` | Beginner → Intermediate → Advanced roadmap |
| `validate.py` | Checks every opening line, trap and famous game is legal and evaluates final positions |
| `validate_lessons.py` | Engine-checks every "find the move" exercise and records accepted alternatives |
| `miner.py`, `miner2.py` | Generates puzzles from Stockfish self-play and tags themes (fork, pin, skewer, decoy, …) |
| `build.py` | Writes the JSON assets; `--puzzles` re-verifies every puzzle at depth 18 |

```bash
python3 validate.py
python3 validate_lessons.py      # writes _lessons_checked.json
python3 miner2.py 1 m1.json 200  # optional: mine new puzzles (slow)
python3 build.py --puzzles
cd ../.. && dart run tool/contenttest.dart   # re-validates with the app's own chess core
```
