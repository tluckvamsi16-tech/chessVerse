import chess, chess.engine, random, json, sys, time
import os
SF=os.environ.get("STOCKFISH", "stockfish")
V={chess.PAWN:1,chess.KNIGHT:3,chess.BISHOP:3,chess.ROOK:5,chess.QUEEN:9,chess.KING:100}
seed=int(sys.argv[1]); out=sys.argv[2]; games=int(sys.argv[3])
random.seed(seed)
eng=chess.engine.SimpleEngine.popen_uci(SF); eng.configure({"Threads":1,"Hash":64})
def sc(info,turn):
    s=info["score"].pov(turn); return s
def fork(b,mv):
    b2=b.copy(); b2.push(mv); sq=mv.to_square; p=b2.piece_at(sq)
    if p is None: return False
    tg=[]
    for t in b2.attacks(sq):
        q=b2.piece_at(t)
        if q and q.color!=p.color:
            if q.piece_type==chess.KING or V[q.piece_type]>V[p.piece_type] or not b2.is_attacked_by(q.color,t): tg.append(q)
    return len(tg)>=2 and not b2.is_attacked_by(not p.color,sq) or (len(tg)>=2 and any(q.piece_type==chess.KING for q in tg) and p.piece_type==chess.KNIGHT)
def pin(b,mv):
    b2=b.copy(); b2.push(mv); them=b2.turn; sq=mv.to_square
    for s in chess.SQUARES:
        q=b2.piece_at(s)
        if q and q.color==them and q.piece_type not in (chess.KING,chess.PAWN) and b2.is_pinned(them,s) and not b.is_pinned(them,s):
            # pinner should be the moved piece
            k=b2.king(them)
            if s in chess.SquareSet(chess.between(sq,k)) : return True
    return False
def skewer(b,mv):
    b2=b.copy(); b2.push(mv); p=b2.piece_at(mv.to_square)
    if p is None or p.piece_type not in (chess.BISHOP,chess.ROOK,chess.QUEEN): return False
    if not b2.is_check(): return False
    k=b2.king(b2.turn)
    ray=chess.SquareSet(chess.ray(mv.to_square,k))
    for s in ray:
        if s==k or s==mv.to_square: continue
        if chess.square_distance(mv.to_square,s)>chess.square_distance(mv.to_square,k) and s in chess.SquareSet(chess.between(mv.to_square,s)) | chess.SquareSet([s]):
            q=b2.piece_at(s)
            if q:
                # first piece behind king along line
                btw=chess.SquareSet(chess.between(k,s))
                if not any(b2.piece_at(x) for x in btw) and q.color==b2.turn and V[q.piece_type]>=3: return True
                break
    return False
def discovered(b,mv):
    us=b.turn; b2=b.copy(); b2.push(mv)
    for s in chess.SQUARES:
        p=b2.piece_at(s)
        if p and p.color==us and s!=mv.to_square and p.piece_type in (chess.BISHOP,chess.ROOK,chess.QUEEN):
            new=b2.attacks(s)-b.attacks(s)
            for t in new:
                q=b2.piece_at(t)
                if q and q.color!=us and (q.piece_type==chess.KING or V[q.piece_type]>=5): return True
    return False
def sacrifice(b,pv):
    # first move lands on a square where opponent captures it next (PV), and piece value > captured
    if len(pv)<3: return None
    m0,m1=pv[0],pv[1]
    if m1.to_square!=m0.to_square: return None
    mover=b.piece_at(m0.from_square); taken=b.piece_at(m0.to_square)
    if V[mover.piece_type]<=(V[taken.piece_type] if taken else 0): return None
    b2=b.copy(); b2.push(m0); cap=b2.piece_at(m1.from_square)
    if cap.piece_type==chess.KING: return "attraction"
    # squares defended by capturing piece before
    duty=b2.attacks(m1.from_square)
    b3=b2.copy(); b3.push(m1)
    m2=pv[2]
    if m2.to_square in duty and m2.to_square!=m0.to_square: return "deflection"
    return "decoy"
def clearance(b,pv):
    if len(pv)<3: return False
    m0,m2=pv[0],pv[2]
    if m2.from_square==m0.from_square: return False
    line=chess.SquareSet(chess.between(m2.from_square,m2.to_square))|chess.SquareSet([m2.to_square])
    b2=b.copy(); b2.push(m0)
    return m0.from_square in line and (b2.is_check() or b.piece_at(m0.to_square) is not None or b2.is_attacked_by(not b.turn,m0.to_square))
def zwischen(b,pv):
    if len(pv)<3 or not b.move_stack: return False
    last=b.peek()
    if not b.is_capture(last) and b.piece_at(last.to_square) is None: return False
    sq=last.to_square
    recaps=[m for m in b.legal_moves if m.to_square==sq]
    if not recaps or pv[0].to_square==sq: return False
    b2=b.copy(); b2.push(pv[0])
    return b2.is_check() and pv[2].to_square==sq
def backrank(b,mv):
    b2=b.copy(); b2.push(mv)
    if not b2.is_checkmate(): return False
    k=b2.king(b2.turn); r=chess.square_rank(k)
    p=b2.piece_at(mv.to_square)
    return r in (0,7) and p.piece_type in (chess.ROOK,chess.QUEEN) and chess.square_rank(mv.to_square)==r
res=[]; seen=set()
def add(cat,b,pv,rating,extra=""):
    key=(cat,b.board_fen())
    if key in seen: return
    seen.add(key); res.append({"category":cat,"fen":b.fen(),"solution":[m.uci() for m in pv],"rating":rating,"theme":extra})
for g in range(games):
    b=chess.Board(); ply=0
    while not b.is_game_over() and ply<140:
        lim=chess.engine.Limit(depth=7)
        infos=eng.analyse(b,lim,multipv=4 if ply<14 else 2)
        best=infos[0]["score"].pov(b.turn).score(mate_score=10000)
        cands=[i["pv"][0] for i in infos if best-i["score"].pov(b.turn).score(mate_score=10000)<= (70 if ply<14 else 35)]
        if ply>=12 and random.random()<0.08:
            cands=[i["pv"][0] for i in infos]  # occasional inaccuracy to create tactics
        if ply>=16:
            a=eng.analyse(b,chess.engine.Limit(depth=13),multipv=2)
            s1=a[0]["score"].pov(b.turn); s2=a[1]["score"].pov(b.turn) if len(a)>1 else None
            pv=a[0].get("pv",[])
            m=s1.mate()
            if m==1:
                n=sum(1 for mv in b.legal_moves if (lambda bb:(bb.push(mv),bb.is_checkmate())[1])(b.copy()))
                if n==1:
                    add("backRank" if backrank(b,pv[0]) else "mate1",b,pv[:1],600+random.randint(0,300))
            elif m==2 and len(pv)>=3 and (s2 is None or not (s2.mate() and s2.mate()<=2)):
                add("mate2",b,pv[:3],1000+random.randint(0,400))
            elif m is None and s2 is not None and s2.mate() is None:
                v1=s1.score(); v2=s2.score()
                if v1>=220 and v1-v2>=230 and len(pv)>=2:
                    pre=eng.analyse(b,chess.engine.Limit(depth=8))  # nothing
                    mv=pv[0]; cat=None
                    sac=sacrifice(b,pv)
                    if zwischen(b,pv): cat="zwischenzug"
                    elif clearance(b,pv): cat="clearance"
                    elif sac: cat=sac
                    elif fork(b,mv): cat="fork"
                    elif skewer(b,mv): cat="skewer"
                    elif pin(b,mv): cat="pin"
                    elif discovered(b,mv): cat="discovered"
                    pc=chess.popcount(b.occupied)
                    if cat is None and pc<=10: cat="endgame"
                    if cat is None: cat="tactic"
                    L=min(len(pv),5) if cat in ('deflection','decoy','attraction','clearance','zwischenzug') else (3 if len(pv)>=3 else 1)
                    L=L if L%2==1 else L-1
                    add(cat,b,pv[:L],1100+min(800,max(0,(v1-v2)//3)),"")
        b.push(random.choice(cands)); ply+=1
    json.dump(res,open(out,"w"))
    print(g,len(res),flush=True)
eng.quit()
