from gambits import IMMORTAL, EVERGREEN
OPERA = "e4 e5 Nf3 d6 d4 Bg4 dxe5 Bxf3 Qxf3 dxe5 Bc4 Nf6 Qb3 Qe7 Nc3 c6 Bg5 b5 Nxb5 cxb5 Bxb5+ Nbd7 O-O-O Rd8 Rxd7 Rxd7 Rd1 Qe6 Bxd7+ Nxd7 Qb8+ Nxb8 Rd8#"
LEGAL = "e4 e5 Nf3 d6 Bc4 Bg4 Nc3 g6 Nxe5 Bxd1 Bxf7+ Ke7 Nd5#"
MASTERS = [
 {"id": "opera", "title": "The Opera Game", "white": "Paul Morphy", "black": "Duke Karl & Count Isouard", "year": 1858, "event": "Paris Opera", "result": "1-0",
  "summary": "Played in a box at the Paris opera, Morphy's game is the perfect lesson in rapid development, open lines and a final sacrificial combination.",
  "moves": OPERA, "notes": {"8": "Black gave up the bishop pair to win time — but White is now ahead in development.", "13": "Qb3 hits b7 and f7 at once: a double attack.", "19": "Nxb5! sacrificing the knight to open lines against Black's king.", "23": "Castling long brings the rook onto the open d-file with deadly effect.", "31": "Qb8+!! The final queen sacrifice drags the knight away.", "33": "Rd8# — two pieces deliver mate against an army that never developed."}},
 {"id": "legal", "title": "Légal's Mate", "white": "Sire de Légal", "black": "Saint Brie", "year": 1750, "event": "Paris", "result": "1-0",
  "summary": "A tiny game with a big lesson: a 'pin' that isn't real, and a queen sacrifice leading to mate with minor pieces.",
  "moves": LEGAL, "notes": {"9": "Nxe5!? The knight on f3 'was pinned' — but only to the queen, not the king.", "10": "Black greedily takes the queen.", "11": "Bxf7+ — the king is driven forward.", "13": "Nd5# — three minor pieces mate the king."}},
 {"id": "immortal", "title": "The Immortal Game", "white": "Adolf Anderssen", "black": "Lionel Kieseritzky", "year": 1851, "event": "London", "result": "1-0",
  "summary": "Anderssen sacrificed a bishop, both rooks and the queen to mate with his three remaining minor pieces — the ultimate romantic attack.",
  "moves": IMMORTAL, "notes": {"3": "The King's Gambit: White sacrifices f4 for rapid development.", "17": "Nh4 and Nf5 — White's knights head for the black king.", "35": "Bd6!! offering both rooks.", "36": "Black grabs the first rook.", "41": "Nxg7+ — the net tightens.", "43": "Qf6+!! the queen sacrifice deflects the knight.", "45": "Be7# — three minor pieces mate."}},
 {"id": "evergreen", "title": "The Evergreen Game", "white": "Adolf Anderssen", "black": "Jean Dufresne", "year": 1852, "event": "Berlin", "result": "1-0",
  "summary": "An Evans Gambit full of initiative, finished by one of the most beautiful combinations ever played.",
  "moves": EVERGREEN, "notes": {"7": "The Evans Gambit: b4 to gain time for c3 and d4.", "33": "Nf6+!? opening lines towards the king.", "39": "Rxe7+! the combination begins.", "41": "Qxd7+!! the queen sacrifice.", "47": "Bxe7# — a perfect mate."}},
]
