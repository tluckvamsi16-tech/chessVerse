import os
import sys, json, chess, chess.engine
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lessons import LESSONS
eng = chess.engine.SimpleEngine.popen_uci(os.environ.get('STOCKFISH', 'stockfish'))

def score(info, pov):
    return info["score"].pov(pov).score(mate_score=100000)

bad = 0
for les in LESSONS:
    for i, st in enumerate(les["steps"]):
        tag = f"{les['id']}#{i}"
        if "fen" in st:
            try:
                b = chess.Board(st["fen"])
                assert b.is_valid(), b.status()
            except Exception as e:
                print(tag, "BAD FEN", st["fen"], e); bad += 1; continue
        if st["type"] == "demo":
            b = chess.Board(st["fen"])
            assert len(st["moves"]) == len(st["notes"]), tag + " notes mismatch"
            for m in st["moves"]:
                mv = chess.Move.from_uci(m)
                if mv not in b.legal_moves:
                    print(tag, "DEMO illegal", m, b.fen()); bad += 1; break
                b.push(mv)
        if st["type"] == "find" and st.get("engine", True) is False:
            b = chess.Board(st["fen"])
            for m in st["solution"]:
                mv = chess.Move.from_uci(m)
                if mv not in b.legal_moves: print(tag, "FIND illegal", m); bad += 1; break
                b.push(mv)
            st.pop("engine", None); st["accept"] = []
        elif st["type"] == "find":
            b = chess.Board(st["fen"]); pov = b.turn
            accept = []
            for k, m in enumerate(st["solution"]):
                mv = chess.Move.from_uci(m)
                if mv not in b.legal_moves:
                    print(tag, "FIND illegal", m, b.fen()); bad += 1; break
                if k % 2 == 0:
                    infos = eng.analyse(b, chess.engine.Limit(depth=20), multipv=5)
                    best = score(infos[0], pov)
                    mine = None
                    bb = b.copy(); bb.push(mv)
                    if bb.is_checkmate():
                        mine = 100000
                    else:
                        mine = score(eng.analyse(bb, chess.engine.Limit(depth=20)), pov)
                    alts = []
                    for inf in infos:
                        alt = inf["pv"][0]
                        s = score(inf, pov)
                        bb2 = b.copy(); bb2.push(alt)
                        if alt != mv and ((st.get("flex") and s >= 300 and s >= mine - max(80, abs(mine) * 0.15)) or (mine >= 99000 and bb2.is_checkmate())):
                            alts.append(alt.uci())
                    if mine < best - 120:
                        print(f"{tag} FIND move {k} {m} eval {mine} but best {infos[0]['pv'][0].uci()} {best}  fen {b.fen()}"); bad += 1
                    if k == 0:
                        accept = alts
                b.push(mv)
            else:
                if accept:
                    print(f"{tag} alternatives accepted: {accept}")
                st["accept"] = accept; st.pop("flex", None)
print("bad", bad)
json.dump(LESSONS, open('_lessons_checked.json', 'w'))
eng.quit()
