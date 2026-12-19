# MicroChess VT100 version 2: how to play

MicroChess by Peter Jennings, KIM-1 version with a VT100 screen

![screenshot](MCHESSVTscreen.png)

## Setup

- KIM-1 in TTY mode with a VT100 terminal (80×24).
- `MCHESSVT2000.BIN`: load at `$2000`, start at **`$2000`**. RAM needed: `$2000–$33FF`.
- `MCHESSVT0200.BIN`: load at `$0200`, start at **`$0200`**. For a KIM-1 with 4K at `$0400`; RAM needed: `$0200–$13FF`.
- Both versions also use page 1 (`$0100–$017F` for a table, the stacks above it).

## Playing

- You start as White; your side is at the bottom. Dark squares are solid (reverse video), and each piece shows its colour and letter, e.g. WP or BK.
- Type your move as from-square and to-square, then Return: `e2e4` ↵. Upper or lower case both work.
- Backspace removes the last key.
- An illegal move gives a beep and "Move not possible". Just type the move again.
- After your move MicroChess thinks; a spinner turns at `Key >`.

## Special moves

- **Castling:** type only the king's move, e.g. `e1g1` or `e1c1`. The rook moves by itself.
- **En passant:** type the pawn's diagonal move, e.g. `e5d6`. The captured pawn is removed.
- **Promotion:** type the move to the last rank, then **Q**, **R**, **B** or **N** when asked. Only a piece you have lost can come back; with none lost you get "No piece to promote to".
- MicroChess itself does not castle or capture en passant. Its pawn on the last rank becomes one of its lost pieces (the queen first); with none lost it stays a pawn, as in the original.

## Keys

| Key | Action |
|-----|--------|
| `N` | New game, you play White |
| `S` | Swap sides: MicroChess takes the side to move and moves. At the start of a game MicroChess plays White with its opening book |
| `R` | Redraw the screen |
| `Q` | Quit to the KIM-1 monitor |

## Panel

- Your colour, your last move and MicroChess's last move, the move number.
- Status lines: Check, "Checkmate, you win", "Checkmate, MicroChess wins", "Stalemate, a draw", "I resign, you win".
