import os
"""Builds assets/content/*.json for ChessVerse and validates everything."""
import sys, json, glob, random, collections
import chess, chess.engine
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from openings_a import OPENINGS_A
from openings_b import OPENINGS_B
from gambits import GAMBITS
from masters import MASTERS
from academy import ACADEMY

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'content') + os.sep

def line(sans):
    b = chess.Board(); san, uci = [], []
    for s in sans.split():
        m = b.parse_san(s); san.append(b.san(m)); uci.append(m.uci()); b.push(m)
    return san, uci, b.fen()

# ── Openings ──
openings = []
for o in OPENINGS_A + OPENINGS_B + GAMBITS:
    d = dict(o)
    d['san'], d['uci'], d['finalFen'] = line(o['moves'])
    del d['moves']
    assert len(d['why']) == len(d['san']), o['id']
    traps = []
    for t in o.get('traps', []):
        s, u, f = line(t['moves'])
        traps.append({'name': t['name'], 'san': s, 'uci': u, 'description': t['description'], 'finalFen': f})
    d['traps'] = traps
    games = []
    for g in o.get('famousGames', []):
        g = dict(g)
        if g.get('pgn'):
            g['san'] = line(g.pop('pgn'))[0]
        games.append(g)
    d['famousGames'] = games
    openings.append(d)
json.dump(openings, open(OUT + 'openings.json', 'w'), ensure_ascii=False)
print('openings', len(openings))

# ── Masters ──
masters = []
for m in MASTERS:
    d = dict(m); d['san'] = line(m['moves'])[0]; del d['moves']
    masters.append(d)
json.dump(masters, open(OUT + 'masters.json', 'w'), ensure_ascii=False)

# ── Lessons (already engine-validated) ──
lessons = json.load(open('_lessons_checked.json'))
json.dump(lessons, open(OUT + 'lessons.json', 'w'), ensure_ascii=False)
print('lessons', len(lessons))

# ── Academy refs check ──
ids = {'lesson': {l['id'] for l in lessons}, 'opening': {o['id'] for o in openings}, 'gambit': {o['id'] for o in openings},
       'master': {m['id'] for m in masters}}
for p in ACADEMY:
    for u in p['units']:
        for n in u['nodes']:
            t, v = n['ref'].split(':')
            if t in ids: assert v in ids[t], n['ref']
json.dump(ACADEMY, open(OUT + 'academy.json', 'w'), ensure_ascii=False)
print('academy ok')

# ── Puzzles ──
if '--puzzles' in sys.argv:
    eng = chess.engine.SimpleEngine.popen_uci(os.environ.get('STOCKFISH', 'stockfish')); eng.configure({'Threads': 2})
    raw = []
    for f in sorted(glob.glob(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'm*.json'))):
        try: raw += json.load(open(f))
        except Exception: pass
    random.seed(42); random.shuffle(raw)
    CAP = {'tactic': 80, 'endgame': 50, 'mate1': 60, 'mate2': 60}
    seen, out, cnt = set(), [], collections.Counter()
    for p in raw:
        cat = p['category']
        if cnt[cat] >= CAP.get(cat, 40): continue
        b = chess.Board(p['fen'])
        key = b.board_fen()
        if key in seen: continue
        sol = p['solution']
        if cat == 'clearance' and (len(sol) < 3 or sol[2][:2] == sol[0][2:4]):
            continue  # the same piece moving again is not a clearance
        ok = True; bb = b.copy()
        for u in sol:
            m = chess.Move.from_uci(u)
            if m not in bb.legal_moves: ok = False; break
            bb.push(m)
        if not ok: continue
        # deep verification of the first move's uniqueness
        info = eng.analyse(b, chess.engine.Limit(depth=18), multipv=2)
        s1 = info[0]['score'].pov(b.turn); best = info[0]['pv'][0].uci()
        if best != sol[0]:
            # mate puzzles: accept if solution is also mate
            if not (cat in ('mate1', 'backRank') and bb.is_checkmate()): continue
        if len(info) > 1:
            s2 = info[1]['score'].pov(b.turn)
            if cat in ('mate1', 'mate2', 'backRank'):
                if s1.mate() is None: continue
                if cat == 'mate2' and s1.mate() != 2: continue
            else:
                v1, v2 = s1.score(mate_score=5000), s2.score(mate_score=5000)
                if v1 - v2 < 200 or v1 < 150: continue
        if cat in ('mate1', 'backRank') and not bb.is_checkmate(): continue
        if cat == 'mate2' and not bb.is_checkmate(): continue
        seen.add(key); cnt[cat] += 1
        out.append({'id': f'{cat}_{cnt[cat]:03d}', 'category': cat, 'fen': p['fen'], 'solution': sol, 'rating': int(p['rating'])})
    eng.quit()
    json.dump(out, open(OUT + 'puzzles.json', 'w'))
    print('puzzles', len(out), dict(cnt))
