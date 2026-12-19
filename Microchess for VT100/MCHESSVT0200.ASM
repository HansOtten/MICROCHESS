;***********************************************************************
;
; MicroChess (c) 1976-2002 Peter Jennings, peterj@benlo.com
;
; KIM-1 VT100 version 2
;
; Based on the ASCII version for the Kowalski 6502 simulator with
; additions and changes by Lee Davison, from suggested ASCII routines
; in the KIM MicroChess programmers notes. That version is posted with
; the permission of Peter Jennings.
;
; VT100 version: Hans Otten, 2026. Version 2 has the screen of the
; MicroChess and Usurpator II VT100 versions:
;  - 80x24, dark squares with the checkerboard of the DEC graphics,
;    white pieces reversed, the player's side at the bottom
;  - moves are typed as e2e4 and checked: only legal moves are played
;  - castling (e1g1), en passant and promotion (Q, R, B or N, to a
;    piece that was captured, like the MicroChess VT100 version)
;  - check, checkmate and stalemate are shown for both sides
;  - a MicroChess pawn on the last rank becomes a captured piece of its
;    own (queen first); with none captured it stays a pawn, as in the
;    original
;  - the board is drawn once, then only changed squares
;  - a spinner shows that MicroChess is thinking
;
; The MicroChess engine is unchanged, apart from:
;  - FIX: the opening book. C (set up) has to put $CC in DIS1, DIS2 and
;    DIS3, as in the KIM-1 original: the book starts when DIS3 = $CC.
;    The ASCII version cleared DIS2 and DIS3, so the book was never used
;  - DIS1-3/BESTP/BESTV/BESTM at $CD-$CF instead of $F9-$FB, which
;    belong to the KIM-1 monitor (GETCH/OUTCH use $FD and $FE)
;  - CKMATE: LDX BMAXC (LDY in the simulator version)
;
; Start:    ORIGIN, KIM-1 in TTY mode, terminal 80x24 VT100
;
; Keys (upper or lower case):
;   e2e4 RET  your move            BS   back one key
;   N         new game, you play white
;   S         swap sides, MicroChess moves (at the start: MicroChess
;             plays white, with its opening book)
;   R         redraw the screen
;   Q         quit to the KIM-1 monitor
;
;***********************************************************************
;
;ORIGIN  .EQU    $2000        ;load address, RAM $2000-$33FF
ORIGIN .EQU    $0200        ;on a KIM-1 with 4K at $0400: RAM $0200-$13FF
;
; KIM-1 monitor
;
OUTCH   .EQU    $1EA0        ;print A on TTY, changes A
GETCH   .EQU    $1E5A        ;get char from TTY in A
                             ;(the KIM-1 echoes the character)
KIMMON  .EQU    $1C4F        ;monitor START
;
; page zero variables, MicroChess
;
BOARD   .EQU    $50
BK      .EQU    $60
PIECE   .EQU    $B0
SQUARE  .EQU    $B1
SP2     .EQU    $B2
SP1     .EQU    $B3
INCHEK  .EQU    $B4
STATE   .EQU    $B5
MOVEN   .EQU    $B6
OMOVE   .EQU    $DC
WCAP0   .EQU    $DD
COUNT   .EQU    $DE
BCAP2   .EQU    $DE
WCAP2   .EQU    $DF
BCAP1   .EQU    $E0
WCAP1   .EQU    $E1
BCAP0   .EQU    $E2
MOB     .EQU    $E3
MAXC    .EQU    $E4
CC      .EQU    $E5
PCAP    .EQU    $E6
BMOB    .EQU    $E3
BMAXC   .EQU    $E4
BCCX    .EQU    $E5          ;was BCC, a mnemonic
BMAXP   .EQU    $E6
XMAXC   .EQU    $E8
WMOB    .EQU    $EB
WMAXC   .EQU    $EC
WCC     .EQU    $ED
WMAXP   .EQU    $EE
PMOB    .EQU    $EF
PMAXC   .EQU    $F0
PCC     .EQU    $F1
PCP     .EQU    $F2
OLDKY   .EQU    $F3
BESTP   .EQU    $CF          ;was $FB (LED display on the KIM-1)
BESTV   .EQU    $CE          ;was $FA
BESTM   .EQU    $CD          ;was $F9
DIS1    .EQU    $CF          ;$F9-$FF are reserved by the KIM-1
DIS2    .EQU    $CE          ;monitor
DIS3    .EQU    $CD
;
; page zero, display
;
VPTR    .EQU    $DA          ;text pointer, 2 bytes
;
; page one: the stacks of MicroChess start at $01FF and $01C8 and stay
; above $0180
;
SQTAB   .EQU    $0100        ;$0100-$017F: the piece on each square
;
; screen layout
;
BCOL    .EQU    5            ;board: first column
BROW    .EQU    3            ;board: first row
PCOL    .EQU    52           ;panel: first column
VALX    .EQU    60           ;column of the values in the panel
ROWYOU  .EQU    6            ;row of "You" (colour)
ROWLAS  .EQU    9            ;row of "You" (last move)
ROWMOV  .EQU    12           ;row of "Move"
ROWKEY  .EQU    15           ;row of "Key"
ROWST   .EQU    16           ;row of the status text
;
;***********************************************************************
;
        .ORG    ORIGIN
;
START   LDX     #$FF
        TXS
        CLD
        JSR     NEWVT        ;a new game, the player has white
        JMP     VTMAIN
;
;----------------------------------------------------------------------
; CHESS: MicroChess has made its move (GO ends with JMP CHESS)
;----------------------------------------------------------------------
;
CHESS   LDX     #$FF
        TXS
        CLD
        LDA     VMODE
        CMP     #$01         ;MicroChess was thinking?
        BEQ     CH1
        JMP     VTMAIN
CH1     JSR     CPROMO       ;a pawn on the last rank
        JSR     WHATMV       ;which move did it make?
        LDA     #$00
        STA     VMODE        ;now the player
        STA     STATUS
        LDA     #$10         ;can the player move?
        JMP     ENDCHK
;
;----------------------------------------------------------------------
; VTMAIN: the player's turn
;----------------------------------------------------------------------
;
VTMAIN  LDX     #$FF
        TXS
        CLD
        LDA     #$C8         ;move stack, as in the original
        STA     SP2
        LDA     #$00
        STA     ENTN
        JSR     MKTAB
VM1     JSR     SHOWB        ;update the board
        JSR     SHOWP        ;and the panel
VMKEY   JSR     UPMOVE       ;the move being typed
        JSR     VKEY
        CMP     #'N'
        BNE     VM2
        JSR     NEWVT
        JMP     VTMAIN
VM2     CMP     #'R'
        BNE     VM3
        JSR     SCRINI
        JMP     VM1
VM3     CMP     #'Q'
        BNE     VM5
        LDX     #SCLS-STRS
        JSR     PUTS
        JMP     KIMMON
VM5     LDX     VMODE        ;game over: no more moves
        BEQ     VM6
        JMP     BADKEY
VM6     CMP     #'S'
        BNE     VM7
        JMP     SWAP
VM7     CMP     #$0D
        BNE     VM8
        JMP     ENTER
VM8     JMP     INPUT
;
BADKEY  LDA     #$07         ;BEL
        JSR     COUT
        JMP     VMKEY
;
;----------------------------------------------------------------------
; GOVER: the game is over, A = status text
;----------------------------------------------------------------------
;
GOVER   STA     STATUS
        LDA     #$02
        STA     VMODE
        JMP     VTMAIN
;
;----------------------------------------------------------------------
; NEWGAM: the board as C (set up) in the original: MicroChess plays
; white, the opening book starts
;----------------------------------------------------------------------
;
NEWGAM  LDX     #$1F         ;32 pieces
NG1     LDA     SETW,X
        STA     BOARD,X
        DEX
        BPL     NG1
        LDA     #$FF         ;MicroChess white
        STA     COLOUR
        LDX     #$1B         ;the opening book
        STX     OMOVE
        LDA     #$CC         ;FIX: CCC CC CC as in the KIM-1 original,
        STA     DIS1         ;the book starts with DIS3 = $CC
        STA     DIS2
        STA     DIS3
        RTS
;
;----------------------------------------------------------------------
; NEWVT: a new game, the player has white
;----------------------------------------------------------------------
;
NEWVT   JSR     NEWGAM
        LDA     #$FF         ;E: exchange the sides
        EOR     COLOUR
        STA     COLOUR
        JSR     REVERSE
        JSR     MKTAB
        LDA     #$00
        STA     VMODE
        STA     STATUS
        LDX     #31
NV1     STA     MOVED,X      ;nothing moved yet
        DEX
        BPL     NV1
        LDA     #$01
        STA     MOVNO
        LDA     #$FF
        STA     EPT          ;no en passant
        STA     LPF          ;no moves yet
        STA     LCF
        STA     FRESH        ;a new game
        JMP     SCRINI
;
;----------------------------------------------------------------------
; SWAP: the S key. MicroChess takes the player's pieces and moves
;----------------------------------------------------------------------
;
SWAP    LDA     FRESH        ;no move made yet?
        BEQ     SW1
        JSR     NEWGAM       ;MicroChess plays white, with its book
        JMP     SW3
SW1     LDA     #$FF         ;exchange the sides
        EOR     COLOUR
        STA     COLOUR
        JSR     REVERSE
        LDA     #$FF
        STA     OMOVE        ;not in the book any more
        LDX     #$0F         ;the moved flags change sides too
SW2     LDA     MOVED,X
        LDY     MOVED+$10,X
        STA     MOVED+$10,X
        TYA
        STA     MOVED,X
        DEX
        BPL     SW2
SW3     JSR     MKTAB
        LDA     #$FF
        STA     EPT
        STA     LPF
        STA     LCF
        JSR     LABELS       ;the board turns
        JMP     THINKQ
;
;----------------------------------------------------------------------
; INPUT: the move is typed as e2e4 in ENTBUF, ENTN counts the keys
;----------------------------------------------------------------------
;
INPUT   CMP     #$08         ;BS
        BEQ     IN0
        CMP     #$5F         ;DEL (changed by VKEY)
        BEQ     IN0
        CMP     #$1B         ;ESC
        BNE     IN1
IN0     LDX     ENTN
        BEQ     IN9
        DEC     ENTN
        JMP     INOK
IN1     LDX     ENTN
        CPX     #$04         ;a whole move typed: start again
        BNE     IN2
        LDX     #$00
IN2     STA     TMP
        TXA
        AND     #$01
        BNE     IN3
        LDA     TMP          ;a letter A-H
        CMP     #'A'
        BCC     IN9
        CMP     #'I'
        BCS     IN9
        BCC     IN4
IN3     LDA     TMP          ;a digit 1-8
        CMP     #'1'
        BCC     IN9
        CMP     #'9'
        BCS     IN9
IN4     STA     ENTBUF,X
        INX
        STX     ENTN
INOK    LDA     STATUS       ;"not possible" goes away
        CMP     #STILL-STTAB
        BNE     INOK1
        LDA     #$00
        STA     STATUS
        JSR     SHOWST
INOK1   JMP     VMKEY
IN9     JMP     BADKEY
;
;----------------------------------------------------------------------
; ENTER: RETURN, check and make the player's move
;----------------------------------------------------------------------
;
ENTER   LDA     ENTN
        CMP     #$04
        BNE     IN9
        LDX     #$00         ;from square
        JSR     TYPSQ
        STA     LF
        LDX     #$02         ;to square
        JSR     TYPSQ
        STA     LT
        LDA     #$10         ;the player's side
        STA     LSIDE
        JSR     MKTAB
        JSR     LEGAL
        BCS     EN1
        LDA     #STILL-STTAB ;not possible
        STA     STATUS
        LDA     #$07
        JSR     COUT
        JMP     VTMAIN
EN1     LDA     #$00
        STA     PROIDX
        LDA     LTYPE        ;a pawn to the last rank?
        CMP     #$08
        BCC     EN5
        LDA     LT
        AND     #$70
        BNE     EN5
        LDX     #$17         ;any captured piece?
EN2     LDA     BOARD,X
        CMP     #$CC
        BEQ     EN3
        DEX
        CPX     #$11
        BCS     EN2
        LDA     #STNOP-STTAB ;no: not possible
        STA     STATUS
        JMP     VTMAIN
EN3     LDA     #STPRO-STTAB ;ask for the piece
        STA     STATUS
        JSR     SHOWST
EN3A    JSR     VKEY
        LDX     #$03
EN3B    CMP     PROKEY,X
        BEQ     EN3C
        DEX
        BPL     EN3B
        BMI     EN3E
EN3C    LDA     PROFST,X     ;first index of this piece
        TAX
EN3D    LDA     BOARD,X      ;captured?
        CMP     #$CC
        BEQ     EN4
        INX
        TXA
        AND     #$01         ;Q: one, R B N: two
        BEQ     EN3E
        CPX     #$18
        BCC     EN3D
EN3E    LDA     #$07         ;not possible: BEL
        JSR     COUT
        JMP     EN3A
EN4     STX     PROIDX
EN5     LDA     #$00
        STA     STATUS
        STA     ENTN
        JSR     DOMOVE       ;make the move
        LDA     #$00         ;can MicroChess move?
        JMP     ENDCHK
;
;----------------------------------------------------------------------
; ENDCHK: can side A ($00 MicroChess, $10 player) move? If not: mate
; or stalemate. Then MicroChess thinks, or the player
;----------------------------------------------------------------------
;
ENDCHK  STA     LSIDE
        JSR     MKTAB
        JSR     ANYMOV
        BCS     EC3
        JSR     KINCHK       ;no moves: in check?
        BCC     EC1
        LDA     #STLOS-STTAB ;the player is mated
        LDX     LSIDE
        BNE     EC2
        LDA     #STWIN-STTAB ;MicroChess is mated
        BNE     EC2
EC1     LDA     #STPAT-STTAB ;stalemate
EC2     JMP     GOVER
EC3     LDA     LSIDE
        BEQ     THINKQ
        JSR     KINCHK       ;the player is in check?
        BCC     EC4
        LDA     #STCHK-STTAB
        STA     STATUS
EC4     JMP     VTMAIN
;
;----------------------------------------------------------------------
; THINKQ: MicroChess makes its move: P in the original. GO ends with
; JMP CHESS, or returns when MicroChess gives up
;----------------------------------------------------------------------
;
THINKQ  LDA     #$00
        STA     FRESH
        JSR     MKTAB
        LDX     #$1F         ;save the squares of the pieces
TQ1     LDA     BOARD,X
        STA     SNAP,X
        DEX
        BPL     TQ1
        JSR     SHOWB
        LDA     #$00
        STA     STATUS
        JSR     SHOWST
        JSR     BUSY
        LDA     #$01
        STA     VMODE
        LDA     #$C8         ;move stack
        STA     SP2
        JSR     GO
        LDA     #STRES-STTAB ;no move: MicroChess resigns
        JMP     GOVER
;
;----------------------------------------------------------------------
; DOMOVE: make the player's move LF - LT with MicroChess MOVE, castling
; and en passant as two moves, promotion: a captured piece comes back
;----------------------------------------------------------------------
;
DOMOVE  LDA     LIDX
        AND     #$0F
        BNE     DM1
        LDA     LT           ;the king two squares: castling
        SEC
        SBC     LF
        CMP     #$02
        BEQ     DMKS
        CMP     #$FE
        BNE     DM3
        LDA     LF           ;the rook from the corner to the square
        AND     #$70         ;the king passed
        STA     MVF
        LDA     LF
        SEC
        SBC     #$01
        BNE     DMCA         ;(JMP)
DMKS    LDA     LF
        ORA     #$07
        STA     MVF
        LDA     LF
        CLC
        ADC     #$01
DMCA    STA     MVT
        JSR     MOVPC        ;the king
        LDA     MVF
        STA     LF
        LDA     MVT
        STA     LT
        JMP     DM3          ;then the rook
DM1     LDA     EPV          ;en passant: first take the pawn
        BMI     DM3
        LDA     LT
        PHA
        LDA     EPV
        STA     LT
        JSR     MOVPC
        LDA     EPV
        STA     LF
        PLA
        STA     LT
DM3     JSR     MOVPC        ;the move
        LDX     PROIDX       ;promotion?
        BEQ     DM4
        LDA     LT           ;the piece to the square
        STA     BOARD,X
        LDA     #$01         ;a new piece: no castling with it
        STA     MOVED,X
        LDX     LIDX         ;the pawn off the board
        LDA     #$CC
        STA     BOARD,X
        JSR     MKTAB
DM4     LDA     #$FF
        STA     EPT
        LDA     LT           ;the to square, for the opening book
        STA     DIS3
        LDX     LTYPE        ;remember the move for the panel
        LDA     PTYPE,X
        STA     LPP
        LDA     LTYPE+1
        STA     LPF
        LDA     LTYPE+2
        STA     LPT
        LDA     COLOUR       ;black moved: next move number
        BEQ     DM5
        INC     MOVNO
DM5     RTS
;
;  MOVPC: move the piece on LF to LT (capture what is there)
;
MOVPC   JSR     MKTAB
        LDX     LF
        LDA     SQTAB,X
        STA     PIECE
        TAX
        LDA     #$01         ;it has moved
        STA     MOVED,X
        LDA     LT
        STA     SQUARE
        LDA     #$C8
        STA     SP2
        JSR     MOVE
        JMP     MKTAB
;
;----------------------------------------------------------------------
; MKTAB: the square table SQTAB, the piece (0-31) on each square, $FF
; empty. Captured pieces ($CC, or $AB after REVERSE) are set to $CC
;----------------------------------------------------------------------
;
MKTAB   LDA     #$FF
        LDX     #$7F
MK1     STA     SQTAB,X
        DEX
        BPL     MK1
        LDX     #$1F
MK2     LDA     BOARD,X
        TAY
        AND     #$88
        BEQ     MK3
        LDA     #$CC         ;captured
        STA     BOARD,X
        BNE     MK4
MK3     TXA
        STA     SQTAB,Y
MK4     DEX
        BPL     MK2
        RTS
;
;----------------------------------------------------------------------
; CPROMO: a pawn of MicroChess on the last rank becomes a captured
; piece of its own, the queen first
;----------------------------------------------------------------------
;
CPROMO  JSR     MKTAB
        LDX     #$0F
CP1     LDA     BOARD,X      ;a pawn on rank 7?
        CMP     #$CC
        BEQ     CP4
        AND     #$70
        CMP     #$70
        BNE     CP4
        LDY     #$01         ;a captured piece: Q R R B B N N
CP2     LDA     BOARD,Y
        CMP     #$CC
        BEQ     CP3
        INY
        CPY     #$08
        BCC     CP2
        BCS     CP4          ;none: it stays a pawn
CP3     LDA     BOARD,X
        STA     BOARD,Y
        LDA     #$CC
        STA     BOARD,X
CP4     DEX
        CPX     #$08
        BCS     CP1
        JMP     MKTAB
;
;----------------------------------------------------------------------
; WHATMV: find the move MicroChess made, compare with SNAP
;----------------------------------------------------------------------
;
WHATMV  LDA     #$FF
        STA     EPT
        STA     LCF
        LDX     #$0F
WM1     LDA     BOARD,X      ;a piece of MicroChess that moved
        CMP     SNAP,X
        BEQ     WM3
        CMP     #$CC         ;a pawn that became a piece
        BEQ     WM3
        LDA     #$01
        STA     MOVED,X
        LDA     SNAP,X
        CMP     #$CC         ;a piece back: promotion
        BEQ     WM3
        STX     LCP
        STA     LCF
        LDA     BOARD,X
        STA     LCT
WM3     DEX
        BPL     WM1
        LDX     #$0F         ;a promotion: from the pawn's square
WM4     LDA     SNAP,X
        CMP     #$CC
        BNE     WM5
        LDA     BOARD,X
        CMP     #$CC
        BEQ     WM5
        STA     LCT          ;the new piece
WM5     DEX
        BPL     WM4
        LDX     #$0F
WM6     LDA     BOARD,X      ;the pawn went off the board
        CMP     #$CC
        BNE     WM7
        LDA     SNAP,X
        CMP     #$CC
        BEQ     WM7
        CPX     #$08
        BCC     WM7
        STA     LCF
        STX     LCP
WM7     DEX
        BPL     WM6
        LDA     LCP          ;a pawn two squares forward?
        CMP     #$08
        BCC     WM8
        LDA     LCT
        SEC
        SBC     LCF
        CMP     #$20
        BNE     WM8
        LDA     LCF          ;en passant square for the player
        CLC
        ADC     #$10
        STA     EPT
WM8     LDA     LCP
        AND     #$0F
        TAX
        LDA     PTYPE,X
        STA     LCP
        LDA     COLOUR       ;black moved: next move number
        BNE     WM9
        INC     MOVNO
WM9     RTS
;
;***********************************************************************
;
;       THE MICROCHESS ENGINE
;
;***********************************************************************
;
;       THE ROUTINE JANUS DIRECTS THE
;       ANALYSIS BY DETERMINING WHAT
;       SHOULD OCCUR AFTER EACH MOVE
;       GENERATED BY GNM
;
JANUS   LDX     STATE
        BMI     NOCOUNT
;
;       THIS ROUTINE COUNTS OCCURRENCES
;       IT DEPENDS UPON STATE TO INDEX
;       THE CORRECT COUNTERS
;
COUNTS  LDA     PIECE
        BEQ     OVER         ;IF STATE=8
        CPX     #$08         ;DO NOT COUNT
        BNE     OVER         ;BLK MAX CAP
        CMP     BMAXP        ;MOVES FOR
        BEQ     XRT          ;WHITE
;
OVER    INC     MOB,X        ;MOBILITY
        CMP     #$01         ;+ QUEEN
        BNE     NOQ          ;FOR TWO
        INC     MOB,X
;
NOQ     BVC     NOCAP
        LDY     #$0F         ;CALCULATE
        LDA     SQUARE       ;POINTS
ELOOP   CMP     BK,Y         ;CAPTURED
        BEQ     FOUN         ;BY THIS
        DEY                  ;MOVE
        BPL     ELOOP
FOUN    LDA     POINTS,Y
        CMP     MAXC,X
        BCC     LESS         ;SAVE IF
        STY     PCAP,X       ;BEST THIS
        STA     MAXC,X       ;STATE
;
LESS    CLC
        PHP                  ;ADD TO
        ADC     CC,X         ;CAPTURE
        STA     CC,X         ;COUNTS
        PLP
;
NOCAP   CPX     #$04
        BEQ     ON4
        BMI     TREE         ;(=00 ONLY)
XRT     RTS
;
;       GENERATE FURTHER MOVES FOR COUNT
;       AND ANALYSIS
;
ON4     LDA     XMAXC        ;SAVE ACTUAL
        STA     WCAP0        ;CAPTURE
        LDA     #$00         ;STATE=0
        STA     STATE
        JSR     MOVE         ;GENERATE
        JSR     REVERSE      ;IMMEDIATE
        JSR     GNMZ         ;REPLY MOVES
        JSR     REVERSE
;
        LDA     #$08         ;STATE=8
        STA     STATE        ;GENERATE
        JSR     GNM          ;CONTINUATION
        JSR     UMOVE        ;MOVES
;
        JMP     STRATGY      ;FINAL EVALUATION
NOCOUNT CPX     #$F9
        BNE     TREE
;
;       DETERMINE IF THE KING CAN BE
;       TAKEN, USED BY CHKCHK
;
        LDA     BK           ;IS KING
        CMP     SQUARE       ;IN CHECK?
        BNE     RETJ         ;SET INCHEK=0
        LDA     #$00         ;IF IT IS
        STA     INCHEK
RETJ    RTS
;
;       IF A PIECE HAS BEEN CAPTURED BY
;       A TRIAL MOVE, GENERATE REPLIES &
;       EVALUATE THE EXCHANGE GAIN/LOSS
;
TREE    BVC     RETJ         ;NO CAP
        LDY     #$07         ;(PIECES)
        LDA     SQUARE
LOOPX   CMP     BK,Y
        BEQ     FOUNX
        DEY
        BEQ     RETJ         ;(KING)
        BPL     LOOPX        ;SAVE
FOUNX   LDA     POINTS,Y     ;BEST CAP
        CMP     BCAP0,X      ;AT THIS
        BCC     NOMAX        ;LEVEL
        STA     BCAP0,X
NOMAX   DEC     STATE
        LDA     #$FB         ;IF STATE=FB
        CMP     STATE        ;TIME TO TURN
        BEQ     UPTREE       ;AROUND
        JSR     GENRM        ;GENERATE FURTHER
UPTREE  INC     STATE        ;CAPTURES
        RTS
;
DISP3   LDA     DIS3         ;get position
        .BYTE   $2C          ;make next LDA into BIT xxxx
DISP2   LDA     DIS2         ;get position
        LDX     #$1F
SEARCH  CMP     BOARD,X      ;compare with this piece's position
;       LDA     BOARD,X
;       CMP     DIS2
        BEQ     HERE         ;DISPLAY
        DEX                  ;PIECE AT
        BPL     SEARCH       ;FROM
        LDX     #$BB         ;blank square if no matching piece
HERE    STX     DIS1         ;SQUARE
        STX     PIECE
        RTS
;
;       GENERATE ALL MOVES FOR ONE
;       SIDE, CALL JANUS AFTER EACH
;       ONE FOR NEXT STEP
;
GNMZ    LDX     #$10         ;CLEAR
GNMX    LDA     #$00         ;COUNTERS
CLEAR   STA     COUNT,X
        DEX
        BPL     CLEAR
;
GNM     LDA     #$10         ;SET UP
        STA     PIECE        ;PIECE
NEWP    DEC     PIECE        ;NEW PIECE
        BPL     NEX          ;ALL DONE?
        RTS                  ;-YES
;
NEX     JSR     RESET        ;READY
        LDY     PIECE        ;GET PIECE
        LDX     #$08
        STX     MOVEN        ;COMMON START
        CPY     #$08         ;WHAT IS IT?
        BPL     PAWN         ;PAWN
        CPY     #$06
        BPL     KNIGHT       ;KNIGHT
        CPY     #$04
        BPL     BISHOP       ;BISHOP
        CPY     #$01
        BEQ     QUEEN        ;QUEEN
        BPL     ROOK         ;ROOK
;
KING    JSR     SNGMV        ;MUST BE KING!
        BNE     KING         ;MOVES
        BEQ     NEWP         ;8 TO 1
QUEEN   JSR     LINE
        BNE     QUEEN        ;MOVES
        BEQ     NEWP         ;8 TO 1
;
ROOK    LDX     #$04
        STX     MOVEN        ;MOVES
AGNR    JSR     LINE         ;4 TO 1
        BNE     AGNR
        BEQ     NEWP
;
BISHOP  JSR     LINE
        LDA     MOVEN        ;MOVES
        CMP     #$04         ;8 TO 5
        BNE     BISHOP
        BEQ     NEWP
;
KNIGHT  LDX     #$10
        STX     MOVEN        ;MOVES
AGNN    JSR     SNGMV        ;16 TO 9
        LDA     MOVEN
        CMP     #$08
        BNE     AGNN
        BEQ     NEWP
;
PAWN    LDX     #$06
        STX     MOVEN
P1      JSR     CMOVE        ;RIGHT CAP?
        BVC     P2
        BMI     P2
        JSR     JANUS        ;YES
P2      JSR     RESET
        DEC     MOVEN        ;LEFT CAP?
        LDA     MOVEN
        CMP     #$05
        BEQ     P1
P3      JSR     CMOVE        ;AHEAD
        BVS     NEWP         ;ILLEGAL
        BMI     NEWP
        JSR     JANUS
        LDA     SQUARE       ;GETS TO
        AND     #$F0         ;3RD RANK?
        CMP     #$20
        BEQ     P3           ;DO DOUBLE
        JMP     NEWP
;
;       CALCULATE SINGLE STEP MOVES
;       FOR K,N
;
SNGMV   JSR     CMOVE        ;CALC MOVE
        BMI     ILL1         ;-IF LEGAL
        JSR     JANUS        ;-EVALUATE
ILL1    JSR     RESET
        DEC     MOVEN
        RTS
;
;       CALCULATE ALL MOVES DOWN A
;       STRAIGHT LINE FOR Q,B,R
;
LINE    JSR     CMOVE        ;CALC MOVE
        BCC     OVL          ;NO CHK
        BVC     LINE         ;NOCAP
OVL     BMI     ILL          ;RETURN
        PHP
        JSR     JANUS        ;EVALUATE POSN
        PLP
        BVC     LINE         ;NOT A CAP
ILL     JSR     RESET        ;LINE STOPPED
        DEC     MOVEN        ;NEXT DIR
        RTS
;
;       EXCHANGE SIDES FOR REPLY
;       ANALYSIS
;
REVERSE LDX     #$0F
ETC     SEC
        LDY     BK,X         ;SUBTRACT
        LDA     #$77         ;POSITION
        SBC     BOARD,X      ;FROM 77
        STA     BK,X
        STY     BOARD,X      ;AND
        SEC
        LDA     #$77         ;EXCHANGE
        SBC     BOARD,X      ;PIECES
        STA     BOARD,X
        DEX
        BPL     ETC
        RTS
;
;       CMOVE CALCULATES THE TO SQUARE
;       USING SQUARE AND THE MOVE
;       TABLE,  FLAGS SET AS FOLLOWS:
;       N - ILLEGAL MOVE
;       V - CAPTURE (LEGAL UNLESS IN CH)
;       C - ILLEGAL BECAUSE OF CHECK
;       [MY THANKS TO JIM BUTTERFIELD
;       WHO WROTE THIS MORE EFFICIENT
;       VERSION OF CMOVE]
;
CMOVE   LDA     SQUARE       ;GET SQUARE
        LDX     MOVEN        ;MOVE POINTER
        CLC
        ADC     MOVEX,X      ;MOVE LIST
        STA     SQUARE       ;NEW POS'N
        AND     #$88
        BNE     ILLEGAL      ;OFF BOARD
        LDA     SQUARE
;
        LDX     #$20
LOOP    DEX                  ;IS TO
        BMI     NO           ;SQUARE
        CMP     BOARD,X      ;OCCUPIED?
        BNE     LOOP
;
        CPX     #$10         ;BY SELF?
        BMI     ILLEGAL
;
        LDA     #$7F         ;MUST BE CAP!
        ADC     #$01         ;SET V FLAG
        BVS     SPX          ;(JMP)
;
NO      CLV                  ;NO CAPTURE
;
SPX     LDA     STATE        ;SHOULD WE
        BMI     RETL         ;DO THE
        CMP     #$08         ;CHECK CHECK?
        BPL     RETL
;
;       CHKCHK REVERSES SIDES
;       AND LOOKS FOR A KING
;       CAPTURE TO INDICATE
;       ILLEGAL MOVE BECAUSE OF
;       CHECK   SINCE THIS IS
;       TIME CONSUMING, IT IS NOT
;       ALWAYS DONE
;
CHKCHK  PHA                  ;STATE
        PHP
        LDA     #$F9
        STA     STATE        ;GENERATE
        STA     INCHEK       ;ALL REPLY
        JSR     MOVE         ;MOVES TO
        JSR     REVERSE      ;SEE IF KING
        JSR     GNM          ;IS IN
        JSR     RUM          ;CHECK
        PLP
        PLA
        STA     STATE
        LDA     INCHEK
        BMI     RETL         ;NO - SAFE
        SEC                  ;YES - IN CHK
        LDA     #$FF
        RTS
;
RETL    CLC                  ;LEGAL
        LDA     #$00         ;RETURN
        RTS
;
ILLEGAL LDA     #$FF
        CLC                  ;ILLEGAL
        CLV                  ;RETURN
        RTS
;
;       REPLACE PIECE ON CORRECT SQUARE
;
RESET   LDX     PIECE        ;GET LOGAT
        LDA     BOARD,X      ;FOR PIECE
        STA     SQUARE       ;FROM BOARD
        RTS
;
GENRM   JSR     MOVE         ;MAKE MOVE
GENR2   JSR     REVERSE      ;REVERSE BOARD
        JSR     GNM          ;GENERATE MOVES
RUM     JSR     REVERSE      ;REVERSE BACK
;
;       ROUTINE TO UNMAKE A MOVE MADE BY
;       MOVE
;
UMOVE   TSX                  ;UNMAKE MOVE
        STX     SP1
        LDX     SP2          ;EXCHANGE
        TXS                  ;STACKS
        PLA                  ;MOVEN
        STA     MOVEN
        PLA                  ;CAPTURED
        STA     PIECE        ;PIECE
        TAX
        PLA                  ;FROM SQUARE
        STA     BOARD,X
        PLA                  ;PIECE
        TAX
        PLA                  ;TO SOUARE
        STA     SQUARE
        STA     BOARD,X
        JMP     STRV
;
;       THIS ROUTINE MOVES PIECE
;       TO SQUARE, PARAMETERS
;       ARE SAVED IN A STACK TO UNMAKE
;       THE MOVE LATER
;
MOVE    TSX
        STX     SP1          ;SWITCH
        LDX     SP2          ;STACKS
        TXS
        LDA     SQUARE
        PHA                  ;TO SQUARE
        TAY
        LDX     #$1F
CHECK   CMP     BOARD,X      ;CHECK FOR
        BEQ     TAKE         ;CAPTURE
        DEX
        BPL     CHECK
TAKE    LDA     #$CC
        STA     BOARD,X
        TXA                  ;CAPTURED
        PHA                  ;PIECE
        LDX     PIECE
        LDA     BOARD,X
        STY     BOARD,X      ;FROM
        PHA                  ;SQUARE
        TXA
        PHA                  ;PIECE
        LDA     MOVEN
        PHA                  ;MOVEN
STRV    TSX
        STX     SP2          ;SWITCH
        LDX     SP1          ;STACKS
        TXS                  ;BACK
        RTS
;
;       CONTINUATION OF SUB STRATGY
;       -CHECKS FOR CHECK OR CHECKMATE
;       AND ASSIGNS VALUE TO MOVE
;
CKMATE  LDX     BMAXC        ;CAN BLK CAP (was LDY in the simulator version)
        CPX     POINTS       ;MY KING?
        BNE     NOCHEK
        LDA     #$00         ;GULP!
        BEQ     RETV         ;DUMB MOVE!
;
NOCHEK  LDX     BMOB         ;IS BLACK
        BNE     RETV         ;UNABLE TO
        LDX     WMAXP        ;MOVE AND
        BNE     RETV         ;KING IN CH?
        LDA     #$FF         ;YES! MATE
;
RETV    LDX     #$04         ;RESTORE
        STX     STATE        ;STATE=4
;
;       THE VALUE OF THE MOVE (IN ACCU)
;       IS COMPARED TO THE BEST MOVE AND
;       REPLACES IT IF IT IS BETTER
;
PUSH    CMP     BESTV        ;IS THIS BEST
        BCC     RETP         ;MOVE SO FAR?
        BEQ     RETP
        STA     BESTV        ;YES!
        LDA     PIECE        ;SAVE IT
        STA     BESTP
        LDA     SQUARE
        STA     BESTM        ;FLASH DISPLAY
;
;       MicroChess is thinking: turn the spinner every 8 moves
;       evaluated (output is slow on a KIM-1 TTY, so do not
;       redraw more than needed)
;
RETP    INC     SPIN         ;count
        LDA     SPIN
        AND     #$07         ;every 8th time
        BNE     RETP1
        LDA     #VALX        ;at the key prompt
        STA     CURX
        LDA     #ROWKEY
        STA     CURY
        JSR     GOTO
        LDA     SPIN         ;next spinner character
        LSR     A
        LSR     A
        LSR     A
        AND     #$03
        TAX
        LDA     SPINCH,X
        JMP     COUT
RETP1   RTS
;
;       MAIN PROGRAM TO PLAY CHESS
;       PLAY FROM OPENING OR THINK
;
;       (the KIM-1 original keeps OPNING in page zero below OMOVE and
;       reads it with X = $FF, $FE ...; here OPNING is a normal table,
;       C sets OMOVE to its last index $1B and $FF ends the book)
;
GO      LDX     OMOVE        ;OPENING?
        BMI     NOOPEN       ;-NO     *ADD CHANGE FROM BPL
        LDA     DIS3         ;-YES WAS
        CMP     OPNING,X     ;OPPONENT'S
        BNE     OPEND        ;MOVE OK?
        DEX
        LDA     OPNING,X     ;GET NEXT
        STA     DIS1         ;CANNED
        DEX                  ;OPENING MOVE
        LDA     OPNING,X
        STA     DIS3         ;DISPLAY IT
        DEX
        STX     OMOVE        ;MOVE IT
        BNE     MV2          ;(JMP)
;
OPEND   LDA     #$FF         ;*ADD - STOP CANNED MOVES
        STA     OMOVE        ;FLAG OPENING
NOOPEN  LDX     #$0C         ;FINISHED
        STX     STATE        ;STATE=C
        STX     BESTV        ;CLEAR BESTV
        LDX     #$14         ;GENERATE P
        JSR     GNMX         ;MOVES
;
        LDX     #$04         ;STATE=4
        STX     STATE        ;GENERATE AND
        JSR     GNMZ         ;TEST AVAILABLE
;
;       MOVES
;
        LDX     BESTV        ;GET BEST MOVE
        CPX     #$0F         ;IF NONE
        BCC     MATE         ;OH OH!
;
MV2     LDX     BESTP        ;MOVE
        LDA     BOARD,X      ;THE
        STA     BESTV        ;BEST
        STX     PIECE        ;MOVE
        LDA     BESTM
        STA     SQUARE       ;AND DISPLAY
        JSR     MOVE         ;IT
;
        JSR     DISP3        ;piece into display
;
        JMP     CHESS
;
MATE    LDA     #$FF         ;RESIGN
        RTS                  ;OR STALEMATE
;
;       THE FOLLOWING SUBROUTINE ASSIGNS
;       A VALUE TO THE MOVE UNDER
;       CONSIDERATION AND RETURNS IT IN
;       THE ACCUMULATOR
;
STRATGY CLC
        LDA     #$80
        ADC     WMOB         ;PARAMETERS
        ADC     WMAXC        ;WITH WEIGHT
        ADC     WCC          ;OF 0.25
        ADC     WCAP1
        ADC     WCAP2
        SEC
        SBC     PMAXC
        SBC     PCC
        SBC     BCAP0
        SBC     BCAP1
        SBC     BCAP2
        SBC     PMOB
        SBC     BMOB
        BCS     POS          ;UNDERFLOW
        LDA     #$00         ;PREVENTION
POS     LSR     A
        CLC                  ;**************
        ADC     #$40
        ADC     WMAXC        ;PARAMETERS
        ADC     WCC          ;WITH WEIGHT
        SEC                  ;OF 0.5
        SBC     BMAXC
        LSR     A            ;**************
        CLC
        ADC     #$90
        ADC     WCAP0        ;PARAMETERS
        ADC     WCAP0        ;WITH WEIGHT
        ADC     WCAP0        ;OF 1.0
        ADC     WCAP0
        ADC     WCAP1
        SEC                  ;[UNDER OR OVER-
        SBC     BMAXC        ;FLOW MAY OCCUR
        SBC     BMAXC        ;FROM THIS
        SBC     BCCX         ;SECTION]
        SBC     BCCX
        SBC     BCAP1
        LDX     SQUARE       ;***************
        CPX     #$33
        BEQ     POSN         ;POSITION
        CPX     #$34         ;BONUS FOR
        BEQ     POSN         ;MOVE TO
        CPX     #$22         ;CENTRE
        BEQ     POSN         ;OR
        CPX     #$25         ;OUT OF
        BEQ     POSN         ;BACK RANK
        LDX     PIECE
        BEQ     NOPOSN
        LDY     BOARD,X
        CPY     #$10
        BPL     NOPOSN
POSN    CLC
        ADC     #$02
NOPOSN  JMP     CKMATE       ;CONTINUE
;----------------------------------------------------------------------
; LEGAL: is the move LF - LT legal for side LSIDE ($00 MicroChess, $10
; player)? Carry set if it is. SQTAB must be up to date.
; Gives LIDX (piece), LTYPE (piece number 0-15, then LF, LT), EPV
; (square of a pawn taken en passant, else FF)
;----------------------------------------------------------------------
;
LEGAL   LDA     #$FF
        STA     EPV
        LDA     LF
        ORA     LT
        AND     #$88
        BNE     LGNO
        LDX     LF
        LDA     SQTAB,X      ;the piece
        BMI     LGNO
        STA     LIDX
        AND     #$10
        CMP     LSIDE        ;of this side?
        BNE     LGNO
        LDA     LIDX
        AND     #$0F
        STA     LTYPE
        LDA     LF
        STA     LTYPE+1
        LDA     LT
        STA     LTYPE+2
        LDX     LT
        LDA     SQTAB,X      ;own piece on the to square?
        BMI     LG1
        AND     #$10
        CMP     LSIDE
        BEQ     LGNO
LG1     LDA     LT
        SEC
        SBC     LF
        STA     LDIF
        LDX     LTYPE
        BEQ     LGK
        CPX     #$01
        BEQ     LGQ
        CPX     #$04
        BCC     LGR
        CPX     #$06
        BCC     LGB
        CPX     #$08
        BCC     LGN
        JMP     LGP
LGNO    CLC
        RTS
;
LGQ     LDY     #$07         ;queen: 8 directions
        BNE     LGL
LGR     LDY     #$03         ;rook: 4 directions
        BNE     LGL
LGB     LDY     #$07         ;bishop: the diagonal ones
LGB1    JSR     LINEOK
        BCS     LGSAFE
        DEY
        CPY     #$03
        BNE     LGB1
        BEQ     LGNO
LGL     JSR     LINEOK
        BCS     LGSAFE
        DEY
        BPL     LGL
        BMI     LGNO
;
LGN     LDY     #$07         ;knight
LGN1    LDA     KNDIR,Y
        CMP     LDIF
        BEQ     LGSAFE
        DEY
        BPL     LGN1
        BMI     LGNO
;
LGK     LDY     #$07         ;king
LGK1    LDA     DIRS,Y
        CMP     LDIF
        BEQ     LGSAFE
        DEY
        BPL     LGK1
        LDA     LDIF         ;castling?
        CMP     #$02
        BEQ     LGK2
        CMP     #$FE
        BNE     LGNO
LGK2    JMP     CASTCK
;
LGSAFE  JMP     SAFE
LGNOP   CLC                  ;not legal
        RTS
;
LGP     LDA     #$10         ;pawn: forward is +$10 for MicroChess,
        LDX     LSIDE        ;-$10 for the player
        BEQ     LGP1
        LDA     #$F0
LGP1    STA     FWD
        LDX     LT
        CMP     LDIF         ;one square forward
        BNE     LGP2
        LDA     SQTAB,X
        BPL     LGNOP
        BMI     LGSAFE
LGP2    ASL     A            ;two squares forward
        CMP     LDIF
        BNE     LGP3
        LDA     SQTAB,X
        BPL     LGNOP
        LDA     LF           ;from the second rank
        CLC
        ADC     FWD
        TAX
        LDA     SQTAB,X
        BPL     LGNOP
        LDA     LF
        AND     #$70
        LDX     LSIDE
        BEQ     LGP2A
        CMP     #$60
        BEQ     LGSAFE
        BNE     LGNOP
LGP2A   CMP     #$10
        BEQ     LGSAFE
        BNE     LGNOP
LGP3    LDA     FWD          ;capture: forward and one to the side
        SEC
        SBC     #$01
        CMP     LDIF
        BEQ     LGP4
        CLC
        ADC     #$02
        CMP     LDIF
        BNE     LGNOP
LGP4    LDX     LT
        LDA     SQTAB,X
        BPL     LGSAFE       ;a piece of the other side
        LDA     LSIDE        ;en passant: only the player
        BEQ     LGNOP
        CPX     EPT
        BNE     LGNOP
        TXA                  ;the pawn is behind the to square
        SEC
        SBC     FWD
        STA     EPV
        JMP     SAFE
;
;  LINEOK: can the piece go from LF to LT in direction Y? Carry set if
;  it can (free way)
;
LINEOK   LDA     LF
LN1     CLC
        ADC     DIRS,Y
        TAX
        AND     #$88
        BNE     LN3
        CPX     LT
        BEQ     LN2
        LDA     SQTAB,X
        BPL     LN3          ;something in the way
        TXA
        JMP     LN1
LN2     SEC
        RTS
LN3     CLC
        RTS
;
;  CASTCK: castling, the king two squares on its first rank
;
CASTCK  LDA     LSIDE        ;the player only
        BEQ     CC9
        LDX     LIDX         ;the king did not move
        LDA     MOVED,X
        BNE     CC9
        LDA     LF           ;on its own first rank
        AND     #$70
        CMP     #$70
        BNE     CC9
        LDA     LF
        STA     CCSQ
        LDA     LDIF
        BMI     CC1
        LDA     LF           ;to the right: corner $x7
        ORA     #$07
        LDY     #$01
        BNE     CC2
CC1     LDA     LF           ;to the left: corner $x0
        AND     #$70
        LDY     #$FF
CC2     STA     CCRK
        STY     CCDIR
        TAX
        LDA     SQTAB,X      ;a rook of the player that did not move
        BMI     CC9
        TAX
        AND     #$0E
        CMP     #$02
        BNE     CC9
        TXA
        AND     #$10
        BEQ     CC9
        LDA     MOVED,X
        BNE     CC9
        LDA     LF           ;the squares between are empty
CC3     CLC
        ADC     CCDIR
        CMP     CCRK
        BEQ     CC4
        TAX
        LDA     SQTAB,X
        BPL     CC9
        TXA
        JMP     CC3
CC4     LDA     LF           ;the king is not in check and does not
        JSR     ATTACK       ;pass a square that is attacked
        BCS     CC9
        LDA     LF
        CLC
        ADC     CCDIR
        JSR     ATTACK
        BCS     CC9
        JMP     SAFE
CC9     CLC
        RTS
;
;  SAFE: make the move in SQTAB and look if the own king is attacked.
;  SQTAB is restored. Carry set: legal
;
SAFE    LDX     LF
        LDA     SQTAB,X
        STA     SV1
        LDX     LT
        LDA     SQTAB,X
        STA     SV2
        LDA     #$9F
        LDX     EPV
        BMI     SF1
        LDA     SQTAB,X
        STA     SV3
        LDA     #$9F
        STA     SQTAB,X
SF1     LDX     LF
        STA     SQTAB,X
        LDX     LT
        LDA     LIDX
        STA     SQTAB,X
        LDA     LTYPE        ;where is the king?
        BNE     SF2
        LDA     LT
        BPL     SF3
SF2     LDX     LSIDE        ;$00: BOARD, $10: BK
        LDA     BOARD,X
SF3     JSR     ATTACK
        PHP
        LDX     LF           ;restore SQTAB
        LDA     SV1
        STA     SQTAB,X
        LDX     LT
        LDA     SV2
        STA     SQTAB,X
        LDX     EPV
        BMI     SF4
        LDA     SV3
        STA     SQTAB,X
SF4     PLP                  ;attacked: carry set, not legal
        BCS     SF5
        SEC
        RTS
SF5     CLC
        RTS
;
;  KINCHK: carry set if the king of LSIDE is in check
;
KINCHK   LDX     LSIDE
        LDA     BOARD,X
;
;  ATTACK: carry set if square A is attacked by the other side of LSIDE
;
ATTACK  STA     ATQ
        LDY     #$07         ;knights
AT1     LDA     ATQ
        CLC
        ADC     KNDIR,Y
        JSR     OPPAT        ;type of the opponent's piece there
        CMP     #$06
        BEQ     ATYES
        CMP     #$07
        BEQ     ATYES
        DEY
        BPL     AT1
        LDY     #$07         ;king, and the first piece on the lines
AT2     LDA     ATQ
        CLC
        ADC     DIRS,Y
        JSR     OPPAT
        BEQ     ATYES        ;king
        LDA     ATQ
        STA     ATS
AT3     LDA     ATS          ;along the line
        CLC
        ADC     DIRS,Y
        STA     ATS
        TAX
        AND     #$88
        BNE     AT5
        LDA     SQTAB,X
        BMI     AT3          ;empty: go on
        TXA
        JSR     OPPAT
        BMI     AT5          ;own piece
        CMP     #$01         ;queen
        BEQ     ATYES
        CPY     #$04
        BCS     AT4
        CMP     #$02         ;rook on a straight line
        BEQ     ATYES
        CMP     #$03
        BEQ     ATYES
        BNE     AT5
AT4     CMP     #$04         ;bishop on a diagonal
        BEQ     ATYES
        CMP     #$05
        BEQ     ATYES
AT5     DEY
        BPL     AT2
        LDY     #$01         ;pawns: MicroChess's pawns attack from
        LDX     LSIDE        ;below, the player's from above
        BEQ     AT6
        LDY     #$03
AT6     LDA     ATQ
        SEC
        SBC     PWAT,Y
        JSR     OPPAT
        BMI     AT7
        CMP     #$08
        BCS     ATYES
AT7     DEY
        TYA
        AND     #$01
        BEQ     AT6
        CLC
        RTS
ATYES   SEC
        RTS
;
;  OPPAT: A = number (0-15) of the opponent's piece on square A, Z set
;  for the king. $FF (N set) for nothing, own piece or off the board.
;  Keeps Y
;
OPPAT   TAX
        AND     #$88
        BNE     OP1
        LDA     SQTAB,X
        BMI     OP1
        TAX
        AND     #$10
        CMP     LSIDE
        BEQ     OP1
        TXA
        AND     #$0F
        RTS
OP1     LDA     #$FF
        RTS
;
;  ANYMOV: carry set if side LSIDE has a legal move
;
ANYMOV  LDA     #$0F
        STA     AMI
AM1     LDA     AMI          ;each piece
        ORA     LSIDE
        TAX
        LDA     BOARD,X
        CMP     #$CC
        BEQ     AM4
        STA     LF
        LDA     #$77         ;each square
        STA     LT
AM2     LDA     LT
        AND     #$88
        BNE     AM3
        JSR     LEGAL
        BCS     AM5
AM3     DEC     LT
        BPL     AM2
AM4     DEC     AMI
        BPL     AM1
        CLC
AM5     RTS
;----------------------------------------------------------------------
; Squares: real square = rank*8+file (a1 = 0), internal square = $RF
; with MicroChess's own pieces on rank 0
;----------------------------------------------------------------------
;
;  TYPSQ: the square typed at ENTBUF+X, internal
;
TYPSQ   LDA     ENTBUF+1,X   ;rank
        SEC
        SBC     #'1'
        ASL     A
        ASL     A
        ASL     A
        STA     TMP
        LDA     ENTBUF,X     ;file
        SEC
        SBC     #'A'
        ORA     TMP
;
;  RTOI: real square A to internal
;
RTOI    STA     TMP
        AND     #$07
        LDX     COLOUR
        BEQ     RI1
        EOR     #$07         ;MicroChess white: files reversed
        STA     TMP2
        LDA     TMP
        AND     #$38
        ASL     A
        ORA     TMP2
        RTS
RI1     STA     TMP2         ;MicroChess black: ranks reversed
        LDA     TMP
        AND     #$38
        EOR     #$38
        ASL     A
        ORA     TMP2
        RTS
;
;  ITOR: internal square A to real
;
ITOR    STA     TMP
        AND     #$07
        LDX     COLOUR
        BEQ     IR1
        EOR     #$07
        STA     TMP2
        LDA     TMP
        LSR     A
        AND     #$38
        ORA     TMP2
        RTS
IR1     STA     TMP2
        LDA     TMP
        LSR     A
        AND     #$38
        EOR     #$38
        ORA     TMP2
        RTS
;
;
;----------------------------------------------------------------------
; THE SCREEN
;
;      a    b    c    d    e    f    g    h       Q-CHESS 1.0
;   8  R    N    B    Q    K    B    N    R   8   S. Henning
;   ..                                            KIM-1 VT100 version
;   1  R    N    B    Q    K    B    N    R   1   You   : White
;      a    b    c    d    e    f    g    h       Level : 2
;                                                 You   : Pawn  e2-e4
; Dark squares with the checkerboard of the DEC  I move: Pawn  e7-e5
; graphics, white pieces reversed, the player's  remark of MicroChess
; side at the bottom                             Move 12   time, total
;                                                 Key   > _
;                                                 status, help lines
;----------------------------------------------------------------------
;
;  SCRINI: clear the screen and draw everything that does not change
;
SCRINI  LDX     #SCLS-STRS
        JSR     PUTS
        JSR     PRTXT
        LDY     #$00         ;the second line of the squares
SI1     TYA
        ASL     A
        ADC     #BROW+1
        STA     CURY
        LDA     #BCOL
        STA     CURX
        JSR     GOTO
        LDA     #$00
        STA     IDX
SI2     TYA                  ;dark: row + column odd
        EOR     IDX
        AND     #$01
        STA     SQ
        LDA     #' '
        LDX     SQ
        BEQ     SI3
        LDX     #SGRAPH-STRS
        JSR     PUTS
        LDA     #'a'         ;checkerboard in DEC graphics
SI3     LDX     #$05
SI4     JSR     COUT
        DEX
        BNE     SI4
        LDA     SQ
        BEQ     SI5
        LDX     #SASCII-STRS
        JSR     PUTS
SI5     INC     IDX
        LDA     IDX
        CMP     #$08
        BNE     SI2
        INY
        CPY     #$08
        BNE     SI1
        LDA     #$FF         ;all squares must be drawn
        LDX     #$3F
SI6     STA     SHADOW,X
        DEX
        BPL     SI6
        JMP     LABELS
;
;  SHOWB: draw the squares that changed
;
SHOWB   JSR     MKTAB
        LDY     #$3F
SB1     STY     IDX          ;screen square to real square
        TYA
        LDX     COLOUR
        BEQ     SB2
        EOR     #$07         ;player black: h1 top left
        JMP     SB3
SB2     EOR     #$38         ;player white: a8 top left
SB3     JSR     RTOI
        TAX
        LDA     SQTAB,X
        BMI     SB4
        TAX                  ;piece letter and colour
        AND     #$0F
        TAY
        TXA                  ;white: a piece of MicroChess when it plays
        AND     #$10         ;white, of the player when it plays black
        EOR     COLOUR
        AND     #$10         ;bit 4: white
        ASL     A
        ASL     A
        ASL     A            ;bit 7: white
        ORA     PTYPE,Y
        BNE     SB5
SB4     LDA     #$00
SB5     LDY     IDX
        CMP     SHADOW,Y
        BEQ     SB6
        STA     SHADOW,Y
        STA     PIECE2
        JSR     DRAWSQ
        LDY     IDX
SB6     DEY
        BPL     SB1
        RTS
;
;  DRAWSQ: draw the first line of screen square IDX with PIECE2
;
DRAWSQ  LDA     IDX          ;row = BROW + 2 * row of squares
        LSR     A
        LSR     A
        LSR     A
        STA     SQ
        ASL     A
        ADC     #BROW
        STA     CURY
        LDA     IDX          ;column = BCOL + 5 * column
        AND     #$07
        STA     CURX
        ASL     A
        ASL     A
        ADC     CURX
        ADC     #BCOL
        STA     CURX
        JSR     GOTO
        LDA     IDX
        EOR     SQ
        AND     #$01
        BEQ     DS0
        LDX     #SGRAPH-STRS
        JSR     PUTS
        LDA     #'a'
        BNE     DS1
DS0     LDA     #' '
DS1     STA     TMP
        JSR     COUT
        LDA     PIECE2
        BEQ     DS4
        BPL     DS2
        LDX     #SREV-STRS   ;white: reversed
        JSR     PUTS
DS2     JSR     SPACE
        LDA     PIECE2
        AND     #$7F
        JSR     COUT
        JSR     SPACE
        LDA     PIECE2
        BPL     DS5
        LDX     #SNORM-STRS
        JSR     PUTS
        JMP     DS5
DS4     LDA     TMP
        JSR     COUT
        JSR     COUT
        JSR     COUT
DS5     LDA     TMP
        JSR     COUT
        CMP     #'a'
        BNE     DS6
        LDX     #SASCII-STRS
        JMP     PUTS
DS6     RTS
;
;  LABELS: file letters and rank digits, the colour of the player
;
LABELS  LDA     #BROW-1
        JSR     LB1
        LDA     #BROW+16
        JSR     LB1
        LDA     #BCOL-2
        JSR     LB4
        LDA     #BCOL+41
        JSR     LB4
        LDA     #ROWYOU
        JSR     VALPOS
        LDX     #$00
        LDA     COLOUR
        BEQ     LB0
        LDX     #$05
LB0     LDY     #$05
LB01    LDA     COLTXT,X
        JSR     COUT
        INX
        DEY
        BNE     LB01
        RTS
LB1     STA     CURY
        LDA     #BCOL+2
        STA     CURX
        LDY     #$00
LB2     JSR     GOTO
        TYA
        LDX     COLOUR
        BEQ     LB3
        EOR     #$07
LB3     CLC
        ADC     #'a'
        JSR     COUT
        LDA     CURX
        CLC
        ADC     #$05
        STA     CURX
        INY
        CPY     #$08
        BNE     LB2
        RTS
LB4     STA     CURX
        LDA     #BROW
        STA     CURY
        LDY     #$00
LB5     JSR     GOTO
        TYA
        LDX     COLOUR
        BNE     LB6
        EOR     #$07
LB6     CLC
        ADC     #'1'
        JSR     COUT
        INC     CURY
        INC     CURY
        INY
        CPY     #$08
        BNE     LB5
        RTS
;
;
;  SHOWP: the panel
;
SHOWP   LDA     #ROWLAS      ;the player's last move
        JSR     VALPOS
        LDY     LPP
        LDA     LPF
        LDX     LPT
        JSR     SHOWMV
        LDA     #ROWLAS+1    ;the move of MicroChess
        JSR     VALPOS
        LDY     LCP
        LDA     LCF
        LDX     LCT
        JSR     SHOWMV
        LDA     #ROWMOV      ;move number
        JSR     VALPOS
        LDA     MOVNO
        JSR     DEC3
        JSR     SPACE
;
;  SHOWST: the status text
;
SHOWST  LDA     #PCOL
        STA     CURX
        LDA     #ROWST
        STA     CURY
        JSR     GOTO
        LDX     STATUS
        LDY     #26          ;26 long
ST1     LDA     STTAB,X
        BEQ     ST2
        INX
        BNE     ST3
ST2     LDA     #' '
ST3     JSR     COUT
        DEY
        BNE     ST1
        RTS
;
;  SHOWMV: show move A - X (internal squares) of piece Y, e.g.
;  "Knight g1-f3". A = FF: no move
;
SHOWMV  STA     MVF
        STX     MVT
        TAX
        BMI     SM3
        TYA                  ;piece name, 6 long
        AND     #$7F
        LDX     #$06
SM1     CMP     PNAMES,X
        BEQ     SM2
        DEX
        BNE     SM1
SM2     TXA
        ASL     A
        STA     TMP
        ASL     A
        ADC     TMP
        TAX
        LDY     #$06
SM2A    LDA     PNAME,X
        JSR     COUT
        INX
        DEY
        BNE     SM2A
        JSR     SPACE
        LDA     MVF
        JSR     SQOUT
        LDA     #'-'
        JSR     COUT
        LDA     MVT
        JSR     SQOUT
        JMP     SPACE
SM3     LDY     #13          ;no move: spaces
SM4     JSR     SPACE
        DEY
        BNE     SM4
        RTS
;
;  SQOUT: print internal square A, e.g. "e4"
;
SQOUT   JSR     ITOR
        PHA
        AND     #$07
        CLC
        ADC     #'a'
        JSR     COUT
        PLA
        LSR     A
        LSR     A
        LSR     A
        CLC
        ADC     #'1'
        JMP     COUT
;
;  UPMOVE: show the move being typed at "You"
;
UPMOVE  LDA     ENTN
        BNE     UM0
        LDA     TYPED        ;all keys gone: the last move again
        BEQ     UM4
        LDA     #$00
        STA     TYPED
        LDA     #ROWLAS
        JSR     VALPOS
        LDY     LPP
        LDA     LPF
        LDX     LPT
        JMP     SHOWMV
UM0     STA     TYPED
        LDA     #ROWLAS
        JSR     VALPOS
        LDX     #13
UM1     JSR     SPACE
        DEX
        BNE     UM1
        LDA     #ROWLAS
        JSR     VALPOS
        LDY     #$00
UM2     CPY     ENTN
        BEQ     UM4
        LDA     ENTBUF,Y
        ORA     #$20         ;lower case
        JSR     COUT
        CPY     #$01
        BNE     UM3
        LDA     #'-'
        JSR     COUT
UM3     INY
        BNE     UM2
UM4     RTS
;
;  VALPOS: cursor to the value in row A of the panel, keeps X and Y
;
VALPOS   STA     CURY
        LDA     #VALX
        STA     CURX
        JMP     GOTO
;
;  BUSY: MicroChess thinks: no cursor, a dash at the key prompt
;
BUSY    LDX     #SCUROF-STRS
        JSR     PUTS
        LDA     #ROWKEY
        JSR     VALPOS
        LDA     #'-'
        JMP     COUT
;
;
;  VKEY: wait for a key at the key prompt (the KIM-1 echoes it),
;  lower case to upper case
;
VKEY   LDA     #ROWKEY
        JSR     VALPOS
        JSR     SPACE
        JSR     GOTO
        LDX     #SCURON-STRS
        JSR     PUTS
        JSR     GETCH
        AND     #$7F
        CMP     #'a'
        BCC     KI1
        AND     #$DF
KI1     RTS
;
;  GOTO: cursor to CURX, CURY: ESC [ row ; col H. Keeps X and Y
;
GOTO    STX     SAVX
        LDA     #$1B
        JSR     COUT
        LDA     #'['
        JSR     COUT
        LDA     CURY
        JSR     DECOUT
        LDA     #$3B         ;";"
        JSR     COUT
        LDA     CURX
        JSR     DECOUT
        LDA     #'H'
        JSR     COUT
        LDX     SAVX
        RTS
;
;  DECOUT: print A (0-99) in decimal, changes X
;
DECOUT  LDX     #$2F
        SEC
DEC1    INX
        SBC     #10
        BCS     DEC1
        ADC     #$3A
        PHA
        TXA
        CMP     #'0'
        BEQ     DEC2
        JSR     COUT
DEC2    PLA
;
;  COUT: print A with OUTCH, keeps A, X and Y
;
COUT    PHA
        STX     IOX
        STY     IOY
        JSR     OUTCH
        LDX     IOX
        LDY     IOY
        PLA
        RTS
;
SPACE   LDA     #' '
        JMP     COUT
;
;  PUTS: print the string at STRS+X up to $00, changes X
;
PUTS    LDA     STRS,X
        BEQ     PUTS1
        JSR     COUT
        INX
        BNE     PUTS
PUTS1   RTS
;
;  PRTXT: print the texts: column, row, text, $00 ... $FF
;
PRTXT   LDA     #TEXTS&$FF
        STA     VPTR
        LDA     #TEXTS/256
        STA     VPTR+1
        LDY     #$00
PT1     LDA     (VPTR),Y
        BMI     PT4
        STA     CURX
        JSR     INCPTR
        LDA     (VPTR),Y
        STA     CURY
        JSR     INCPTR
        JSR     GOTO
PT2     LDA     (VPTR),Y
        BEQ     PT3
        JSR     COUT
        JSR     INCPTR
        JMP     PT2
PT3     JSR     INCPTR
        JMP     PT1
PT4     RTS
INCPTR  INC     VPTR
        BNE     INCP1
        INC     VPTR+1
INCP1   RTS
;
;  DEC3: print A (0-199) in decimal, changes X
;
DEC3    CMP     #100
        BCC     DECOUT
        SBC     #100
        PHA
        LDA     #'1'
        JSR     COUT
        PLA
        LDX     #$2F         ;two digits, also a leading 0
        SEC
DEC3A   INX
        SBC     #10
        BCS     DEC3A
        ADC     #$3A
        PHA
        TXA
        JSR     COUT
        PLA
        JMP     COUT
;
;----------------------------------------------------------------------
; TABLES
;----------------------------------------------------------------------
;
DIRS    .BYTE   $01,$FF,$10,$F0,$11,$EF,$0F,$F1 ;straight, diagonal
KNDIR   .BYTE   $21,$1F,$12,$0E,$DF,$E1,$EE,$F2 ;knight
PWAT    .BYTE   $F1,$EF,$0F,$11 ;where an attacking pawn stands
PROKEY  .TEXT   "QRBN"
PROFST  .BYTE   $11,$12,$14,$16 ;first index of Q R B N
;
;  piece number 0-15 to letter: K Q R R B B N N P*8
;
PTYPE   .TEXT   "KQRRBBNNPPPPPPPP"
PNAMES  .TEXT   " KQRBNP"
PNAME   .TEXT   "      "
        .TEXT   "King  "
        .TEXT   "Queen "
        .TEXT   "Rook  "
        .TEXT   "Bishop"
        .TEXT   "Knight"
        .TEXT   "Pawn  "
COLTXT  .TEXT   "WhiteBlack"
SPINCH  .BYTE   $7C,$2F,$2D,$5C
;
;  status texts
;
STTAB   .BYTE   0
STCHK   .TEXT   "Check"
        .BYTE   0
STLOS   .TEXT   "Checkmate, MicroChess wins"
        .BYTE   0
STWIN   .TEXT   "Checkmate, you win"
        .BYTE   0
STPAT   .TEXT   "Stalemate, a draw"
        .BYTE   0
STRES   .TEXT   "I resign, you win"
        .BYTE   0
STILL   .TEXT   "Move not possible"
        .BYTE   0
STPRO   .TEXT   "Promote to Q, R, B or N"
        .BYTE   0
STNOP   .TEXT   "No piece to promote to"
        .BYTE   0
;
;  VT100 sequences
;
STRS
SCLS    .BYTE   $1B
        .TEXT   "[0m"
        .BYTE   $1B
        .TEXT   "[2J"
        .BYTE   0
SREV    .BYTE   $1B
        .TEXT   "[7m"
        .BYTE   0
SNORM   .BYTE   $1B
        .TEXT   "[0m"
        .BYTE   0
SGRAPH  .BYTE   $1B
        .TEXT   "(0"
        .BYTE   0
SASCII  .BYTE   $1B
        .TEXT   "(B"
        .BYTE   0
SCUROF  .BYTE   $1B
        .TEXT   "[?25l"
        .BYTE   0
SCURON  .BYTE   $1B
        .TEXT   "[?25h"
        .BYTE   0
;
;  screen texts: column, row, text, $00 ... $FF
;
TEXTS   .BYTE   PCOL,2
        .TEXT   "MicroChess, Peter Jennings"
        .BYTE   0
        .BYTE   PCOL,3
        .TEXT   "KIM-1 VT100 version 2"
        .BYTE   0
        .BYTE   PCOL,ROWYOU
        .TEXT   "You   :"
        .BYTE   0
        .BYTE   PCOL,ROWLAS
        .TEXT   "You   :"
        .BYTE   0
        .BYTE   PCOL,ROWLAS+1
        .TEXT   "I move:"
        .BYTE   0
        .BYTE   PCOL,ROWMOV
        .TEXT   "Move  :"
        .BYTE   0
        .BYTE   PCOL,ROWKEY
        .TEXT   "Key   >"
        .BYTE   0
        .BYTE   PCOL,18
        .TEXT   "e2e4 RET  your move"
        .BYTE   0
        .BYTE   PCOL,19
        .TEXT   "BS        back one key"
        .BYTE   0
        .BYTE   PCOL,20
        .TEXT   "N         new game"
        .BYTE   0
        .BYTE   PCOL,21
        .TEXT   "S         swap sides"
        .BYTE   0
        .BYTE   PCOL,22
        .TEXT   "R         redraw"
        .BYTE   0
        .BYTE   PCOL,23
        .TEXT   "Q         quit"
        .BYTE   0
        .BYTE   $FF
;
; MicroChess: initial positions
;
SETW    .BYTE   $03, $04, $00, $07, $02, $05, $01, $06
        .BYTE   $10, $17, $11, $16, $12, $15, $14, $13
        .BYTE   $73, $74, $70, $77, $72, $75, $71, $76
        .BYTE   $60, $67, $61, $66, $62, $65, $64, $63
;
MOVEX   .BYTE   $00, $F0, $FF, $01, $10, $11, $0F, $EF, $F1
        .BYTE   $DF, $E1, $EE, $F2, $12, $0E, $1F, $21
;
POINTS  .BYTE   $0B, $0A, $06, $06, $04, $04, $04, $04
        .BYTE   $02, $02, $02, $02, $02, $02, $02, $02
;
;  the opening book, read from the end: the opponent's to square, then
;  the piece and the to square of the reply ($CC: the start)
;
OPNING  .BYTE   $99, $25, $0B, $25, $01, $00, $33, $25
        .BYTE   $07, $36, $34, $0D, $34, $34, $0E, $52
        .BYTE   $25, $0D, $45, $35, $04, $55, $22, $06
        .BYTE   $43, $33, $0F, $CC
;
;----------------------------------------------------------------------
; VARIABLES
;----------------------------------------------------------------------
;
COLOUR  .BLOCK  1            ;$FF: MicroChess plays white
VMODE   .BLOCK  1            ;0 player, 1 MicroChess thinks, 2 game over
FRESH   .BLOCK  1            ;<> 0: no move made yet
STATUS  .BLOCK  1            ;status text, see STTAB
MOVNO   .BLOCK  1            ;move number
ENTN    .BLOCK  1            ;keys typed
ENTBUF  .BLOCK  4            ;the move typed
EPT     .BLOCK  1            ;en passant square for the player
LPP     .BLOCK  1            ;the player's last move: piece letter,
LPF     .BLOCK  1            ;from, to (FF: none)
LPT     .BLOCK  1
LCP     .BLOCK  1            ;the last move of MicroChess
LCF     .BLOCK  1
LCT     .BLOCK  1
LSIDE   .BLOCK  1            ;LEGAL: $00 MicroChess, $10 player
LF      .BLOCK  1            ;from square
LT      .BLOCK  1            ;to square
LIDX    .BLOCK  1            ;the piece
LTYPE   .BLOCK  3            ;piece number, from, to
LDIF    .BLOCK  1            ;to - from
EPV     .BLOCK  1            ;square of the pawn taken en passant
FWD     .BLOCK  1            ;pawn direction
SV1     .BLOCK  1            ;SAFE: saved SQTAB bytes
SV2     .BLOCK  1
SV3     .BLOCK  1
ATQ     .BLOCK  1            ;ATTACK: the square
ATS     .BLOCK  1
AMI     .BLOCK  1            ;ANYMOV: piece
CCSQ    .BLOCK  1            ;CASTCK
CCRK    .BLOCK  1
CCDIR   .BLOCK  1
PROIDX  .BLOCK  1            ;promotion: the new piece
MVF     .BLOCK  1
MVT     .BLOCK  1
TMP     .BLOCK  1
TMP2    .BLOCK  1
IDX     .BLOCK  1
SQ      .BLOCK  1
PIECE2  .BLOCK  1
CURX    .BLOCK  1
CURY    .BLOCK  1
SAVX    .BLOCK  1
IOX     .BLOCK  1
IOY     .BLOCK  1
SPIN    .BLOCK  1
TYPED   .BLOCK  1            ;<> 0: a move is being typed
MOVED   .BLOCK  32           ;<> 0: the piece has moved
SNAP    .BLOCK  32           ;squares before MicroChess moves
SHADOW  .BLOCK  64           ;what is on each screen square
;
        .END
