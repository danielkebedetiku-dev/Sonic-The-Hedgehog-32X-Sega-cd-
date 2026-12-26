; ============================================================================
; DEL 1: GENESIS MAIN-CPU RUTINER (Körs på Mega Drive / 32X-sidan)
; ============================================================================

SCD_Init:
		cmpi.l	#"SEGA",$415800		; Kolla efter "SEGA" på $415800 (Mode 1)
		bne.s	@NoSCD			; Hoppa över om ingen Sega CD är inkopplad

		move.w	#$2700,sr		; Stäng av interrupts
		move.b	#$02,$A12001		; Sätt Sub-CPU i Reset, begär PRG-RAM
@WaitBus:
		btst	#1,$A12001		; Vänta på buss-åtkomst
		beq.s	@WaitBus

		; Kopiera Sub-CPU-programmet till PRG-RAM ($426000 = Sub-CPU $006000)
		lea	SCD_SubStart(pc),a0
		lea	$426000,a1
		move.w	#((SCD_SubEnd-SCD_SubStart)/4)-1,d0
@CopyLoop:
		move.l	(a0)+,(a1)+
		dbf	d0,@CopyLoop

		move.b	#$01,$A12001		; Släpp Sub-CPU från Reset
		move.w	#$2000,sr		; Slå på interrupts igen
@NoSCD:
		rts

; Skicka kommando för att spela CD-spår (spårnummer i d0.w)
SCD_PlayTrack:
		cmpi.l	#"SEGA",$415800
		bne.s	@DonePlay
		move.w	d0,$A12012		; Skriv spårnummer till Comm Reg 1
		move.w	#$0001,$A12010		; Kommando 1 = Spela spår (loop)
@WaitAckPlay:
		tst.w	$A12020			; Vänta tills Sub-CPU kvitterat
		beq.s	@WaitAckPlay
		move.w	#$0000,$A12010		; Nollställ kommando
@DonePlay:
		rts

; Stoppa CD-musik
SCD_Stop:
		cmpi.l	#"SEGA",$415800
		bne.s	@DoneStop
		move.w	#$0002,$A12010		; Kommando 2 = Stoppa CD
@WaitAckStop:
		tst.w	$A12020
		beq.s	@WaitAckStop
		move.w	#$0000,$A12010
@DoneStop:
		rts

; ============================================================================
; DEL 2: SEGA CD SUB-CPU PROGRAM (Kopieras till $006000 i Sega CD RAM)
; ============================================================================
		even
SCD_SubStart:
		; Sub-CPU Header (Krävs av Sega CD BIOS)
		dc.b	"MAIN        "		; Exakt 12 bytes (jämnt!)
		dc.b	$00,$01,$00,$00
		dc.l	$00000000
		dc.l	$00000000
		dc.l	$00000020		; Offset till User Header
		dc.l	$00000000

		; User Header (Pekar på Init, Main och INT2)
		dc.w	$0018			; Offset till Sub_Init
		dc.w	$001E			; Offset till Sub_Main
		dc.w	$0046			; Offset till Sub_Int2
		dc.w	$0000

Sub_Init:
		move.b	#$00,$FF8003		; Sätt Word RAM till 2M-läge
		rts

Sub_Main:
		move.w	$FF8010,d0		; Läs kommando från Genesis ($A12010)
		beq.s	Sub_Main		; Vänta om inget kommando finns

		cmpi.w	#1,d0
		beq.s	@CmdPlay
		cmpi.w	#2,d0
		beq.s	@CmdStop
		bra.s	@CmdDone

@CmdPlay:
		lea	@TrackArg(pc),a0
		move.w	$FF8012,(a0)		; Hämta spårnummer ($A12012)
		move.w	#$0011,d0		; _CDBIOS: MSCPLAYR (Spela och loopa)
		jsr	$005F22			; Anropa Sega CD BIOS
		bra.s	@CmdDone

@CmdStop:
		move.w	#$0013,d0		; _CDBIOS: MSCSTOP (Stoppa CD)
		jsr	$005F22

@CmdDone:
		move.w	#$0001,$FF8020		; Kvittera till Genesis ($A12020)
@WaitClear:
		tst.w	$FF8010			; Vänta tills Genesis nollställer kommandot
		bne.s	@WaitClear
		move.w	#$0000,$FF8020		; Nollställ kvittens
		bra.s	Sub_Main

Sub_Int2:
		rts

@TrackArg:
		dc.w	$0002			; Standardspår 2

		even
SCD_SubEnd:
