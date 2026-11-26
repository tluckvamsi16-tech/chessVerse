def N(ref, title=None): return {"ref": ref, "title": title}
ACADEMY = [
 {"id": "beginner", "title": "Beginner Path", "subtitle": "From the rules to your first tactics", "color": "#34D399", "units": [
   {"id": "u_rules", "title": "Rules of the Game", "description": "Learn how pieces move and how to win.", "nodes": [N("lesson:rules_board"), N("lesson:rules_check"), N("lesson:rules_special"), N("lesson:rules_values")]},
   {"id": "u_mates", "title": "Checkmate Patterns", "description": "Recognise the most common mates.", "nodes": [N("lesson:mate_ladder"), N("lesson:mate_queen"), N("lesson:mate_backrank"), N("lesson:mate_smothered"), N("puzzles:mate1", "Mate in One Drill")]},
   {"id": "u_simple_openings", "title": "Simple Openings", "description": "Principles and easy, sound openings.", "nodes": [N("lesson:opening_principles"), N("opening:italian_game"), N("opening:london_system"), N("opening:scandinavian"), N("opening:caro_kann")]},
   {"id": "u_basic_tactics", "title": "Basic Tactics", "description": "Forks, pins and double attacks.", "nodes": [N("lesson:tactic_forks"), N("lesson:tactic_pins"), N("lesson:tactic_double"), N("lesson:tactic_backrank"), N("puzzles:fork", "Fork Drill"), N("play:beginner", "Boss: Beat the Beginner Bot")]},
 ]},
 {"id": "intermediate", "title": "Intermediate Path", "subtitle": "Positional play, gambits and coordination", "color": "#60A5FA", "units": [
   {"id": "u_positional", "title": "Positional Concepts", "description": "Outposts, files, structures and king-and-pawn basics.", "nodes": [N("lesson:strat_positional"), N("gambit:queens_gambit"), N("opening:french_defense"), N("lesson:end_kp"), N("lesson:end_opposition")]},
   {"id": "u_gambits", "title": "Gambits", "description": "Sacrifice material for time and initiative.", "nodes": [N("gambit:evans_gambit"), N("gambit:danish_gambit"), N("gambit:smith_morra"), N("gambit:vienna_gambit"), N("gambit:englund_gambit"), N("gambit:budapest_gambit")]},
   {"id": "u_coordination", "title": "Piece Coordination", "description": "Make your pieces work together.", "nodes": [N("lesson:strat_coordination"), N("lesson:tactic_skewers"), N("lesson:tactic_discovered"), N("lesson:tactic_deflection"), N("lesson:tactic_decoy"), N("opening:ruy_lopez"), N("opening:sicilian_defense"), N("play:intermediate", "Boss: Beat the Club Player")]},
 ]},
 {"id": "advanced", "title": "Advanced Path", "subtitle": "Strategy, calculation, endgames and master games", "color": "#F472B6", "units": [
   {"id": "u_strategy", "title": "Complex Strategy", "description": "Prophylaxis, imbalances and deep openings.", "nodes": [N("lesson:strat_complex"), N("opening:catalan"), N("opening:nimzo_indian"), N("opening:kings_indian"), N("opening:english_opening"), N("opening:dutch_defense")]},
   {"id": "u_calculation", "title": "Calculation Training", "description": "See further and calculate accurately.", "nodes": [N("lesson:strat_calculation"), N("lesson:tactic_attraction"), N("lesson:tactic_clearance"), N("lesson:tactic_zwischenzug"), N("puzzles:mate2", "Mate in Two Drill")]},
   {"id": "u_endgames", "title": "Endgames", "description": "Technique that wins games.", "nodes": [N("lesson:end_rook"), N("lesson:end_queen"), N("lesson:end_bishop"), N("lesson:end_knight"), N("lesson:end_mates")]},
   {"id": "u_masters", "title": "Master Games", "description": "Learn from immortal games.", "nodes": [N("master:opera"), N("master:legal"), N("master:immortal"), N("master:evergreen"), N("gambit:kings_gambit"), N("gambit:benko_gambit"), N("gambit:blackmar_diemer"), N("opening:scotch_game"), N("opening:vienna_game"), N("opening:pirc_defense"), N("opening:modern_defense"), N("play:master", "Final Boss: Beat the Master")]},
 ]},
]
