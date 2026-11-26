import os
import sys, json, chess, chess.engine
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from openings_a import OPENINGS_A
from openings_b import OPENINGS_B
from gambits import GAMBITS

eng = chess.engine.SimpleEngine.popen_uci(os.environ.get('STOCKFISH', 'stockfish'))
eng.configure({"Threads": 1})

def play(sans, label):
    b = chess.Board()
    ucis = []
    for i, s in enumerate(sans.split()):
        try:
            m = b.parse_san(s)
        except Exception as e:
            raise SystemExit(f"[{label}] illegal move #{i+1} {s} in position {b.fen()} :: {e}")
        ucis.append(m.uci()); b.push(m)
    return b, ucis

def ev(b, depth=16):
    i = eng.analyse(b, chess.engine.Limit(depth=depth))
    return i["score"].white().score(mate_score=10000)

errs = 0
for o in OPENINGS_A + OPENINGS_B + GAMBITS:
    n = len(o["moves"].split())
    if n != len(o["why"]):
        print(f"[{o['id']}] moves {n} vs why {len(o['why'])}"); errs += 1
    b, _ = play(o["moves"], o["id"])
    e = ev(b)
    flag = "" if abs(e) < 150 or o["kind"] == "gambit" else "  <-- unbalanced"
    print(f"{o['id']:20s} end eval {e:+5d}{flag}")
    for t in o.get("traps", []):
        tb, _ = play(t["moves"], o["id"] + ":" + t["name"])
        te = ev(tb)
        print(f"   trap {t['name'][:40]:40s} eval {te:+6d} mate={tb.is_checkmate()}")
    for g in o.get("famousGames", []):
        if g.get("pgn"):
            gb, _ = play(g["pgn"], o["id"] + ":game")
            print(f"   game {g['white']} mate={gb.is_checkmate()}")
print("errors", errs)
eng.quit()
