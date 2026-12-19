;***********************************************************************
;
;  KIM-1 MicroChess (C) 1976-2005 Peter Jennings, www.benlo.com 
;
; Reconstructed original source by Hans Otten, 2021 from various sources,
; disassembly of the dumps of binaries from cassette of original tape 
; and the source and hex dumps in the manual are leading.
; Binary compatible (excluding areas like stack and unused page zero) with tape dump
; changes compared to listing
; - OPNING  
; - MOVEX 
;
; With "An Upgrade for KIM MICROCHESS 1.0" by Garold R. Stone applied,
; COMPUTE II Issue 1, April/May 1980, page 19.
; Changed parts are marked with ; *** UPGRADE ***
; - new opening move list (Table 1) at 00C3-00DB
; - JANUS: count legal moves of the opponent's King (0112)
; - GNMZ: clear counters but not BIAS (0200)
; - new GO (03A2), new STRATGY (1780), CONT/MV2/MATE (17C2), BKMOVE (17D9)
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
; *** UPGRADE *** new variables used
;
BKMOB   =       $EF	; Number of legal moves for Opponent King
BIAS	=       $F0     ; Receives threshold factor for legal list move
DEVP    =       $DC     ; Base for opening move array
FROM    =       $DC
TO      =       $DC
;
;
; KIM ROM routines
;
POUT    = $1F1F         ; unnamed routine in KIM-1, displays F9, FA, FB) 
GETKEY  = $1F6A         ; GET KEY FROM KEYPAD A=KEYVALUE
;
;
        .org $0070
        
SETW	.byte 	$03, $04, $00, $07, $02, $05, $01, $06
        .byte 	$10, $17, $11, $16, $12, $15, $14, $13
        .byte 	$73, $74, $70, $77, $72, $75, $71, $76
	.byte	$60, $67, $61, $66, $62, $65, $64
        
MOVEX  	.byte 	$63, $F0, $FF, $01, $10, $11, $0F, $EF, $F1
	.byte	$DF, $E1, $EE, $F2, $12, $0E, $1F, $21

POINTS 	.byte 	$0B, $0A, $06, $06, $04, $04, $04, $04
	.byte 	$02, $02, $02, $02, $02, $02, $02, $02
;
        .block $13
;
; *** UPGRADE *** Table 1 Opening Move Data
; The computer plays the next legal development move from this list,
; unless a move with a significantly higher evaluation is available.
; Unused entries are filled with 1F (off the board, skipped).
; Choose and uncomment one of the two lists below. The default is White.
;
; White
FACTOR  .byte   $05             ; THRESHOLD FACTOR
        .byte   $06, $01, $22   ; N-KB3  PIECE, ORIGIN, DESTINATION
        .byte   $0A, $11, $21   ; P-KN3
        .byte   $04, $02, $11   ; B-KN2
        .byte   $0F, $13, $23   ; P-K3
        .byte   $00, $03, $01   ; 0-0    (KING SIDE CASTLE)
        .byte   $07, $06, $25   ; N-QB3
        .byte   $0E, $14, $34   ; P-Q4
        .byte   $1F, $1F, $1F   ; (NO MOVE)
;
; Black
;FACTOR .byte   $05             ; THRESHOLD FACTOR
;       .byte   $06, $06, $25   ; N-KB3  PIECE, ORIGIN, DESTINATION
;       .byte   $0A, $16, $26   ; P-KN3
;       .byte   $04, $05, $16   ; B-KN2
;       .byte   $0F, $14, $24   ; P-K3
;       .byte   $00, $04, $06   ; 0-0    (KING SIDE CASTLE)
;       .byte   $07, $01, $22   ; N-QB3
;       .byte   $0E, $13, $33   ; P-Q4
;       .byte   $1F, $1F, $1F   ; (NO MOVE)
;
OPNING
;
;
;
;       EXECUTION BEGINS AT ADDRESS 0000
;
        .org $0000
;        
CHESS	CLD			; INITIALIZE
		LDX	#$FF		; TWO STACKS
		TXS	
		LDX	#$C8
		STX	SP2
;		
;       ROUTINES TO LIGHT LED
;       DISPLAY AND GET KEY
;       FROM KEYBOARD
;		
OUT		JSR	POUT		; DISPLAY AND
		JSR	GETKEY		; GET INPUT   
		CMP	OLDKY		; KEY IN ACC  
		BEQ	OUT		; (DEBOUNCE)
		STA	OLDKY
		
		CMP	#$0C		; [C]
		BNE	NOSET		; SET UP
		LDX	#$1F		; BOARD
WHSET	LDA	SETW,X		; FROM
		STA	BOARD,X		; SETW
		DEX	
		BPL	WHSET
		STX	OMOVE		; 
		LDA	#$CC		; 
		BNE	CLDSP
;		
NOSET	CMP	#$0E		; [E]
		BNE	NOREV		; REVERSE
		JSR	REVERSE        	; BOARD IS
		LDA	#$EE            ; IS
		BNE	CLDSP
;		
NOREV	CMP	#$14		; [P]
		BNE	NOGO           	; PLAY CHESS
		JSR	GO
;                
CLDSP	STA	DIS1          	; DISPLAY
		STA	DIS2         	; ACROSS
		STA	DIS3          	; DISPLAY
		BNE	CHESS
;		
NOGO	CMP	#$0F            ; [F]
		BNE	NOMV          	; MOVE MAN
		JSR	MOVE          	; AS ENTERED
		JMP	DISP
;
NOMV	JMP	INPUT		
;		
;       THE ROUTINE JANUS DIRECTS THE
;       ANALYSIS BY DETERMINING WHAT
;       SHOULD OCCUR AFTER EACH MOVE
;       GENERATED BY GNM
;		
;	
                .ORG $0100
;                
JANUS		LDX	STATE
		BMI	NOCOUNT
;		
;       THIS ROUTINE COUNTS OCCURRENCES
;       IT DEPENDS UPON STATE TO INDEX
;       THE CORRECT COUNTERS
;		
COUNTS		LDA	PIECE
		BEQ	OVER           	; IF STATE=8
		CPX 	#$08           	; DO NOT COUNT
		BNE	OVER          	; BLK MAX CAP
		CMP	BMAXP        	; MOVES FOR
		BEQ	XRT           	; WHITE
; 		
OVER		INC	MOB,X          	; MOBILITY
; *** UPGRADE ***
		CPX	#$00		; COUNT LEGAL REPLY MOVES
		JSR	BKMOVE		; FOR OPPONENT'S KING
		NOP
;		
NOQ		BVC	NOCAP
		LDY	#$0F           	; CALCULATE
		LDA	SQUARE       	; POINTS
ELOOP		CMP	BK,Y           	; CAPTURED
		BEQ	FOUN          	; BY THIS
		DEY			; MOVE
		BPL	ELOOP
FOUN		LDA	POINTS,Y
		CMP	MAXC,X
		BCC	LESS          	; SAVE IF
		STY	PCAP,X         	; BEST THIS
		STA	MAXC,X         	; STATE
;		
LESS		CLC	
		PHP			; ADD TO
		ADC	CC,X           	; CAPTURE
		STA	CC,X           	; COUNTS
		PLP	
;		
NOCAP		CPX	#$04
		BEQ	ON4
		BMI	TREE          	;(=00 ONLY)
XRT		RTS	
;		
;      GENERATE FURTHER MOVES FOR COUNT
;      AND ANALYSIS	
;		
ON4		LDA	XMAXC        	; SAVE ACTUAL 
		STA	WCAP0         	; CAPTURE
		LDA	#$00           	; STATE=0
		STA	STATE
		JSR	MOVE          	; GENERATE
		JSR	REVERSE       	; IMMEDIATE
		JSR	GNMZ         	; REPLY MOVES  
		JSR	REVERSE
;		
		LDA	#$08       	; STATE=8
		STA	STATE        	; GENERATE
		JSR	GNM          	; CONTINUATION
		JSR	UMOVE         	; MOVES
;		
		JMP	STRATGY       	; FINAL EVALUATION
NOCOUNT	CPX	#$F9
		BNE	TREE
;		
;      DETERMINE IF THE KING CAN BE
;      TAKEN, USED BY CHKCHK
;		
		LDA	BK           	; IS KING
		CMP	SQUARE       	; IN CHECK?
		BNE	RETJ          	; SET INCHEK=0
		LDA	#$00           	; IF IT IS
		STA	INCHEK
RETJ		RTS	
;		
;      IF A PIECE HAS BEEN CAPTURED BY
;      A TRIAL MOVE, GENERATE REPLIES &
;      EVALUATE THE EXCHANGE GAIN/LOSS
;		
TREE		BVC	RETJ          	; NO CAP
		LDY	#$07           	; (PIECES)
		LDA	SQUARE
LOOPX		CMP	BK,Y
		BEQ	FOUNX
		DEY	
		BEQ	RETJ          	; (KING)
		BPL	LOOPX         	; SAVE
FOUNX		LDA	POINTS,Y       	; BEST CAP
		CMP	BCAP0,X        	; AT THIS
		BCC	NOMAX         	; LEVEL
		STA	BCAP0,X
NOMAX		DEC	STATE
		LDA	#$FB           	; IF STATE=FB
		CMP	STATE        	; TIME TO TURN
		BEQ	UPTREE        	; AROUND
		JSR	GENRM         	; GENERATE FURTHER
UPTREE		INC	STATE        	; CAPTURES
		RTS	
;		
;      THE PLAYER'S MOVE IS INPUT
;		
INPUT		CMP	#$08           	; NOT A LEGAL
		BCS	ERROR      	; SQUARE #
		JSR	DISMV
DISP		LDX	#$1F
SEARCH		LDA	BOARD,X
		CMP	DIS2
		BEQ	HERE          	; DISPLAY
		DEX			; PIECE AT    
		BPL	SEARCH        	; FROM
HERE		STX	DIS1         	; SQUARE
		STX	PIECE
ERROR		JMP	CHESS
;		
;      GENERATE ALL MOVES FOR ONE
;      SIDE, CALL JANUS AFTER EACH
;      ONE FOR NEXT STEP
;		
;
                .org $0200
;                
GNMZ		LDX	#$11            ; CLEAR COUNTERS, NOT BIAS  *** UPGRADE ***
GNMX		LDA	#$00            ; COUNTERS
CLEAR		STA	COUNT,X
		DEX	
		BPL	CLEAR
;		
GNM		LDA	#$10            ; SET UP
		STA	PIECE        	; PIECE
NEWP		DEC	PIECE        	; NEW PIECE
		BPL	NEX           	; ALL DONE?
		RTS			;    -YES
;		
NEX		JSR	RESET        	; READY
		LDY	PIECE        	; GET PIECE
		LDX	#$08
		STX	MOVEN        	; COMMON START
		CPY	#$08            ; WHAT IS IT?
		BPL	PAWN          	; PAWN
		CPY	#$06
		BPL	KNIGHT        	; KNIGHT
		CPY	#$04
		BPL	BISHOP       	; BISHOP
		CPY	#$01
		BEQ	QUEEN         	; QUEEN
		BPL	ROOK          	; ROOK
;		
KING		JSR	SNGMV         	; MUST BE KING!
		BNE	KING          	; MOVES
		BEQ	NEWP          	; 8 TO 1
QUEEN		JSR	LINE
		BNE	QUEEN         	; MOVES
		BEQ	NEWP          	; 8 TO 1
;		
ROOK		LDX	#$04
		STX	MOVEN        	; MOVES
AGNR		JSR	LINE          	; 4 TO 1
		BNE	AGNR
		BEQ	NEWP
;		
BISHOP		JSR	LINE
		LDA	MOVEN        	; MOVES
		CMP	#$04           	; 8 TO 5
		BNE	BISHOP
		BEQ	NEWP
;		
KNIGHT		LDX	#$10
		STX	MOVEN        	; MOVES
AGNN		JSR	SNGMV         	; 16 TO 9
		LDA	MOVEN
		CMP	#$08
		BNE	AGNN
		BEQ	NEWP
;		
PAWN		LDX	#$06
		STX	MOVEN
P1		JSR	CMOVE         	; RIGHT CAP?
		BVC	P2
		BMI	P2
		JSR	JANUS         	; YES
P2		JSR	RESET
		DEC	MOVEN        	; LEFT CAP?
		LDA	MOVEN
		CMP	#$05
		BEQ	P1
P3		JSR	CMOVE         	; AHEAD
		BVS	NEWP          	; ILLEGAL
		BMI	NEWP
		JSR	JANUS
		LDA	SQUARE       	; GETS TO
		AND	#$F0           	; 3RD RANK?
		CMP	#$20
		BEQ	P3            	; DO DOUBLE
		JMP	NEWP
;		
;      CALCULATE SINGLE STEP MOVES
;      FOR K,N	
;		
SNGMV		JSR	CMOVE        	; CALC MOVE
		BMI	ILL1           	; -IF LEGAL
		JSR	JANUS           ; -EVALUATE
ILL1		JSR	RESET
		DEC	MOVEN
		RTS	
;		
;     CALCULATE ALL MOVES DOWN A
;     STRAIGHT LINE FOR Q,B,R
;		
LINE		JSR	CMOVE         	; CALC MOVE
		BCC	OVL            	; NO CHK
		BVC	LINE		; NOCAP       
OVL		BMI	ILL             ; RETURN
		PHP	
		JSR	JANUS         	; EVALUATE POSN
		PLP	
		BVC	LINE          	; NOT A CAP
ILL		JSR	RESET         	; LINE STOPPED
		DEC	MOVEN         	; NEXT DIR
		RTS	
;		
;      EXCHANGE SIDES FOR REPLY
;      ANALYSIS	
;		
REVERSE		LDX	#$0F
ETC		SEC	
		LDY	BK,X           	; SUBTRACT
		LDA 	#$77           	; POSITION
		SBC  	BOARD,X        	; FROM 77
		STA  	BK,X
		STY  	BOARD,X         ; AND
		SEC	
		LDA	#$77           	; EXCHANGE
		SBC 	BOARD,X        	; PIECES
		STA  	BOARD,X
		DEX	
		BPL   	ETC
		RTS	
;		
;        CMOVE CALCULATES THE TO SQUARE
;        USING SQUARE AND THE MOVE
;       TABLE,  FLAGS SET AS FOLLOWS:
;       N - ILLEGAL MOVE
;       V - CAPTURE (LEGAL UNLESS IN CH)
;       C - ILLEGAL BECAUSE OF CHECK
;       [MY THANKS TO JIM BUTTERFIELD
;        WHO WROTE THIS MORE EFFICIENT
;        VERSION OF CMOVE]
;		
CMOVE		LDA	SQUARE       	; GET SQUARE
		LDX	MOVEN       	; MOVE POINTER
		CLC	
		ADC	MOVEX,X        	; MOVE LIST
CMOVE1		STA	SQUARE       	; NEW POS'N  *** UPGRADE *** entry
		AND	#$88
		BNE	ILLEGAL       	; OFF BOARD
		LDA	SQUARE
;			
		LDX	#$20
LOOP		DEX			; IS TO
		BMI	NO            	; SQUARE
		CMP  	BOARD,X        	; OCCUPIED?
		BNE   	LOOP
;			
		CPX	#$10            ; BY SELF?
		BMI   	ILLEGAL
;			
		LDA	#$7F		; MUST BE CAP!
		ADC	#$01            ; SET V FLAG
		BVS   	SPX 	        ; (JMP)
;			
NO		CLV			; NO CAPTURE
;			
SPX		LDA  	STATE         	; SHOULD WE
		BMI   	RETL           	; DO THE
		CMP	#$08 	        ; CHECK CHECK?
		BPL  	RETL
;			
;        CHKCHK REVERSES SIDES
;       AND LOOKS FOR A KING
;       CAPTURE TO INDICATE
;       ILLEGAL MOVE BECAUSE OF
;       CHECK  SINCE THIS IS
;       TIME CONSUMING, IT IS NOT
;       ALWAYS DONE	
;		
CHKCHK	        PHA			; STATE
		PHP	
		LDA	#$F9
		STA	STATE         	; GENERATE
		STA	INCHEK        	; ALL REPLY
		JSR	MOVE          	; MOVES TO
		JSR	REVERSE       	; SEE IF KING
		JSR	GNM           	; IS IN
		JSR	RUM           	; CHECK
		PLP	
		PLA	
		STA	STATE
		LDA	INCHEK
		BMI	RETL           	; NO - SAFE
		SEC			; YES - IN CHK
		LDA	#$FF
		RTS	
;		
RETL		CLC			; LEGAL
		LDA	#$00            ; RETURN
		RTS	
;		
ILLEGAL	LDA	#$FF
		CLC			; ILLEGAL
		CLV			; RETURN
		RTS	
;		
;       REPLACE PIECE ON CORRECT SQUARE
;		
RESET		LDX	PIECE      	; GET LOGAT
		LDA	BOARD,X        	; FOR PIECE
		STA	SQUARE       	; FROM BOARD
		RTS	
;		
;		
;		
GENRM		JSR	MOVE          	; MAKE MOVE
GENR2		JSR	REVERSE      	; REVERSE BOARD
		JSR	GNM          	; GENERATE MOVES
RUM		JSR	REVERSE   	; REVERSE BACK
;		
;       ROUTINE TO UNMAKE A MOVE MADE BY
;	  MOVE
;		
UMOVE		TSX			; UNMAKE MOVE
		STX	SP1
		LDX	SP2           	; EXCHANGE
		TXS			; STACKS
		PLA			; MOVEN
		STA	MOVEN
		PLA			; CAPTURED
		STA	PIECE        	; PIECE
		TAX	
		PLA			; FROM SQUARE
		STA	BOARD,X
		PLA			; PIECE
		TAX	
		PLA			; TO SOUARE
		STA	SQUARE
		STA	BOARD,X
		JMP	STRV
;		
;       THIS ROUTINE MOVES .PIECE
;       TO .SQUARE, PARAMETERS
;       ARE SAVED IN A STACK TO UNMAKE
;       THE MOVE LATER
;		
MOVE		TSX	
		STX	SP1          	; SWITCH
		LDX	SP2          	; STACKS
		TXS	
		LDA	SQUARE
		PHA			; TO SQUARE
		TAY	
		LDX	#$1F
CHECK		CMP	BOARD,X        	; CHECK FOR
		BEQ	TAKE          	; CAPTURE
		DEX	
		BPL	CHECK
TAKE		LDA	#$CC
		STA	BOARD,X
		TXA			; CAPTURED
		PHA			; PIECE
		LDX	PIECE
		LDA	BOARD,X
		STY	BOARD,X        	; FROM
		PHA			; SQUARE
		TXA	
		PHA			; PIECE
		LDA	MOVEN
		PHA			; MOVEN
STRV		TSX	
		STX	SP2           	; SWITCH
		LDX	SP1           	; STACKS
		TXS			; BACK
		RTS	
;			
;       CONTINUATION OF SUB STRATGY
;       -CHECKS FOR CHECK OR CHECKMATE
;       AND ASSIGNS VALUE TO MOVE
;		
CKMATE	        LDX	BMAXC         	; CAN BLK CAP
		CPX	POINTS       	; MY KING?
		BNE	NOCHEK	
		LDA	#$00           	; GULP!
		BEQ	RETV          	; DUMB MOVE!
;		
NOCHEK	LDX	BMOB         		; IS BLACK
		BNE	RETV          	; UNABLE TO
		LDX	WMAXP        	; MOVE AND
		BNE	RETV          	; KING IN CH?
		LDA	#$FF           	; YES! MATE
;		
RETV		LDX	#$04            ; RESTORE
		STX	STATE        	; STATE=4
;		
;       THE VALUE OF THE MOVE (IN ACCU)
;       IS COMPARED TO THE BEST MOVE AND
;       REPLACES IT IF IT IS BETTER
;		
PUSH		CMP	BESTV         	; IS THIS BEST
		BCC	RETP          	; MOVE SO FAR?
		BEQ	RETP
		STA	BESTV        	; YES!
		LDA	PIECE        	; SAVE IT
		STA	BESTP
		LDA	SQUARE
		STA	BESTM        	; FLASH DISPLAY
RETP	        JMP     POUT            ; AND RTS
;
;       MAIN PROGRAM TO PLAY CHESS
;       *** UPGRADE *** new GO: play from the opening list or think
;
GO		LDX	#$04		; RESET BEST EVALUATION
		STX	BESTV		; SO FAR
		STX	STATE		; STATE = 4; TRAIL MOVES
		LDX	#$12		; ZERO COUNTERS & BIAS
		JSR	GNMX		; GENERATE TRAIL MOVES
		LDY	OMOVE		; OPENING LIST DONE?
		BPL	NODEVP		; - YES, MID-GAME
		LDY	#$E6		; - NO, NEXT DEVP
NEXT		INY
		INY			; INDEX OF DEVP
		STY	OMOVE		; OPENING LIST EMPTY?
		BPL	NODEVP		; - YES, MID-GAME
		LDX	DEVP,Y		; -NO, NEXT DEVP
		STX	PIECE
		LDA	BOARD,X		; DEVP LOCATION
		INY			; INDEX OF FROM
		PHA			; (SAVE DEVP LOCATION)
		TYA			; TRANSFER INDEX OF
		TAX			; FROM INTO X
		PLA			; DEVP LOCATION IN ACCUM
		CMP	FROM,X		; DEVP AT ORIGIN?
		BNE	NEXT		; - NO, GET NEW DEVP
		INX			; INDEX OF TO
		LDA	TO,X		; CHECK LEGALLITY OF DEVP
		JSR	CMOVE1		; FROM .FROM TO .TO
		BMI	NODEVP		; NEQ = ILLEGAL MOVE
		LDX	PIECE		; - LEGAL MOVE
		CPX	#$08		; IS PIECE A PAWN
		BMI	LEGAL		; NEG = NOT PAWN
		BVS	NODEVP		; SET = ILLEGAL PAWN CAPTURE
LEGAL		LDX	FACTOR		; LEGAL OPENING MOVE!!
		STX	BIAS		; SET BIAS TO FACTOR
		LDX	#$04		; EVALUATE OPENING MOVE
		STX	STATE		; AND PUT IT IN BESTV
		JSR	JANUS		; IF ITS THE BEST MOVE
NODEVP		LDX	BESTV		; SO FAR
		CPX	#$0F		; RESIGN OR STALEMATE IF
		JMP	CONT		; BESTV TOO LOW
;		
;       SUBROUTINE TO ENTER THE
;       PLAYER'S MOVE
;		
DISMV		LDX	#$04           	; ROTATE
DROL		ASL	DIS3          	; KEY
		ROL	DIS2         	; INTO
		DEX			; DISPLAY
		BNE	DROL		;
		ORA	DIS3
		STA	DIS3
		STA	SQUARE
		RTS	

;
                 .org $1780
;
;
;       *** UPGRADE *** new STRATGY
;       THE FOLLOWING SUBROUTINE ASSIGNS
;       A VALUE TO THE MOVE UNDER
;       CONSIDERATION AND RETURNS IT IN
;	THE ACCUMULATOR
;

STRATGY LDA	#$80		; EVALUATION = 80 + OR - SCORE
	CLC
	ADC	WMOB		; COMPUTER'S MOBILITY
	LSR A
	CLC
	ADC	#$40		; RESET EVAL TO 80 +OR- SCORE
	ADC	WCC		; COMPUTER'S ATTACK STRENGTH
	SEC
	SBC	BCC		; OPPONENT'S ATTACK STRENGTH
	LSR A
	LSR A			; MOBILITY X 1/16
	LSR A			; ATTACK STRENGTH X 1/8
	CLC
	ADC	#$70		; RESET EVAL TO 80 +OR- SCORE
	ADC	BIAS		; ZERO UNLESS DEVP MOVE
	LDY	OMOVE		; NEGATIVE IF STILL DEVP
	BMI	CAPTEST		; MID-GAME IF POSITIVE
	SEC			; DEDUCT MOBILITY OF THE
	SBC	BKMOB		; OPPONENT'S KING
	LDX	PIECE		; BONUS FOR MOVE INTO
	DEX			; OPPONENT'S KING ZONE
	CPX	#$07		; NOT FOR COMPUTER'S KING
	BCS	CAPTEST		; OR PAWNS
	PHA			; (SAVE EVALUATION)
	LDA	BK		; LOCATION OF OPPONENT'S KING
	SEC
	SBC	#$38		; CALCULATE KING ZONE
	CMP	SQUARE		; MOVE INTO ZONE?
	PLA			; (RESTORE EVALUATION)
	BCS	CAPTEST		; CARRY CLEAR IS IN ZONE
	ADC	#$02		; ADD BONUS, NEAR KING
CAPTEST	LDX	WCAP0		; IF COMPUTER'S CAPTURE
	CPX	BMAXC		; IS NOT GREATER THAN
	BCC	QUIT		; OR EQUAL OPP, QUIT
MOVEOK	CLC			; PASSES CAPTURE TEST
	ADC	#$20		; POINTS FOR GOOD MOVE
QUIT	ADC	WCAP0		; POINTS FOR CAPTURE
	SEC			; POINTS FOR OPPONENT'S
	SBC	BMAXC		; MAX CAPTURE IN REPLY
	JMP	CKMATE		; TEST FOR CHECKMATE
;
;       *** UPGRADE *** end of GO, moved here
;
CONT	BCC	MATE		; (ORIGINAL MICROCHESS
MV2	LDX	BESTP		; CODING)
	LDA	BOARD,X		; MOVE AND DISPLAY THE
	STA	BESTV		; BEST MOVE
	STX	PIECE
	LDA	BESTM
	STA	SQUARE
	JSR	MOVE
	JMP	CHESS		; END COMPUTER'S TURN
MATE	LDA	#$FF		; RESIGN OR
	RTS			; STALEMATE
;
;       *** UPGRADE *** count legal moves of the opponent's King
;
BKMOVE	BNE	OUTBK		; RTS IF STATE NOT ZERO
	CMP	#$00		; RTS IF NOT OPP KING'S
	BNE	OUTBK		; MOVE
	INC	BKMOB		; COUNT LEGAL OPP KING
OUTBK	RTS			; MOVES

;
;
; end of file
;
                .END
