# Interactive lessons: basics, checkmates, tactics, endgames, strategy.
# Step types: text, demo, find, quiz, puzzles
def T(title, body, fen=None, arrows=None, highlights=None):
    d = {"type": "text", "title": title, "body": body}
    if fen: d["fen"] = fen
    if arrows: d["arrows"] = arrows
    if highlights: d["highlights"] = highlights
    return d

def D(title, body, fen, moves, notes):
    return {"type": "demo", "title": title, "body": body, "fen": fen, "moves": moves, "notes": notes}

def F(title, prompt, fen, solution, hint, explanation, mistake="That move doesn't achieve the goal. Look for forcing moves first: checks, captures and threats."):
    return {"type": "find", "title": title, "prompt": prompt, "fen": fen, "solution": solution, "hint": hint, "explanation": explanation, "mistake": mistake}

def Q(question, options, answer, explanation, fen=None):
    d = {"type": "quiz", "question": question, "options": options, "answer": answer, "explanation": explanation}
    if fen: d["fen"] = fen
    return d

def P(title, category, count=3):
    return {"type": "puzzles", "title": title, "category": category, "count": count}

def L(id, category, title, subtitle, icon, level, steps, xp=30):
    return {"id": id, "category": category, "title": title, "subtitle": subtitle, "icon": icon, "level": level, "xp": xp, "steps": steps}

START = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"

LESSONS = [
# ───────────────────────────── BASICS ─────────────────────────────
L("rules_board", "basics", "The Board & the Pieces", "Ranks, files and how each piece moves", "grid", 1, [
  T("Welcome to the board", "A chessboard has 64 squares in 8 files (a–h) and 8 ranks (1–8). The bottom-right square is always light: 'light on the right'. White always moves first.", START),
  T("The rook", "Rooks move any number of squares along ranks and files. They love open files and the 7th rank.", "8/8/8/8/3R4/8/8/K6k w - - 0 1", highlights=["d1","d2","d3","d5","d6","d7","d8","a4","b4","c4","e4","f4","g4","h4"]),
  T("The bishop", "Bishops move diagonally and always stay on the same colour. Each side has a light-squared and a dark-squared bishop.", "8/8/8/8/3B4/8/8/K6k w - - 0 1", highlights=["a1","b2","c3","e5","f6","g7","h8","a7","b6","c5","e3","f2","g1"]),
  T("The queen", "The queen combines rook and bishop — she is the most powerful piece (worth about 9 pawns).", "8/8/8/8/3Q4/8/8/K6k w - - 0 1"),
  T("The knight", "Knights jump in an 'L': two squares one way and one square sideways. They are the only pieces that can jump over others.", "8/8/8/8/3N4/8/8/K6k w - - 0 1", highlights=["b3","b5","c2","c6","e2","e6","f3","f5"]),
  T("The king and the pawns", "The king moves one square in any direction. Pawns move straight forward (two squares on their first move) but capture diagonally."),
  Q("Which piece can jump over other pieces?", ["The knight", "The bishop", "The queen", "The rook"], 0, "Only the knight jumps."),
  Q("A bishop that starts on a dark square can reach…", ["Only dark squares", "Only light squares", "Any square", "Only the edges"], 0, "Bishops never change colour."),
  dict(engine=False, **F("Your first capture", "White to move. Capture the black rook with your knight.", "4k3/8/8/2r5/8/3N4/8/4K3 w - - 0 1", ["d3c5"], "Knights move in an L-shape: from d3, which squares can it reach?", "Nxc5 wins a whole rook!")),
 ], xp=20),
L("rules_check", "basics", "Check, Checkmate & Stalemate", "The goal of the game", "flag", 1, [
  T("Check", "When a king is attacked it is in check. The player must escape: move the king, block the attack, or capture the attacker."),
  T("Checkmate", "If there is no way to escape the check, it is checkmate and the game is over. This is the goal of chess.", "6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1", arrows=[["a1","a8"]]),
  T("Stalemate", "If the side to move is NOT in check but has no legal moves, it's stalemate — a draw. Be careful when you are winning!", "7k/5Q2/6K1/8/8/8/8/8 b - - 0 1"),
  F("Deliver checkmate", "White to move. Mate in one on the back rank!", "6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1", ["a1a8"], "The black king is trapped behind its own pawns.", "Ra8# — the king has no squares and nothing can block."),
  F("Mate with the queen", "White to move and mate in one.", "7k/8/6K1/5Q2/8/8/8/8 w - - 0 1", ["f5f8"], "Look for a check that also covers the escape squares.", "Qf8# — supported by nothing but covering g7 and h7 with the help of the king on g6.", "Careful — some queen moves give stalemate! Always check that the opponent has a legal move or is in checkmate."),
  Q("The side to move has no legal moves and is not in check. What is the result?", ["Stalemate — a draw", "Checkmate", "They lose a turn", "They win"], 0, "Stalemate is a draw."),
 ], xp=20),
L("rules_special", "basics", "Special Moves", "Castling, en passant, promotion", "star", 1, [
  T("Castling", "Castling moves the king two squares towards a rook and jumps the rook over it. You can't castle out of, through, or into check, or if the king or that rook has moved.", "r3k2r/pppppppp/8/8/8/8/PPPPPPPP/R3K2R w KQkq - 0 1", arrows=[["e1","g1"],["e1","c1"]]),
  dict(engine=False, **F("Castle kingside", "White to move. Bring the king to safety by castling short.", "r3k2r/ppp2ppp/2n2n2/3pp3/2B1P3/3P1N2/PPP2PPP/RN1QK2R w KQkq - 0 1", ["e1g1"], "Drag the king two squares to the right.", "O-O: the king is safe and the rook joins the game.")),
  T("Promotion", "A pawn that reaches the last rank becomes a queen, rook, bishop or knight — usually a queen."),
  dict(engine=False, **F("Promote!", "White to move. Turn the pawn into a queen.", "8/4P3/8/8/8/8/k7/4K3 w - - 0 1", ["e7e8q"], "Push the pawn to the 8th rank.", "e8=Q gives White a brand-new queen.")),
  T("En passant", "If a pawn moves two squares and lands beside an enemy pawn, that pawn may capture it as if it had moved one square — but only immediately."),
  dict(engine=False, **F("Capture en passant", "Black just played ...d7–d5. Capture it en passant!", "4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 2", ["e5d6"], "Your e5 pawn can capture diagonally onto d6.", "exd6 e.p. — the pawn on d5 is removed.")),
  Q("Can you castle while in check?", ["No", "Yes", "Only queenside", "Only kingside"], 0, "Castling out of check is illegal."),
 ], xp=20),
L("rules_values", "basics", "Piece Values & Trades", "Count material like a master", "scale", 1, [
  T("How much is each piece worth?", "Pawn = 1, Knight = 3, Bishop = 3, Rook = 5, Queen = 9. The king is priceless. Use these numbers to decide if a trade is good."),
  Q("Is it good to trade your rook for a knight?", ["Usually not — you give 5 for 3", "Yes, always", "It's equal", "Only in the opening"], 0, "Losing the 'exchange' costs about two pawns of value."),
  F("Win material", "White to move. Which capture wins the most material?", "r3k3/8/8/3q4/8/2N5/8/4K2R w - - 0 1", ["c3d5"], "Which black piece is the most valuable target?", "Nxd5 wins the queen (9) for nothing."),
  Q("Two minor pieces (knight + bishop) versus a rook and a pawn — roughly…", ["About equal (6 vs 6)", "The rook side is much better", "The minor pieces are much worse", "Impossible to compare"], 0, "In practice, two minor pieces are often slightly better in the middlegame."),
 ], xp=20),
L("opening_principles", "basics", "Opening Principles", "Centre, development, king safety", "rocket", 1, [
  T("1. Control the centre", "Pawns on e4/d4 (or e5/d5) control the most important squares and give your pieces space.", "rnbqkbnr/pppppppp/8/8/3PP3/8/PPP2PPP/RNBQKBNR b KQkq - 0 2", highlights=["d4","e4","d5","e5"]),
  T("2. Develop your pieces", "Bring knights and bishops out early — knights before bishops is a good rule of thumb. Don't move the same piece twice without a reason."),
  T("3. Castle early", "Castling protects your king and connects your rooks."),
  T("4. Don't bring the queen out too early", "An early queen can be chased by enemy pieces, which develop with tempo while you lose time."),
  Q("Which move follows opening principles best after 1.e4 e5?", ["2.Nf3", "2.Qh5", "2.a4", "2.Ke2"], 0, "Nf3 develops a piece and attacks e5."),
  dict(flex=True, **F("Defend against Scholar's Mate", "Black to move. White threatens Qxf7#. Stop it while developing.", "r1bqkbnr/pppp1ppp/2n5/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR b KQkq - 3 3", ["g7g6"], "Block the queen's attack on f7, or defend f7 with the queen.", "...g6 blocks the queen and kicks it away next. (…Qe7 also works.)", "Watch out: f7 is attacked twice — by the queen and the bishop.")),
  Q("Why is f7 (f2) a weak square at the start?", ["Only the king defends it", "It's a dark square", "Pawns can't move from it", "It's next to the queen"], 0, "That's why early attacks often aim at f7."),
 ], xp=25),
# ───────────────────────────── CHECKMATE PATTERNS ─────────────────────────────
L("mate_ladder", "checkmates", "The Ladder Mate", "Two rooks working together", "stairs", 1, [
  T("Two rooks = a ladder", "Rooks take turns cutting the king off rank by rank, like climbing a ladder.", "8/8/3k4/8/8/8/R7/1R4K1 w - - 0 1"),
  D("Climb the ladder", "Watch the rooks push the king to the edge.", "8/8/3k4/8/8/8/R7/1R4K1 w - - 0 1", ["b1b5","d6c6","b5h5","c6d6","a2a6","d6e7","h5h7","e7d8","a6a8"], ["The b-rook cuts the king off along the 5th rank.","The king attacks the rook.","Move the rook far away from the king along the same rank.","The king returns.","Check — the king must go back.","The king tries to escape.","Cut off the 7th rank.","Last rank.","Checkmate!"]),
  F("Finish it", "White to move and mate in one.", "3k4/7R/8/8/8/8/R7/6K1 w - - 0 1", ["a2a8"], "One rook already controls the 7th rank.", "Ra8#."),
  Q("Why do the rooks move far away from the king?", ["So the king can't attack them", "To save time", "To stalemate", "No reason"], 0, "A rook next to the king can be captured."),
 ], xp=20),
L("mate_queen", "checkmates", "Queen & King vs King", "The essential mate", "crown", 1, [
  T("Shrink the box", "Use the queen a knight's move away from the king to restrict it, then bring your own king close. Mate happens on the edge.", "8/8/8/4k3/8/8/8/4K2Q w - - 0 1"),
  F("Mate in one", "White to move and checkmate.", "k7/8/1K6/8/8/8/7Q/8 w - - 0 1", ["h2h8"], "Your king already covers a7 and b7. Which check covers b8 too?", "Qh8# — the queen controls the whole 8th rank while the king guards a7 and b7."),
  F("Don't stalemate!", "White to move. Mate in one — and avoid stalemate.", "7k/8/6K1/8/8/8/8/5Q2 w - - 0 1", ["f1f8"], "Give check along the back rank.", "Qf8#.", "That move leaves the king with no moves but not in check — stalemate! Always give check when the king is boxed in."),
 ], xp=20),
L("mate_backrank", "checkmates", "Back Rank Mates", "Punish a king trapped by its own pawns", "door", 1, [
  T("The pattern", "A king on the back rank, hemmed in by its own pawns, can be mated by a rook or queen on that rank. 'Luft' (a pawn move like ...h6) prevents it.", "6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1", arrows=[["d1","d8"]]),
  F("Back rank!", "White to move and mate in one.", "6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1", ["d1d8"], "Which file is completely open?", "Rd8#."),
  F("Remove the defender", "White to move: mate in two.", "r3r1k1/5ppp/8/8/8/8/4RPPP/4R1K1 w - - 0 1", ["e2e8","a8e8","e1e8"], "Your rooks are doubled. Trade off the defender of the back rank.", "Rxe8+! Rxe8 Rxe8# — the second rook arrives with mate.", "The back rank is defended — first eliminate the defender."),
  P("Back rank practice", "backRank", 3),
  Q("What is 'luft'?", ["A pawn move that gives the king an escape square", "A rook lift", "A type of fork", "A draw"], 0, "German for 'air' — the king needs breathing room."),
 ], xp=25),
L("mate_smothered", "checkmates", "Smothered Mate", "The knight's masterpiece", "horse", 2, [
  T("Smothered", "A king surrounded by its own pieces can be mated by a lone knight.", "6rk/6pp/7N/8/8/8/8/6K1 b - - 0 1"),
  F("Knight mate", "White to move and mate in one.", "6rk/6pp/8/6N1/8/8/8/6K1 w - - 0 1", ["g5f7"], "Which knight check can't be answered?", "Nf7# — the king is smothered by its own rook and pawns."),
  D("Philidor's Legacy", "The famous pattern: a queen sacrifice forces the rook to smother its own king.", "3r3k/6pp/7N/8/2Q5/8/5PPP/6K1 w - - 0 1", ["c4g8","d8g8","h6f7"], ["Qg8+!! The king can't take because the knight guards g8.","The rook is forced to capture — and now blocks its own king.","Nf7# — smothered mate!"]),
 ], xp=25),
# ───────────────────────────── TACTICS ─────────────────────────────
L("tactic_forks", "tactics", "Forks", "One piece, two targets", "fork", 1, [
  T("What is a fork?", "A fork is when one piece attacks two or more enemy pieces at once. The opponent can only save one. Knights are the champions of forks because their jumps are hard to see."),
  D("The royal fork", "The knight checks the king and attacks the rook.", "r3k3/pp3ppp/8/1N6/8/8/PPP2PPP/4K3 w - - 0 1", ["b5c7","e8e7","c7a8"], ["Nc7+ — check AND attack on a8.","The king must move.","White collects the rook."]),
  F("Pawn fork", "White to move. Win a piece with a humble pawn.", "6k1/ppp2ppp/3b1n2/8/3PP3/8/PPP2PPP/6K1 w - - 0 1", ["e4e5"], "Which pawn push attacks two pieces?", "e5! attacks the bishop and the knight at the same time."),
  F("Queen fork", "White to move and win the knight.", "4k3/pp3ppp/8/8/7n/8/PP3PPP/3QK3 w - - 0 1", ["d1a4"], "Look for a check that also attacks the knight on h4.", "Qa4+ checks the king and hits h4 along the 4th rank."),
  F("Knight fork", "White to move and win the queen.", "6k1/3q1p1p/8/3N4/8/8/5PPP/6K1 w - - 0 1", ["d5f6"], "Which knight check also attacks d7?", "Nf6+ forks king and queen."),
  Q("Which piece is the most famous forking piece?", ["The knight", "The rook", "The king", "The bishop"], 0, "Its L-shaped jumps let it attack pieces that cannot attack it back."),
  P("Fork practice", "fork", 3),
 ]),
L("tactic_pins", "tactics", "Pins", "Freeze an enemy piece", "pin", 1, [
  T("Absolute and relative pins", "A pinned piece can't move without exposing a more valuable piece behind it. If that piece is the king, the pin is absolute (moving is illegal). Otherwise it is relative.", "rnbqkb1r/ppp2ppp/4pn2/3p2B1/2PP4/2N5/PP2PPPP/R2QKBNR b KQkq - 1 4", arrows=[["g5","d8"]]),
  F("Attack the pinned piece", "White to move. The bishop on e6 is pinned. Win it!", "4k3/ppp2ppp/4b3/8/3P4/8/PPP2PPP/4R1K1 w - - 0 1", ["d4d5"], "Pinned pieces can't run away — attack them with something cheap.", "d5! The bishop can't escape and will be lost."),
  F("Pin the queen", "White to move and win the queen.", "4k3/pp1q1ppp/8/8/P7/3B4/1P3PPP/6K1 w - - 0 1", ["d3b5"], "Line the queen up with the king.", "Bb5 pins the queen to the king — Black must give it up for the bishop."),
  Q("If a knight is pinned to its own king, can it move?", ["No — it would be illegal", "Yes, freely", "Only to capture", "Only backwards"], 0, "An absolute pin means the move would expose the king to check."),
  P("Pin practice", "pin", 3),
 ]),
L("tactic_skewers", "tactics", "Skewers", "The pin's reverse", "skewer", 2, [
  T("Skewer", "A skewer attacks a valuable piece which must move, exposing a piece behind it on the same line. It's a pin in reverse: the more valuable piece is in front."),
  F("Bishop skewer", "White to move and win the queen.", "8/5q2/4k3/8/8/8/4BPPP/6K1 w - - 0 1", ["e2c4"], "Check the king along the diagonal that also contains the queen.", "Bc4+ — the king steps away and Bxf7 follows."),
  F("Rook skewer", "White to move and win the rook.", "8/2k4r/8/8/8/8/6PP/R5K1 w - - 0 1", ["a1a7","c7b6","a7h7"], "Check along the 7th rank.", "Ra7+ and Rxh7."),
  Q("In a skewer, which piece is usually in front?", ["The more valuable one", "The less valuable one", "A pawn", "The rook"], 0, "That's the difference from a pin."),
  P("Skewer practice", "skewer", 2),
 ]),
L("tactic_discovered", "tactics", "Discovered Attacks", "Unleash the piece behind", "eye", 2, [
  T("Discovered attack", "When a piece moves out of the way, it 'discovers' an attack by the piece behind it. If the moving piece also creates a threat, you have two attacks at once. If the discovered attack is a check — a discovered check — it is devastating."),
  F("Discovered check", "White to move and win the queen.", "4k3/qp3ppp/8/4N3/8/8/PPP2PPP/4R1K1 w - - 0 1", ["e5c6"], "Move the knight off the e-file with a threat of its own.", "Nc6+ is a discovered check from the rook, and the knight attacks the queen on a7."),
  Q("Why is a discovered check so strong?", ["The opponent must deal with the check, so the other threat is often unstoppable", "It's illegal", "It wins the king", "It forces a draw"], 0, "Check has priority over everything."),
  P("Discovered attack practice", "discovered", 2),
 ]),
L("tactic_double", "tactics", "Double Attacks", "Two threats with one move", "zap", 1, [
  T("Double attack", "A double attack creates two threats with one move. A fork is one kind, but the threats can also be a mate threat plus an attack on a piece."),
  F("Blackburne's trick", "Black to move. White just grabbed e5. Punish it!", "r1bqkbnr/pppp1ppp/8/4N3/2BnP3/8/PPPP1PPP/RNBQK2R b KQkq - 0 4", ["d8g5"], "The queen can attack two things at once.", "...Qg5! attacks the e5 knight and the g2 pawn (with tricks against the rook on h1)."),
  Q("Which is NOT a double attack?", ["A move creating a single threat", "A knight fork", "A queen attacking two loose pieces", "A mate threat + an attack on a rook"], 0, "One threat can usually be parried."),
  P("Tactics practice", "tactic", 3),
 ]),
L("tactic_deflection", "tactics", "Deflection", "Lure a defender away", "arrow", 2, [
  T("Deflection", "A deflection forces an enemy piece away from an important duty — guarding a square, a piece or the back rank."),
  F("Deflect the guard", "White to move: the black queen is the only guard of the back rank. Deflect it!", "6k1/4qppp/8/8/8/8/1Q3PPP/3R2K1 w - - 0 1", ["b2b8","e7f8","d1d8"], "Start with a check that forces the queen to leave its post.", "Qb8+! deflects the queen from e7 to f8, where Rd8 pins it to the king — White wins the queen."),
  P("Deflection practice", "deflection", 2),
  Q("What does a deflection target?", ["A piece with an important defensive duty", "The opponent's king only", "Pawns", "Empty squares"], 0, "Overloaded defenders are ideal targets."),
 ]),
L("tactic_decoy", "tactics", "Decoy", "Lure a piece onto a bad square", "magnet", 2, [
  T("Decoy", "A decoy sacrifice lures an enemy piece onto a square where it can be attacked, forked or pinned."),
  P("Decoy practice", "decoy", 3),
  Q("Decoy vs deflection?", ["Decoy brings a piece TO a square; deflection drives it AWAY from a duty", "They are identical", "Decoy only works on pawns", "Deflection only works on kings"], 0, "Two sides of the same coin."),
 ]),
L("tactic_attraction", "tactics", "Attraction", "Drag the king into the open", "target", 3, [
  T("Attraction", "An attraction sacrifice forces the enemy king onto a square where it can be checked, forked or mated."),
  D("Philidor's Legacy (attraction)", "The queen sacrifice attracts the rook to g8, smothering the king.", "3r3k/6pp/7N/8/2Q5/8/5PPP/6K1 w - - 0 1", ["c4g8","d8g8","h6f7"], ["The queen is offered with check on g8.","The rook is attracted to g8.","Nf7# smothered."]),
  P("Attraction practice", "attraction", 2),
 ]),
L("tactic_clearance", "tactics", "Clearance Sacrifices", "Empty a square or line for another piece", "broom", 3, [
  T("Clearance", "A clearance sacrifice moves a piece out of the way — often with tempo — so another piece can use the square or line it was blocking."),
  P("Clearance practice", "clearance", 2),
 ]),
L("tactic_zwischenzug", "tactics", "Zwischenzug", "The in-between move", "pause", 3, [
  T("In-between move", "Instead of the expected recapture, a zwischenzug inserts a stronger forcing move first (usually a check or a big threat). Only afterwards do you recapture."),
  P("Zwischenzug practice", "zwischenzug", 2),
  Q("What usually makes a zwischenzug work?", ["It is forcing — a check or a threat the opponent must answer", "It is slow", "It's a pawn move", "It's a draw offer"], 0, "Forcing moves keep the initiative."),
 ]),
L("tactic_backrank", "tactics", "Back Rank Tactics", "Exploit the weak back rank", "door", 2, [
  T("Back rank weakness", "When a king has no escape squares, every check on the back rank can be fatal, and defenders of that rank become overloaded."),
  F("Mate in one", "White to move.", "6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1", ["d1d8"], "The 8th rank is undefended.", "Rd8#."),
  P("Back rank puzzles", "backRank", 3),
 ]),
# ───────────────────────────── ENDGAMES ─────────────────────────────
L("end_kp", "endgames", "King & Pawn Endgames", "The key squares", "pawn", 1, [
  T("The active king", "In the endgame the king becomes a fighting piece. Bring it to the centre and in front of your pawns."),
  T("Key squares", "For a pawn on e4, the key squares are d6, e6 and f6: if White's king reaches one of them, the pawn queens no matter whose move it is.", "8/8/8/8/4P3/8/8/4K2k w - - 0 1", highlights=["d6","e6","f6"]),
  dict(flex=True, **F("King in front", "White to move. Which move wins? (Hint: the king goes first.)", "4k3/8/8/8/8/8/4P3/4K3 w - - 0 1", ["e1d2"], "Put the king in front of the pawn before pushing it.", "Kd2 (or Kf2) heads for the key squares. Pushing the pawn first lets Black's king block it.", "Pushing the pawn too early gives Black's king time to set up a draw.")),
  Q("The rule of the square: the defending king catches a passed pawn if…", ["It can step inside the square drawn from the pawn to its queening rank", "It is on the same colour", "It's on the edge", "Never"], 0, "Imagine a square from the pawn to the promotion rank."),
  P("Endgame practice", "endgame", 3),
 ]),
L("end_opposition", "endgames", "Opposition", "The king duel", "kings", 2, [
  T("Opposition", "Two kings facing each other with one square between them. The side NOT to move 'has the opposition' — the other king must give way.", "8/8/4k3/8/4K3/4P3/8/8 b - - 0 1"),
  dict(flex=True, **F("Take the opposition", "White to move and win: take the opposition!", "4k3/8/8/4K3/4P3/8/8/8 w - - 0 1", ["e5e6"], "Face the black king directly with one square between.", "Ke6! Now Black must give way, and White's king escorts the pawn.", "This lets Black take the opposition, and the game is drawn.")),
  {**F("The spare tempo", "White to move and win. The kings face each other — but you have a spare pawn move!", "8/8/4k3/8/4K3/8/4P3/8 w - - 0 1", ["e2e3"], "A pawn move can pass the obligation to move to your opponent.", "e3! Now Black must give way and White's king advances. (Outflanking with Kd4 or Kf4 also wins.)"), "flex": True},
  Q("Who has the opposition when kings face each other with one square between?", ["The side that just moved", "The side to move", "Nobody", "Always White"], 0, "Having the opposition means your opponent must move and give way."),
 ]),
L("end_rook", "endgames", "Rook Endgames", "Lucena and Philidor", "rook", 3, [
  T("The most common endgame", "Rook endgames are the most frequent. Two positions are essential: the Lucena (how to win) and the Philidor (how to draw)."),
  T("Philidor position (draw)", "The defender keeps the rook on the 6th rank until the pawn advances, then checks from behind.", "4k3/8/r7/4PK2/8/8/8/7R b - - 0 1", highlights=["a6","b6","c6","d6","e6","f6","g6","h6"]),
  T("Lucena position (win)", "White builds a bridge: the rook goes to the 4th rank to block checks.", "1K1k4/1P6/8/8/8/8/r7/2R5 w - - 0 1"),
  D("Building the bridge", "The Lucena technique.", "1K1k4/1P6/8/8/8/8/r7/2R5 w - - 0 1", ["c1d1","d8e7","d1d4","a2a1","b8c7","a1c1","c7b6","c1b1","b6c6","b1c1","c6b5","c1b1","d4b4"], ["Drive the black king away from the queening square.","The king steps aside.","The bridge: the rook goes to the 4th rank.","Black waits.","The king comes out.","Check.","The king approaches.","Check again.","The king steps forward.","Check.","Approach…","Check.","The bridge blocks all checks — the pawn will queen."]),
  Q("In rook endgames, where does the attacking rook belong?", ["Behind the passed pawn", "In front of the pawn", "On the first rank", "Next to the king"], 0, "Tarrasch's rule: rooks belong behind passed pawns."),
 ], xp=40),
L("end_queen", "endgames", "Queen Endgames", "Queen vs pawn and checks", "crown", 3, [
  T("Queen vs pawn on the 7th", "Against a centre or knight pawn, the queen wins by checking to force the king in front of its pawn, gaining time for her own king. Rook and bishop pawns can be drawn because of stalemate tricks."),
  Q("Which pawn on the 7th is hardest for a lone queen to beat?", ["A rook or bishop pawn", "A centre pawn", "A knight pawn", "All equal"], 0, "Stalemate defences save the rook and bishop pawns."),
 ], xp=35),
L("end_bishop", "endgames", "Bishop Endgames", "Good, bad and the wrong bishop", "bishop", 2, [
  T("Good vs bad bishop", "A bishop is 'bad' when its own pawns are fixed on its colour. Put your pawns on the opposite colour of your bishop."),
  T("The wrong rook pawn", "King + bishop + rook pawn can't win if the bishop doesn't control the queening square and the defending king reaches the corner.", "7k/8/6K1/7P/8/8/8/2B5 w - - 0 1", highlights=["h8"]),
  Q("Opposite-coloured bishop endgames are often…", ["Drawn, even a pawn or two down", "Always won", "Lost for the side with more pawns", "Illegal"], 0, "The defender's bishop blockades squares the attacker can never challenge."),
 ]),
L("end_knight", "endgames", "Knight Endgames", "Like pawn endgames with jumps", "horse", 2, [
  T("Knight endings", "Knight endgames behave like king and pawn endgames: an outside passed pawn is a huge advantage because knights struggle to stop pawns on the far side of the board."),
  Q("Knights are weakest against…", ["Rook pawns far away", "Centre pawns", "Doubled pawns", "Kings"], 0, "A knight needs many moves to cross the board."),
  P("Endgame puzzles", "endgame", 3),
 ]),
L("end_mates", "endgames", "Checkmate Patterns", "Essential mating patterns", "flag", 1, [
  T("Patterns win games", "Recognising mating patterns lets you calculate less and see more: back rank, smothered, ladder, queen and king, Arabian (rook + knight), Anastasia (knight + rook on the edge)."),
  F("Arabian mate", "White to move and mate.", "7k/7p/5N2/8/8/8/8/6RK w - - 0 1", ["g1g8"], "A rook check on the g-file — who protects the rook?", "Rg8# — the knight on f6 protects the rook on g8, and the h7 pawn takes the king's last square."),
  P("Mate in one", "mate1", 3),
  P("Mate in two", "mate2", 3),
 ]),
# ───────────────────────────── STRATEGY ─────────────────────────────
L("strat_positional", "strategy", "Positional Concepts", "Outposts, open files, weak squares", "map", 2, [
  T("Outposts", "An outpost is a square that can't be attacked by enemy pawns, ideally protected by your own pawn. Knights on outposts are monsters.", "r1bq1rk1/pp3ppp/2n1p3/3pN3/3P4/2PB4/PP3PPP/R2QR1K1 w - - 0 1", highlights=["e5"]),
  T("Open files", "Rooks belong on open files (no pawns) or half-open files. Double them to increase pressure."),
  T("Weak squares and pawn structure", "Isolated, doubled and backward pawns are long-term targets. Holes in front of a king invite attack."),
  Q("A knight on an outpost is strong because…", ["Enemy pawns can never chase it away", "It can't be captured", "It attacks the king", "It's on a light square"], 0, "Only pieces can challenge it."),
  Q("Where do rooks belong?", ["On open or half-open files", "In the corners forever", "In front of pawns", "On the 1st rank only"], 0, "Rooks need open lines."),
 ]),
L("strat_coordination", "strategy", "Piece Coordination", "Make your pieces work together", "link", 2, [
  T("Harmony", "Pieces are strong together: a queen and bishop battery, doubled rooks, a knight supported by a pawn. Ask every move: 'Which is my worst piece, and how can it join the others?'"),
  T("Batteries", "Line up two pieces on the same line — Q+B on a diagonal or R+R on a file — to multiply their force.", "r1bq1rk1/ppp2ppp/2n2n2/3p4/3P4/2PB1Q2/PP3PPP/RNB2RK1 w - - 0 1", arrows=[["f3","h7"]]),
  Q("What is a battery?", ["Two pieces lined up on the same line", "A pawn chain", "A fortress", "A draw"], 0, "For example, a queen behind a bishop aiming at h7."),
 ]),
L("strat_complex", "strategy", "Complex Strategy", "Prophylaxis and imbalances", "brain", 3, [
  T("Prophylaxis", "Before making your own plan, ask: 'What does my opponent want?' Preventing the opponent's best idea is often the strongest move."),
  T("Imbalances", "Compare: material, pawn structure, minor pieces (bishop vs knight), space, development, king safety. Plans come from the imbalances."),
  Q("Prophylaxis means…", ["Preventing your opponent's plans", "Attacking at all costs", "Trading queens", "Pushing pawns"], 0, "Nimzowitsch and Petrosian were masters of prophylaxis."),
 ]),
L("strat_calculation", "strategy", "Calculation Training", "Checks, captures, threats", "calc", 3, [
  T("Candidate moves", "List all forcing moves first — checks, captures and threats — then calculate the most promising lines to the end. Visualise the final position before you move."),
  P("Calculate: mate in two", "mate2", 4),
  P("Calculate: win material", "tactic", 4),
 ], xp=40),
]
