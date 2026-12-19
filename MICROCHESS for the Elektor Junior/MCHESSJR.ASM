; This is a chess program for the 6502 Junior computer
; Rewritten by Jacques de Wit
; Original MICROCHESS for the KIM-1

;(C) COPYRIGHT 1976, PETER JENNINGS, MICROCHESS,
;  1612-43 THORNCLIFFE PK DR, TORONTO, CANADA.
;  ALL RIGHTS RESERVED.  REPRODUCTION BY   ANY
;  MEANS, IN WHOLE OR IN PART, IS PROHIBITED.

;for Break     1A7E = 00  1A7F = 1C
;for step      1A7A = 00  1A7B = 1C

; .equ     OLDKY   = $0023 ; no longer used

board   .EQU    $50
BK      .EQU    $60
SETW    .EQU    $70
movex   .EQU    $8F
POINTS  .EQU    $A0
PIECE   .EQU    $B0
square  .EQU    $B1
SP2     .EQU    $B2
SP1     .EQU    $B3
INCHEK  .EQU    $B4
state   .EQU    $B5
MOVEN   .EQU    $B6
OMOVE   .EQU    $DC
OPNING  .EQU    $DC
Wcap0   .EQU    $DD
COUNT   .EQU    $DE
Bcap2   .EQU    $DE
Wcap2   .EQU    $DF
Bcap1   .EQU    $E0
Wcap1   .EQU    $E1
Bcap0   .EQU    $E2
MOB     .EQU    $E3
maxc    .EQU    $E4
CC      .EQU    $E5
Pcap    .EQU    $E6
BMOB    .EQU    $E3
Bmaxc   .EQU    $E4
BCC     .EQU    $E5
BmaxP   .EQU    $E6
xMaxc   .EQU    $E8
WMOB    .EQU    $EB
Wmaxc   .EQU    $EC
WCC     .EQU    $ED
WmaxP   .EQU    $EE
PMOB    .EQU    $EF
pmaxc   .EQU    $F0
PCC     .EQU    $F1
BESTM   .EQU    $F9
BESTV   .EQU    $FA
BESTP   .EQU    $FB
DIS3    .EQU    $F9
DIS2    .EQU    $FA
DIS1    .EQU    $FB

        .ORG    $0000
CHESS   CLD                  ;INITIALIZE
        LDX     #$FF         ;TWO STACKS
        TXS
        LDX     #$C8
        STX     SP2
;
;       ROUTINES TO LIGHT LED
;       DISPLAY AND GET KEY
;       FROM KEYBOARD.

;Press GO to run the program
;Press C to reset the board
;Press PC to make the program play the first move (1333 P-K4)
;Press 6343 to respond with your move (P-K4)
;Press PC to tell the computer to play

;NO LONGER USED   a small change for the Junior computer
;(0008 20 1F 1F    OUT     JSR       AND                   )
;(000B 20 6A 1F            JSR       *GETKEY    GET INPUT  )
;(000E C5 F3               CMPZ      .OLDKY     KEY IN ACC )
;(0010 F0 F6               BEQ       OUT       (DEBOUNCE)  )
;(0012 85 F3               STAZ      .OLDKY                        )

OUT     JSR     $1D8E        ;SCAND:      DISPLAY AND
        BNE     OUT          ;Key pressed?
OUT2    JSR     $1D8E
        BEQ     OUT2         ;Key pressed?
        JSR     $1DF9        ;GETKEY    monitor program

        CMP     #$0C         ;[C]  Clear board
        BNE     NOSET
        LDX     #$1F         ;Set the board to the starting position.

WHSET   LDA     SETW,X
        STA     board,X
        DEX
        BPL     WHSET
        STX     OMOVE        ;OMOVE=0xFF  opening move
        LDA     #$CC         ;Put CC in the displays
        BNE     CLDSP

NOSET   CMP     #$0E         ;key [E] swap white/black
        BNE     NOREV
        JSR     REVERSE      ;Turn the board around
        LDA     #$EE         ;Put EE in the displays
        BNE     CLDSP

NOREV   CMP     #$14         ;[PC] key
        BNE     NOGO         ;PLAY CHESS
        JSR     GO

CLDSP   STA     DIS1
        STA     DIS2
        STA     DIS3
        BNE     CHESS

NOGO
;This key is used to move the piece on the FROM square
;to the TO square to register the player's move, or to
; move one of the computer's men if desired.

        CMP     #$0F         ;[F]  The F key confirms
                             ;the move that was made and stores it.
        BNE     NOMV
        JSR     MOVE         ;confirm move.
        JMP     DISP
NOMV    JMP     INPUT        ;Enter own move with the numeric keys 0....7

; BLOCK DATA

;                 COMPUTER
;
;   -----------------------------------------------------
;  | 00 | 01 | 02 | 03 | 04 | 05 | 06 | 07 |
;  |----+----+----+----+----+----+----+----+-----
;  | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 |
;  |----+----+----+----+----+----+----+----+-----
;  | 20 | 21 | 22 | 23 | 24 | 25 | 26 | 27 |
;  |----+----+----+----+----+----+----+----+-----
;  | 30 | 31 | 32 | 33 | 34 | 35 | 36 | 37 |
;  |----+----+----+----+----+----+----+----+-----
;  | 40 | 41 | 42 | 43 | 44 | 45 | 46 | 47 |
;  |----+----+----+----+----+----+----+----+-----
;  | 50 | 51 | 52 | 53 | 54 | 55 | 56 | 57 |
;  |----+----+----+----+----+----+----+----+-----
;  | 60 | 61 | 62 | 63 | 64 | 65 | 66 | 67 |
;  |----+----+----+----+----+----+----+----+-----
;  | 70 | 71 | 72 | 73 | 74 | 75 | 76 | 77 |
;   -----------------------------------------------------

;                      PLAYER

; SETW gives which piece goes on which square in the starting position.  Piece 00 (white king) goes on square 03,
; piece 01 (white queen) goes on square 04.  Piece 02 (white rook) goes on square 00 etc...........  Black king on 73 ......

;SETW
        .ORG    $0070
        .BYTE   $03,$04,$00,$07,$02,$05,$01,$06,$10,$17,$11,$16,$12,$15,$14,$13
        .BYTE   $73,$74,$70,$77,$72,$75,$71,$76,$60,$67,$61,$66,$62,$65,$64,$63

;movex
; F0.......F1  are the king moves.
; DF......21  the knight jumps.
        .BYTE   $F0,$FF,$01,$10,$11,$0F,$EF,$F1,$DF,$E1,$EE,$F2,$12,$0E,$1F,$21

;POINTS
        .BYTE   $0B,$0A,$06,$06,$04,$04,$04,$04,$02,$02,$02,$02,$02,$02,$02,$02

;OPENING_MOVES
        .ORG    $00C0
        .BYTE   $99,$25,$0B,$25,$01,$00,$33,$25,$07,$36,$34,$0D,$34,$34,$0E,$52
        .BYTE   $25,$0D,$45,$35,$04,$55,$22,$06,$43,$33,$0F,$CC
        .BYTE   $00          ;OMOVE

;
;       THE ROUTINE JANUS DIRECTS THE
;       ANALYSIS BY DETERMINING WHAT
;       SHOULD OCCUR AFTER EACH MOVE
;       GENERATED BY GNM
;
;

; PROGRAM FUNCTION FOR EACH VALUE OF .STATE

; STATE   SET BY          FUNCTION

        .ORG    $0100
Janus   LDX     state
        BMI     NOCOUNT
;
;       THIS ROUTINE COUNTS OCCURRENCES
;       IT DEPENDS UPON STATE TO INDEX
;       THE CORRECT COUNTERS

COUNTS  LDA     PIECE
        BEQ     OVER         ;IF STATE=8
        CPX     #$08         ;DO NOT COUNT
        BNE     OVER         ;BLK MAX CAP
        CMP     BmaxP        ;MOVES FOR
        BEQ     xrt          ;WHITE
OVER    INC     MOB,X        ;MOBILITY
        CMP     #$01         ;+ QUEEN
        BNE     NOQ          ;FOR TWO
        INC     MOB,X

NOQ     BVC     NOcap
        LDY     #$0F         ;CALCULATE
        LDA     square       ;POINTS
ELOOP   CMP     BK,Y         ;CAPTURED
        BEQ     FOUN         ;BY THIS
        DEY                  ;MOVE
        BPL     ELOOP
FOUN    LDA     POINTS,Y
        CMP     maxc,X
        BCC     LESS         ;SAVE IF
        STY     Pcap,X       ;BEST THIS
        STA     maxc,X       ;STATE
LESS    CLC
        PHP                  ;ADD TO
        ADC     CC,X         ;CAPTURE
        STA     CC,X         ;COUNTS
        PLP
NOcap   CPX     #$04
        BEQ     ON4
        BMI     TREE         ;(=00 ONLY)
xrt     RTS

;
;      GENERATE FURTHER MOVES FOR COUNT
;      AND ANALYSIS
;
ON4     LDA     xMaxc        ;SAVE ACTUAL
        STA     Wcap0        ;CAPTURE
        LDA     #$00         ;STATE=0
        STA     state
        JSR     MOVE         ;GENERATE
        JSR     REVERSE      ;IMMEDIATE
        JSR     GNMZ         ;REPLY MOVES
        JSR     REVERSE
        LDA     #$08         ;STATE=8
        STA     state        ;GENERATE
        JSR     GNM          ;CONTINUATION
        JSR     UMOVE        ;MOVES
        JMP     Stratgy      ;FINAL EVALUATION
NOCOUNT CPX     #$F9
        BNE     TREE
;      DETERMINE IF THE KING CAN BE
;      TAKEN, USED BY CHKCHK
;
        LDA     BK           ;IS KING
        CMP     square       ;IN CHECK?
        BNE     RETJ         ;SET INCHEK=0
        LDA     #$00         ;IF IT IS
        STA     INCHEK
RETJ    RTS

;
;      IF A PIECE HAS BEEN CAPTURED BY
;      A TRIAL MOVE, GENERATE REPLIES &
;      EVALUATE THE EXCHANGE GAIN/LOSS
;
TREE    BVC     RETJ         ;NO CAP
        LDY     #$07         ;(PIECES)
        LDA     square
Loopx   CMP     BK,Y
        BEQ     Founx
        DEY
        BEQ     RETJ         ;(KING)
        BPL     Loopx        ;SAVE
Founx   LDA     POINTS,Y     ;BEST CAP
        CMP     Bcap0,X      ;AT THIS
        BCC     Nomax        ;LEVEL
        STA     Bcap0,X
Nomax   DEC     state
        LDA     #$FB         ;IF STATE=FB
        CMP     state        ;TIME TO TURN
        BEQ     UPTREE       ;AROUND
        JSR     GENRM        ;GENERATE FURTHER
UPTREE  INC     state        ;CAPTURES
        RTS

;
;      THE PLAYER'S MOVE IS INPUT
;      When entering a move we simply give the square number of the "FROM" square
;      and then the square number of the "TO" square.  All numeric keys 0.....7 are allowed.

INPUT   CMP     #$08
        BCS     ERROR        ;Only numeric keys 0 .....7
        JSR     DISMV        ;show pressed key on the display
DISP    LDX     #$1F
Search  LDA     board,X
        CMP     DIS2
        BEQ     HERE
        DEX
        BPL     Search
HERE    STX     DIS1
        STX     PIECE
ERROR   JMP     CHESS        ;Return to CHESS and wait for the next keyboard input.

;
;      GENERATE ALL MOVES FOR ONE
;      SIDE, CALL JANUS AFTER EACH
;      ONE FOR NEXT STEP

        .ORG    $0200
GNMZ    LDX     #$10         ;Clear
Gnmx    LDA     #$00         ;COUNTERS
Clear   STA     COUNT,X
        DEX
        BPL     Clear
; All 'work' registers 0x7E .... 0x92 are reset.
GNM     LDA     #$10         ;piece = 0x10
        STA     PIECE
NewTestPiece DEC     PIECE        ;Start with piece 0x0F   king pawn
        BPL     Nex          ;Go through all pieces
        RTS

Nex     JSR     RESET
        LDY     PIECE
        LDX     #$08
        STX     MOVEN        ;COMMON START
        CPY     #$08         ;What kind of piece is it?
        BPL     Pawn         ;pawn
        CPY     #$06
        BPL     KNIGHT       ;knight
        CPY     #$04
        BPL     BISHOP       ;bishop
        CPY     #$01
        BEQ     QUEEN        ;queen
        BPL     ROOK         ;rook

KING    JSR     SNGMV        ;king
        BNE     KING         ;MOVES
        BEQ     NewTestPiece ;8 TO 1
QUEEN   JSR     LINE
        BNE     QUEEN        ;MOVES
        BEQ     NewTestPiece ;8 TO 1

ROOK    LDX     #$04
        STX     MOVEN        ;MOVES
agnr    JSR     LINE         ;4 TO 1
        BNE     agnr
        BEQ     NewTestPiece
BISHOP  JSR     LINE
        LDA     MOVEN        ;MOVES
        CMP     #$04         ;8 TO 5
        BNE     BISHOP
        BEQ     NewTestPiece

KNIGHT  LDX     #$10
        STX     MOVEN        ;test move pointer
agnn    JSR     SNGMV        ;16 TO 9
        LDA     MOVEN
        CMP     #$08
        BNE     agnn
        BEQ     NewTestPiece

Pawn    LDX     #$06
        STX     MOVEN
P1      JSR     CMOVE
        BVC     P2           ;RIGHT CAPTURE
        BMI     P2
        JSR     Janus        ;YES
P2      JSR     RESET
        DEC     MOVEN        ;LEFT CAPTURE
        LDA     MOVEN
        CMP     #$05
        BEQ     P1
P3      JSR     CMOVE
        BVS     NewTestPiece ;ILLEGAL
        BMI     NewTestPiece
        JSR     Janus
        LDA     square
        AND     #$F0
        CMP     #$20

; test if the pawn's test square is on the 3rd rank, in that case
; do the test one more
; square further. (2 pawn steps on the first pawn move)

        BEQ     P3
        JMP     NewTestPiece
;
;      CALCULATE SINGLE STEP MOVES
;      FOR K, N
;
SNGMV   JSR     CMOVE
        BMI     ILL1         ;-IF LEGAL
        JSR     Janus        ;-EVALUATE
ILL1    JSR     RESET
        DEC     MOVEN
        RTS

;
;     CALCULATE ALL MOVES DOWN A
;     STRAIGHT LINE FOR Q,B,R
;
LINE    JSR     CMOVE
        BCC     OVL          ;NO CHK
        BVC     LINE         ;CH,NOCAP
OVL     BMI     ILL          ;RETURN
        PHP
        JSR     Janus        ;EVALUATE POSN
        PLP
        BVC     LINE         ;NOT A CAP
ILL     JSR     RESET        ;LINE STOPPED
        DEC     MOVEN        ;NEXT DIR
        RTS

REVERSE LDX     #$0F
ETC     SEC
        LDY     BK,X         ;SUBTRACT
        LDA     #$77         ;POSITION
        SBC     board,X      ;FROM 77
        STA     BK,X
        STY     board,X      ;AND
        SEC
        LDA     #$77         ;EXCHANGE
        SBC     board,X      ;PIECES
        STA     board,X
        DEX
        BPL     ETC
        RTS

;
; CMOVE calculates the TO square and makes use of
; the square the piece is on now (stored in square) and the movex table
;       The flags are set as follows.
;       N - Illegal move
;       V - CAPTURE (LEGAL UNLESS IN CH)
;       C - Illegal because the player is in check.

CMOVE   LDA     square       ;square the piece is on
        LDX     MOVEN        ;test move pointer into movex
                             ;table
        CLC
        ADC     movex,X      ;determine new position of
                             ;the piece for a move
        STA     square       ;whether possible or not is
                             ;not yet relevant here
        AND     #$88
        BNE     Illegal      ;position is off the board
        LDA     square       ;test square
        LDX     #$20
LOOP    DEX
        BMI     NO
        CMP     board,X
        BNE     LOOP         ;go through the pieces and
                             ;see if the square is occupied by
                             ;another piece?
        CPX     #$10
        BMI     Illegal      ;is it a piece of the
                             ;player himself?
        LDA     #$7F
        ADC     #$01         ;So it is a piece of the
                             ;other side, so a piece
                             ;is captured
        BVS     spx          ;V flag is set      (JMP)
NO      CLV                  ;Square is not occupied by
                             ;another piece
spx     LDA     state
        BMI     RETL         ;states >= 80  -> RETL
        CMP     #$08         ;CHECK CHECK?
        BPL     RETL         ;In state  00,04 and 08  -> RETL
;     In state 0C  the check test is done.

;
;       CHKCHK REVERSES SIDES
;       AND LOOKS FOR A KING
;       CAPTURE TO INDICATE
;       ILLEGAL MOVE BECAUSE OF
;       CHECK.  SINCE THIS IS
;       TIME CONSUMING, IT IS NOT
;       ALWAYS DONE.
;
CHKCHK  PHA                  ;STATE
        PHP
        LDA     #$F9
        STA     state        ;GENERATE
        STA     INCHEK       ;ALL REPLY
        JSR     MOVE         ;MOVES TO
        JSR     REVERSE      ;SEE IF KING
        JSR     GNM          ;IS IN
        JSR     RUM          ;CHECK
        PLP
        PLA
        STA     state
        LDA     INCHEK
        BMI     RETL         ;NO - SAFE
        SEC                  ;YES - IN CHK
        LDA     #$FF
        RTS
RETL    CLC                  ;LEGAL
        LDA     #$00         ;RETURN
        RTS
Illegal LDA     #$FF
        CLC                  ;ILLEGAL
        CLV                  ;RETURN
        RTS

;   Set the variable square to the position of the piece
RESET   LDX     PIECE
        LDA     board,X
        STA     square
        RTS

GENRM   JSR     MOVE         ;MAKE MOVE
GENR2   JSR     REVERSE      ;REVERSE BOARD
        JSR     GNM          ;GENERATE MOVES
RUM     JSR     REVERSE      ;REVERSE BACK

;
;       ROUTINE TO UNMAKE A MOVE MADE BY
;                MOVE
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
        PLA                  ;FROM square
        STA     board,X
        PLA                  ;PIECE
        TAX
        PLA                  ;TO SQUARE
        STA     square
        STA     board,X
        JMP     STRV

;
;       THIS ROUTINE MOVES .PIECE
;       TO .square,  PARAMETERS
;       ARE SAVED IN A STACK TO UNMAKE
;       THE MOVE LATER
;
MOVE    TSX
        STX     SP1
        LDX     SP2
        TXS
        LDA     square       ;"TO"   square in accu
        PHA
        TAY
        LDX     #$1F
CHECK   CMP     board,X
        BEQ     Take
        DEX
        BPL     CHECK
Take    LDA     #$CC
        STA     board,X
        TXA
        PHA
        LDX     PIECE
        LDA     board,X
        STY     board,X
        PHA
        TXA
        PHA
        LDA     MOVEN
        PHA
STRV    TSX
        STX     SP2
        LDX     SP1
        TXS
        RTS

;
;       CONTINUATION OF SUB STRATGY
;       -CHECKS FOR CHECK OR CHECKMATE
;       AND ASSIGNS VALUE TO MOVE
;
Ckmate  LDX     Bmaxc        ;CAN BLK CAP
        CPX     POINTS       ;MY KING?
        BNE     NOCHEK
        LDA     #$00         ;GULP!
        BEQ     RETV         ;DUMB MOVE!
NOCHEK  LDX     BMOB         ;IS BLACK
        BNE     RETV         ;UNABLE TO
        LDX     WmaxP        ;MOVE AND
        BNE     RETV         ;KING IN CH?
        LDA     #$FF         ;YES! MATE
RETV    LDX     #$04         ;RESTORE
        STX     state        ;STATE=4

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
        LDA     square
        STA     BESTM        ;FLASH DISPLAY
RETP

; CHANGE for the Junior computer
        JSR     $1D8E
        RTS
;        JMP       *OUT         //     AND RTS

;  MAIN PROGRAM TO PLAY CHESS  PLAY FROM OPENING OR THINK
GO      LDX     OMOVE        ;after a chess game reset
        BPL     NOOPEN       ;OPENING?      -NO -> NOOPEN
        LDA     DIS3         ;YES (DIS3=0xCC after start of game)
        CMP     OPNING,X
        BNE     END          ;First move 0xCC ?
        DEX
        LDA     OPNING,X     ;0x0F king pawn on E2
        STA     DIS1
        DEX
        LDA     OPNING,X     ;0x33 pawn to square 33 =
                             ;E4 on the chess board
        STA     DIS3         ;shown on Display 3
        DEX
        STX     OMOVE        ;OMOVE 0xFC  after first move
        BNE     MV2          ;(JMP)
END     STA     OMOVE        ;FLAG OPENING
NOOPEN  LDX     #$0C         ;FINISHED
        STX     state        ;STATE=C
        STX     BESTV        ;CLEAR BESTV
        LDX     #$14         ;GENERATE P
        JSR     Gnmx         ;MOVES
        LDX     #$04         ;STATE=4
        STX     state        ;GENERATE AND
        JSR     GNMZ         ;TEST AVAILABLE   MOVES
        LDX     BESTV        ;GET BEST MOVE
        CPX     #$0F         ;IF NONE
        BCC     Mate         ;OH OH!
MV2     LDX     BESTP
        LDA     board,X      ;accu with position of piece
        STA     BESTV        ;put position in the
                             ;display pair 2
        STX     PIECE        ;put piece in piece
        LDA     BESTM
        STA     square       ;put destination square in
                             ;square
        JSR     MOVE
        JMP     CHESS
Mate    LDA     #$FF         ;RESIGN
        RTS                  ;OR STALEMATE
;
;       SUBROUTINE TO ENTER THE
;       PLAYER'S MOVE
;
DISMV   LDX     #$04         ;ROTATE
ROL_    ASL     DIS3         ;KEY
        ROL     DIS2         ;INTO
        DEX                  ;DISPLAY
        BNE     ROL_
        ORA     DIS3
        STA     DIS3
        STA     square       ;"TO" square is
                             ;stored in "square"
        RTS

;
;       THE FOLLOWING SUBROUTINE ASSIGNS
;       A VALUE TO THE MOVE UNDER
;       CONSIDERATION AND RETURNS IT IN
;         THE ACCUMULATOR
;
; Addresses have been changed for the Junior computer!!

        .ORG    $1A00
Stratgy CLC
        LDA     #$80
        ADC     WMOB         ;PARAMETERS
        ADC     Wmaxc        ;WITH WEIGHT
        ADC     WCC          ;OF 0.25
        ADC     Wcap1
        ADC     Wcap2
        SEC
        SBC     pmaxc
        SBC     PCC
        SBC     Bcap0
        SBC     Bcap1
        SBC     Bcap2
        SBC     PMOB
        SBC     BMOB
        BCS     POS          ;UNDERFLOW
        LDA     #$00         ;PREVENTION
POS     LSR     A
        CLC
        ADC     #$40
        ADC     Wmaxc        ;PARAMETERS
        ADC     WCC          ;WITH WEIGHT
        SEC                  ;OF 0.5
        SBC     Bmaxc
        LSR     A
        CLC
        ADC     #$90
        ADC     Wcap0        ;PARAMETERS
        ADC     Wcap0        ;WITH WEIGHT
        ADC     Wcap0        ;OF 1.0
        ADC     Wcap0
        ADC     Wcap1
        SEC                  ;[UNDER OR OVER-
        SBC     Bmaxc        ;FLOW MAY OCCUR
        SBC     Bmaxc        ;FROM THIS
        SBC     BCC          ;SECTION]
        SBC     BCC
        SBC     Bcap1
        LDX     square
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
        LDY     board,X
        CPY     #$10
        BPL     NOPOSN
POSN    CLC
        ADC     #$02
NOPOSN  JMP     Ckmate       ;CONTINUE

; -------      END OF CHESS PROGRAM -----------------------

        .END
