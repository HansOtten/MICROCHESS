;
; 
; An Upgrade for KIM MICROCHESS 1.0
; Garold R. Stone
; COMPUTE II ISSUE 1 / APRIL/MAY 1980 / PAGE 19
; 
; adapted by Hans Otten, 2021
;
;
; page zero variables            

;
BOARD   =	$50     ; LOCATION OF PIECES
BK      =	$60     ; OPPONENT'S PIECES
PIECE   =	$B0     ; CURRENT PIECE OUNDER ANALASIS
SQUARE  =	$B1     ; TO SQUARE OR PIECE
SP2     =	$B2     ; STACKPOINTER FOR STACK 2
SP1     =	$B3     ; STACKPOINTER FOR STACK 1
INCHEK  =	$B4     ; MOVE INTO CHECK FLAG
STATE   =	$B5     ; STATE OF ANALASIS
MOVEN   =	$B6     ; MOVE TABLE POINTER
REV	=       $B7     ; OPENING TABLE POINTER
OMOVE   =	$DC     ; OPENING MOVE TABLE 
WCAP0   =	$DD     ; COMPUTER CAPTURE 0
COUNT   =	$DE     ; START OF COUNT TABLE
BCAP2   =	$DE     ; OPPONENT CAPTURE 2
WCAP2   =	$DF     ; COMPUTER CAPTURE 2
BCAP1   =	$E0     ; OPPONENT CAPTURE 1
WCAP1   =	$E1     ; COMPUTER CAPTURE 1
BCAP0   =	$E2     ; OPPONENT CAPTURE 0
MOB     =	$E3     ; MOBILITY
MAXC    =	$E4     ; MAXIMUM CAPTURE
CC      =	$E5     ; CAPTURE COUNT
PCAP    =	$E6     ; OPPONENT MAXP
BMOB    =	$E3     ; OPPONENT MOBILITY 
BMAXC   =	$E4     ; OPPONENT MAXIMUM CAPTURE
BCC    =	$E5 	; OPPONENT CAPTURE COUNT
BMAXP   =	$E6     ; OPPONENT MAXP
XMAXC   =	$E8     ; COMPUTER MAXIMUM CAPTURE 
WMOB    =	$EB     ; COMPUTER MOBILITY
WMAXC   =	$EC     ; COMPUTER MAXIMUM CAPTURE
WCC     =	$ED     ; COMPUTER CAPTURE COUNT
WMAXP   =	$EE     ; COMPUTER MAXP
PMOB    =	$EF     ; PREVIOUS COMPUTER MOB 
PMAXC   =	$F0     ; PREVIOUS COMPUTER MAXC
PCC     =	$F1     ; PREVIOUS COMPUTER CC 
PCP     =	$F2     ; PREVIOUS COMPUTER MAXP
OLDKY   =	$F3     ; KEY INPUT TEMPORARY
BESTP   =	$FB     ; PIECE OF BEST MOVE FOUND 
BESTV   =	$FA     ; VALUE OF BEST MOVE FOUND
BESTM   =	$F9     ; TO SQUARE OF BEXT MOVE 
DIS1    =	$FB     ; DISPLAY POINT 1
DIS2    =	$FA     ; DISPLAY POINT 2 
DIS3    =	$F9     ; DISPLAY POINT 3
;
; new variables used
;
FACTOR	=       $C3     ; Threshold factor for opening moves
BKMOB   =       $EF	; Number of legal moves for Opponent King
BIAS	=       $F0     ; Receives threshold factor for legal list mov
DEVP    =       $DC     ; Base for opening move array
FROM    =       $DC
TO      =       $DC
;
; Microchess routines
;
GNMX    = $0202
JANUS   = $0100
CHESS   = $0000
CKMATE  = $0377
CMOVE1  = $02d1
MOVE    = $034b
;
           .org $3A2  
GO         LDX #$04     ; RESET BEST EVALUATION
           STX BESTV    ; SO FAR
           STX STATE    ; STATE = 4; TRAIL MOVES
           LDX #$12     ; ZERO COUNTERS & BIAS
           JSR GNMX     ; GENERATE TRAIL MOVES
           LDY OMOVE    ; OPENING LIST DONE?
           BPL NODEVP   ; - YES, MID-GAME
           LDY #$E6     ; - NO, NEXT DEVP
NEXT       INY 
           INY          ; INDEX OF DEVP
           STY OMOVE    ; OPENING LIST EMPTY?
           BPL NODEVP   ; - YES, MID-GAME
           LDX DEVP,Y   ; -NO, NEXT DEVP
           STX PIECE 
           LDA BOARD,X  ; DEVP LOCATION
           INY          ; INDEX OF FROM
           PHA          ; (SAVE DEVP LOCATION)
           TYA          ; TRANSFER INDEX OF
           TAX          ; FROM INTO X
           PLA          ; DEVP LOCATION IN ACCUM
           CMP FROM,X   ; DEVP AT ORIGIN?
           BNE NEXT     ; - NO, GET NEW DEVP
           INX          ; INDEX OF TO
           LDA  TO,X    ; CHECK LEGALLITY OF DEVP
           JSR CMOVE1   ; FROM .FROM TO .TO
           BMI NODEVP   ; NEQ = ILLEGAL MOVE
           LDX PIECE    ; - LEGAL MOVE
           CPX #$08     ; IS PIECE A PAWN
           BMI LEGAL    ; NEG = NOT PAWN
           BVS NODEVP   ; SET = ILLEGAL PAWN CAPTURE
LEGAL      LDX  FACTOR  ; LEGAL OPENING MOVE!!
           STX  BIAS    ; SET BIAS TO FACTOR
           LDX #$04     ; EVALUATE OPENING MOVE
           STX  STATE   ; AND PUT IT IN BESTV
           JSR JANUS    ; IF ITS THE BEST MOVE
NODEVP     LDX  BESTV   ; SO FAR
           CPX #$0F     ; RESIGN OR STALEMATE IF
           JMP CONT     ; BESTV TOO LOW
; 
           .org $17C2 
CONT       BCC MATE     ; (ORIGINAL MICROCHESS
MV2        LDX BESTP    ; CODING)
           LDA BOARD,X  ; MOVE AND DISPLAY THE
           STA BESTV    ; BEST MOVE
           STX PIECE 
           LDA BESTM 
           STA SQUARE 
           JSR MOVE 
           JMP CHESS    ; END COMPUTER'S TURN
MATE       LDA #$FF     ; RESIGN OR
           RTS 
; 
           .org $1780 
STRATEGY   LDA #$80     ; EVALUATION = 80 + OR - SCORE
           CLC 
           ADC WMOB     ; COMPUTER'S MOBILITY
           LSR A 
           CLC 
           ADC #$40     ; RESET EVAL TO 80 +OR- SCORE
           ADC WCC      ; COMPUTER'S ATTACK STRENGTH
           SEC 
           SBC  BCC     ; OPPONENT'S ATTACK STRENGTH
           LSR A 
           LSR A        ; MOBILITY X 1/16
           LSR A        ; ATTACK STRENGTH X 1/8
           CLC 
           ADC #$70     ; RESET EVAL TO 80 +OR- SCORE
           ADC  BIAS    ; ZERO UNLESS DEVP MOVE
           LDY  OMOVE   ; NEGATIVE IF STILL DEVP
           BMI CAPTEST  ; MID-GAME IF POSITIVE
           SEC          ; DEDUCT MOBILITY OF THE
           SBC  BKMOB   ; OPPONENT'S KING
           LDX  PIECE   ; BONUS FOR MOVE INTO
           DEX          ; OPPONENT'S KING ZONE
           CPX #$07     ; NOT FOR COMPUTER'S KING
           BCS CAPTEST  ; OR PAWNS
           PHA          ; (SAVE EVALUATION)
           LDA  BK      ; LOCATION OF OPPONENT'S KING
           SEC 
           SBC #$38     ; CALCULATE KING ZONE
           CMP  SQUARE  ; MOVE INTO ZONE?
           PLA          ; (RESTORE EVALUATION)
           BCS CAPTEST  ; CARRY CLEAR IS IN ZONE
           ADC #$02     ; ADD BONUS, NEAR KING
CAPTEST    LDX WCAP0    ; IF COMPUTER'S CAPTURE
           CPX BMAXC    ; IS NOT GREATER THAN
           BCC QUIT     ; OR EQUAL OPP, QUIT
MOVEOK     CLC          ; PASSES CAPTURE TEST
           ADC #$20     ; POINTS FOR GOOD MOVE
QUIT       ADC  WCAP0   ; POINTS FOR CAPTURE
           SEC          ; POINTS FOR OPPONENT'S
           SBC  BMAXC   ; MAX CAPTURE IN REPLY
           JMP CKMATE   ; TEST FOR CHECKMATE
; 
           .org $17D9 
BKMOVE     BNE OUTBK    ; RTS IF STATE NOT ZERO
           CMP #$00     ; RTS IF NOT OPP KING'S
           BNE OUTBK    ; MOVE
           INC BKMOB    ; COUNT LEGAL OPP KING
OUTBK      RTS          ; MOVES
; 
           .org $0112 
           CPX #$00     ; COUNT LEGAL REPLY MOVES
           JSR BKMOVE   ; FOR OPPONENT'S KING
           NOP 
; 
           .org $200 
           LDX #$11     ; CLEAR COUNTERS, NOT BIAS
           .END 