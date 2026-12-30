-- Twenty positions where White gives mate in one move. White is always to move.
-- fen: the position; moves: every legal move of White; mates: the moves that give mate.
-- The lists were made and checked by a program that knows the rules of chess.
return {
    {
        fen = "6k1/5ppp/8/8/8/8/5PPP/3R2K1",
        moves = "f2f3 f2f4 g2g3 g2g4 h2h3 h2h4 d1c1 d1b1 d1a1 d1d2 d1d3 d1d4 d1d5 d1d6 d1d7 d1d8 d1e1 d1f1 g1f1 g1h1",
        mates = { ["d1d8"] = true },
    },
    {
        fen = "r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR",
        moves = "h5g4 h5f3 h5e2 h5d1 h5g5 h5f5 h5e5 h5g6 h5f7 h5h4 h5h3 h5h6 h5h7 c4b3 c4b5 c4a6 c4d3 c4e2 c4f1 c4d5 c4e6 c4f7 a2a3 a2a4 b2b3 b2b4 c2c3 d2d3 d2d4 f2f3 f2f4 g2g3 g2g4 h2h3 h2h4 b1c3 b1a3 e1d1 e1e2 e1f1 g1h3 g1f3 g1e2",
        mates = { ["h5f7"] = true },
    },
    {
        fen = "r5rk/pp4pp/8/2p3N1/8/2P5/PP3PPP/6K1",
        moves = "g5h7 g5f7 g5e6 g5h3 g5f3 g5e4 c3c4 a2a3 a2a4 b2b3 b2b4 f2f3 f2f4 g2g3 g2g4 h2h3 h2h4 g1f1 g1h1",
        mates = { ["g5f7"] = true },
    },
    {
        fen = "r1b2rk1/pppp1p1p/5PpQ/8/8/8/PPP2PPP/R5K1",
        moves = "h6g5 h6f4 h6e3 h6d2 h6c1 h6g6 h6g7 h6f8 h6h5 h6h4 h6h3 h6h7 a2a3 a2a4 b2b3 b2b4 c2c3 c2c4 f2f3 f2f4 g2g3 g2g4 h2h3 h2h4 a1b1 a1c1 a1d1 a1e1 a1f1 g1f1 g1h1",
        mates = { ["h6g7"] = true },
    },
    {
        fen = "7k/R6p/5N2/2p5/2P5/8/6PP/6K1",
        moves = "a7a6 a7a5 a7a4 a7a3 a7a2 a7a1 a7a8 a7b7 a7c7 a7d7 a7e7 a7f7 a7g7 a7h7 f6g8 f6h7 f6e8 f6d7 f6g4 f6h5 f6e4 f6d5 g2g3 g2g4 h2h3 h2h4 g1f1 g1f2 g1h1",
        mates = { ["a7h7"] = true },
    },
    {
        fen = "rn3r1k/pbppq1pp/1p2pN2/8/3PN2Q/3B4/PPP2PPP/R3K2R",
        moves = "f6g8 f6h7 f6e8 f6d7 f6g4 f6h5 f6d5 d4d5 e4g5 e4d6 e4c5 e4g3 e4d2 e4c3 h4g3 h4g4 h4f4 h4g5 h4h3 h4h5 h4h6 h4h7 d3c4 d3b5 d3a6 d3e2 d3f1 a2a3 a2a4 b2b3 b2b4 c2c3 c2c4 f2f3 f2f4 g2g3 g2g4 h2h3 a1b1 a1c1 a1d1 e1d1 e1d2 e1e2 e1f1 h1g1 h1f1",
        mates = { ["h4h7"] = true },
    },
    {
        fen = "1n2kb1r/p4ppp/4q3/4p1B1/4P3/8/PPP2PPP/2KR4",
        moves = "g5f4 g5e3 g5d2 g5f6 g5e7 g5d8 g5h4 g5h6 a2a3 a2a4 b2b3 b2b4 c2c3 c2c4 f2f3 f2f4 g2g3 g2g4 h2h3 h2h4 c1b1 c1d2 d1d2 d1d3 d1d4 d1d5 d1d6 d1d7 d1d8 d1e1 d1f1 d1g1 d1h1",
        mates = { ["d1d8"] = true },
    },
    {
        fen = "2kr3r/p2n1ppp/2p5/8/5B2/8/PPP1BPPP/2K5",
        moves = "f4e3 f4d2 f4e5 f4d6 f4c7 f4b8 f4g3 f4g5 f4h6 a2a3 a2a4 b2b3 b2b4 c2c3 c2c4 e2d1 e2d3 e2c4 e2b5 e2a6 e2f1 e2f3 e2g4 e2h5 f2f3 g2g3 g2g4 h2h3 h2h4 c1b1 c1d1 c1d2",
        mates = { ["e2a6"] = true },
    },
    {
        fen = "5r2/4Nppk/8/8/8/3R4/5PPP/6K1",
        moves = "e7g8 e7c8 e7f5 e7g6 e7d5 e7c6 d3c3 d3b3 d3a3 d3d2 d3d1 d3d4 d3d5 d3d6 d3d7 d3d8 d3e3 d3f3 d3g3 d3h3 f2f3 f2f4 g2g3 g2g4 h2h3 h2h4 g1f1 g1h1",
        mates = { ["d3h3"] = true },
    },
    {
        fen = "3rkr2/8/7Q/8/8/8/5PPP/6K1",
        moves = "h6g5 h6f4 h6e3 h6d2 h6c1 h6g6 h6f6 h6e6 h6d6 h6c6 h6b6 h6a6 h6g7 h6f8 h6h5 h6h4 h6h3 h6h7 h6h8 f2f3 f2f4 g2g3 g2g4 h2h3 h2h4 g1f1 g1h1",
        mates = { ["h6e6"] = true },
    },
    {
        fen = "5rk1/5p1p/5B2/8/8/5R2/6PP/7K",
        moves = "f6e5 f6d4 f6c3 f6b2 f6a1 f6e7 f6d8 f6g5 f6h4 f6g7 f6h8 f3e3 f3d3 f3c3 f3b3 f3a3 f3f2 f3f1 f3f4 f3f5 f3g3 f3h3 g2g3 g2g4 h2h3 h2h4 h1g1",
        mates = { ["f3g3"] = true },
    },
    {
        fen = "6k1/5ppp/8/8/8/1Q6/1B3PPP/6K1",
        moves = "b3a2 b3a3 b3a4 b3b4 b3b5 b3b6 b3b7 b3b8 b3c2 b3d1 b3c3 b3d3 b3e3 b3f3 b3g3 b3h3 b3c4 b3d5 b3e6 b3f7 b2a1 b2a3 b2c1 b2c3 b2d4 b2e5 b2f6 b2g7 f2f3 f2f4 g2g3 g2g4 h2h3 h2h4 g1f1 g1h1",
        mates = { ["b3b8"] = true },
    },
    {
        fen = "7k/6pp/8/6N1/2Q5/8/5PPP/6K1",
        moves = "g5h7 g5f7 g5e6 g5h3 g5f3 g5e4 c4b3 c4a2 c4b4 c4a4 c4b5 c4a6 c4c3 c4c2 c4c1 c4c5 c4c6 c4c7 c4c8 c4d3 c4e2 c4f1 c4d4 c4e4 c4f4 c4g4 c4h4 c4d5 c4e6 c4f7 c4g8 f2f3 f2f4 g2g3 g2g4 h2h3 h2h4 g1f1 g1h1",
        mates = { ["c4c8"] = true },
    },
    {
        fen = "kr6/pp6/8/1N6/8/8/6PP/6K1",
        moves = "b5c7 b5d6 b5a7 b5c3 b5d4 b5a3 g2g3 g2g4 h2h3 h2h4 g1f1 g1f2 g1h1",
        mates = { ["b5c7"] = true },
    },
    {
        fen = "r2q1rk1/pp3pp1/2n4p/8/8/2B3Q1/PP3PPP/6K1",
        moves = "c3b4 c3a5 c3d2 c3e1 c3d4 c3e5 c3f6 c3g7 g3f3 g3e3 g3d3 g3f4 g3e5 g3d6 g3c7 g3b8 g3g4 g3g5 g3g6 g3g7 g3h3 g3h4 a2a3 a2a4 b2b3 b2b4 f2f3 f2f4 h2h3 h2h4 g1f1 g1h1",
        mates = { ["g3g7"] = true },
    },
    {
        fen = "r3k3/p7/4K3/8/8/8/P7/7R",
        moves = "e6d5 e6d6 e6e5 e6f5 e6f6 a2a3 a2a4 h1g1 h1f1 h1e1 h1d1 h1c1 h1b1 h1a1 h1h2 h1h3 h1h4 h1h5 h1h6 h1h7 h1h8",
        mates = { ["h1h8"] = true },
    },
    {
        fen = "2k5/P1p5/2K5/8/8/8/8/8",
        moves = "a7a8 c6b5 c6c5 c6d5",
        mates = { ["a7a8"] = true },
    },
    {
        fen = "k1K5/8/1P6/8/8/8/8/6B1",
        moves = "c8c7 c8d7 c8d8 b6b7 g1f2 g1e3 g1d4 g1c5 g1h2",
        mates = { ["b6b7"] = true },
    },
    {
        fen = "r1bq1rk1/ppp2ppp/3b4/6N1/3n4/3B3Q/PPP2PPP/R1B2RK1",
        moves = "g5h7 g5f7 g5e6 g5f3 g5e4 d3c4 d3b5 d3a6 d3e2 d3e4 d3f5 d3g6 d3h7 h3g3 h3f3 h3e3 h3g4 h3f5 h3e6 h3d7 h3c8 h3h4 h3h5 h3h6 h3h7 a2a3 a2a4 b2b3 b2b4 c2c3 c2c4 f2f3 f2f4 g2g3 g2g4 a1b1 c1d2 c1e3 c1f4 f1e1 f1d1 g1h1",
        mates = { ["h3h7"] = true },
    },
    {
        fen = "r4rk1/pp3p1p/2p3pB/8/8/2Q5/PP3PPP/6K1",
        moves = "h6g5 h6f4 h6e3 h6d2 h6c1 h6g7 h6f8 c3b3 c3a3 c3b4 c3a5 c3c2 c3c1 c3c4 c3c5 c3c6 c3d2 c3e1 c3d3 c3e3 c3f3 c3g3 c3h3 c3d4 c3e5 c3f6 c3g7 c3h8 a2a3 a2a4 b2b3 b2b4 f2f3 f2f4 g2g3 g2g4 h2h3 h2h4 g1f1 g1h1",
        mates = { ["c3g7"] = true },
    },
}
