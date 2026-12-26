; ---------------------------------------------------------------------------
; Subroutine to make Sonic walk/run
; ---------------------------------------------------------------------------

; ||||||||||||||| S U B R O U T I N E |||||||||||||||||||||||||||||||||||||||

Sonic_Move:				; XREF: Obj01_MdNormal
		bsr.w	Sonic_CheckBoost	; Kontrollera Boost (B-knapp i fart)
		bsr.w	Sonic_UpdateDash	; Hantera pågående Spindash / Peel-out
		move.w	(v_sonspeedmax).w,d6
		move.w	(v_sonspeedacc).w,d5
		move.w	(v_sonspeeddec).w,d4
		tst.b	(f_slidemode).w
		bne.w	loc_12FEE
		tst.w	$3E(a0)
		bne.w	Sonic_ResetScr
		btst	#bitL,(v_jpadhold2).w ; is left being pressed?
		beq.s	@notleft	; if not, branch
		bsr.w	Sonic_MoveLeft

@notleft:
		btst	#bitR,(v_jpadhold2).w ; is right being pressed?
		beq.s	@notright	; if not, branch
		bsr.w	Sonic_MoveRight

@notright:
		move.b	obAngle(a0),d0
		addi.b	#$20,d0
		andi.b	#$C0,d0		; is Sonic on a slope?
		bne.w	Sonic_ResetScr	; if yes, branch
		tst.w	obInertia(a0)	; is Sonic moving?
		bne.w	Sonic_ResetScr	; if yes, branch
		bclr	#5,obStatus(a0)
		move.b	#id_Wait,obAnim(a0) ; use "standing" animation
		btst	#3,obStatus(a0)
		beq.s	Sonic_Balance
		moveq	#0,d0
		move.b	$3D(a0),d0
		lsl.w	#6,d0
		lea	(v_objspace).w,a1
		lea	(a1,d0.w),a1
		tst.b	obStatus(a1)
		bmi.s	Sonic_LookUp
		moveq	#0,d1
		move.b	obActWid(a1),d1
		move.w	d1,d2
		add.w	d2,d2
		subq.w	#4,d2
		add.w	obX(a0),d1
		sub.w	obX(a1),d1
		cmpi.w	#4,d1
		blt.s	loc_12F6A
		cmp.w	d2,d1
		bge.s	loc_12F5A
		bra.s	Sonic_LookUp
; ===========================================================================

Sonic_Balance:
		jsr	(ObjFloorDist).l
		cmpi.w	#$C,d1
		blt.s	Sonic_LookUp
		cmpi.b	#3,$36(a0)
		bne.s	loc_12F62

loc_12F5A:
		bclr	#0,obStatus(a0)
		bra.s	loc_12F70
; ===========================================================================

loc_12F62:
		cmpi.b	#3,$37(a0)
		bne.s	Sonic_LookUp

loc_12F6A:
		bset	#0,obStatus(a0)

loc_12F70:
		move.b	#id_Balance,obAnim(a0)
		bra.s	Sonic_ResetScr
; ===========================================================================

Sonic_LookUp:
		btst	#bitUp,(v_jpadhold2).w
		beq.s	Sonic_Duck	; if not, branch
		move.b	(v_jpadpress2).w,d0
		andi.b	#btnABC,d0	; Trycks A, B eller C ner medan man tittar upp?
		bne.w	Sonic_StartPeelOut ; Starta Peel-out!
		move.b	#id_LookUp,obAnim(a0)
		cmpi.w	#$C8,(v_lookshift).w
		beq.s	loc_12FC2
		addq.w	#2,(v_lookshift).w
		bra.s	loc_12FC2
; ===========================================================================

Sonic_Duck:
		btst	#bitDn,(v_jpadhold2).w
		beq.s	Sonic_ResetScr	; if not, branch
		move.b	(v_jpadpress2).w,d0
		andi.b	#btnABC,d0	; Trycks A, B eller C ner medan man duckar?
		bne.w	Sonic_StartSpindash ; Starta Spindash!
		move.b	#id_Duck,obAnim(a0) ; use "ducking" animation
		cmpi.w	#8,(v_lookshift).w
		beq.s	loc_12FC2
		subq.w	#2,(v_lookshift).w
		bra.s	loc_12FC2
; ===========================================================================

Sonic_ResetScr:
		cmpi.w	#$60,(v_lookshift).w ; is screen in its default position?
		beq.s	loc_12FC2	; if yes, branch
		bcc.s	loc_12FBE
		addq.w	#4,(v_lookshift).w ; move screen back to default

loc_12FBE:
		subq.w	#2,(v_lookshift).w ; move screen back to default

loc_12FC2:
		move.b	(v_jpadhold2).w,d0
		andi.b	#btnL+btnR,d0	; is left/right pressed?
		bne.s	loc_12FEE	; if yes, branch
		move.w	obInertia(a0),d0
		beq.s	loc_12FEE
		bmi.s	loc_12FE2
		sub.w	d5,d0
		bcc.s	loc_12FDC
		move.w	#0,d0

loc_12FDC:
		move.w	d0,obInertia(a0)
		bra.s	loc_12FEE
; ===========================================================================

loc_12FE2:
		add.w	d5,d0
		bcc.s	loc_12FEA
		move.w	#0,d0

loc_12FEA:
		move.w	d0,obInertia(a0)

loc_12FEE:
		move.b	obAngle(a0),d0
		jsr	(CalcSine).l
		muls.w	obInertia(a0),d1
		asr.l	#8,d1
		move.w	d1,obVelX(a0)
		muls.w	obInertia(a0),d0
		asr.l	#8,d0
		move.w	d0,obVelY(a0)

loc_1300C:
		move.b	obAngle(a0),d0
		addi.b	#$40,d0
		bmi.s	locret_1307C
		move.b	#$40,d1
		tst.w	obInertia(a0)
		beq.s	locret_1307C
		bmi.s	loc_13024
		neg.w	d1

loc_13024:
		move.b	obAngle(a0),d0
		add.b	d1,d0
		move.w	d0,-(sp)
		bsr.w	Sonic_WalkSpeed
		move.w	(sp)+,d0
		tst.w	d1
		bpl.s	locret_1307C
		asl.w	#8,d1
		addi.b	#$20,d0
		andi.b	#$C0,d0
		beq.s	loc_13078
		cmpi.b	#$40,d0
		beq.s	loc_13066
		cmpi.b	#$80,d0
		beq.s	loc_13060
		add.w	d1,obVelX(a0)
		bset	#5,obStatus(a0)
		move.w	#0,obInertia(a0)
		rts	
; ===========================================================================

loc_13060:
		sub.w	d1,obVelY(a0)
		rts	
; ===========================================================================

loc_13066:
		sub.w	d1,obVelX(a0)
		bset	#5,obStatus(a0)
		move.w	#0,obInertia(a0)
		rts	
; ===========================================================================

loc_13078:
		add.w	d1,obVelY(a0)

locret_1307C:
		rts	
; End of function Sonic_Move


; ||||||||||||||| S U B R O U T I N E |||||||||||||||||||||||||||||||||||||||


Sonic_MoveLeft:				; XREF: Sonic_Move
		move.w	obInertia(a0),d0
		beq.s	loc_13086
		bpl.s	loc_130B2

loc_13086:
		bset	#0,obStatus(a0)
		bne.s	loc_1309A
		bclr	#5,obStatus(a0)
		move.b	#1,obNextAni(a0)

loc_1309A:
		sub.w	d5,d0
		move.w	d6,d1
		neg.w	d1
		cmp.w	d1,d0
		bgt.s	loc_130A6
		move.w	d1,d0

loc_130A6:
		move.w	d0,obInertia(a0)
		move.b	#id_Walk,obAnim(a0) ; use walking animation
		rts	
; ===========================================================================

loc_130B2:
		sub.w	d4,d0
		bcc.s	loc_130BA
		move.w	#-$80,d0

loc_130BA:
		move.w	d0,obInertia(a0)
		move.b	obAngle(a0),d0
		addi.b	#$20,d0
		andi.b	#$C0,d0
		bne.s	locret_130E8
		cmpi.w	#$400,d0
		blt.s	locret_130E8
		move.b	#id_Stop,obAnim(a0) ; use "stopping" animation
		bclr	#0,obStatus(a0)
		sfx	sfx_Skid	; play stopping sound

locret_130E8:
		rts	
; End of function Sonic_MoveLeft


; ||||||||||||||| S U B R O U T I N E |||||||||||||||||||||||||||||||||||||||


Sonic_MoveRight:			; XREF: Sonic_Move
		move.w	obInertia(a0),d0
		bmi.s	loc_13118
		bclr	#0,obStatus(a0)
		beq.s	loc_13104
		bclr	#5,obStatus(a0)
		move.b	#1,obNextAni(a0)

loc_13104:
		add.w	d5,d0
		cmp.w	d6,d0
		blt.s	loc_1310C
		move.w	d6,d0

loc_1310C:
		move.w	d0,obInertia(a0)
		move.b	#id_Walk,obAnim(a0) ; use walking animation
		rts	
; ===========================================================================

loc_13118:
		add.w	d4,d0
		bcc.s	loc_13120
		move.w	#$80,d0

loc_13120:
		move.w	d0,obInertia(a0)
		move.b	obAngle(a0),d0
		addi.b	#$20,d0
		andi.b	#$C0,d0
		bne.s	locret_1314E
		cmpi.w	#-$400,d0
		bgt.s	locret_1314E
		move.b	#id_Stop,obAnim(a0) ; use "stopping" animation
		bset	#0,obStatus(a0)
		sfx	sfx_Skid	; play stopping sound

locret_1314E:
		rts	
; End of function Sonic_MoveRight

; ===========================================================================
; Subroutines for Spindash, Super Peel-out & Boost
; ===========================================================================

Sonic_StartSpindash:
		move.b	#1,$3A(a0)		; Läge 1 = Spindash
		clr.b	$3B(a0)			; Nollställ laddning
		move.b	#id_Roll,obAnim(a0)
		sfx	sfx_Roll
		addq.l	#4,sp			; Hoppa över vanlig markrörelse
		rts

Sonic_StartPeelOut:
		move.b	#2,$3A(a0)		; Läge 2 = Peel-out
		clr.b	$3B(a0)
		move.b	#id_Run,obAnim(a0)
		sfx	sfx_Roll
		addq.l	#4,sp
		rts

Sonic_UpdateDash:
		move.b	$3A(a0),d0
		beq.s	@NotDashing		; Inte i Spindash eller Peel-out
		cmpi.b	#1,d0
		beq.s	@DoSpindash

; --- PEEL-OUT LADDNING & SLÄPP ---
@DoPeelOut:
		btst	#bitUp,(v_jpadhold2).w	; Hålls Upp fortfarande inne?
		beq.s	@ReleasePeelOut		; Om släppt -> skjut iväg!
		move.b	#id_Run,obAnim(a0)
		move.b	(v_jpadpress2).w,d0
		andi.b	#btnABC,d0
		beq.s	@HoldDash
		cmpi.b	#8,$3B(a0)
		bcc.s	@HoldDash
		addq.b	#2,$3B(a0)
		sfx	sfx_Roll
		bra.s	@HoldDash

@ReleasePeelOut:
		clr.b	$3A(a0)
		move.w	#$C00,d0		; Toppfart för Peel-out
		btst	#0,obStatus(a0)		; Kolla riktning (vänster/höger)
		beq.s	@PeelRight
		neg.w	d0
@PeelRight:
		move.w	d0,obInertia(a0)
		move.b	#id_Run,obAnim(a0)
		sfx	sfx_Teleport		; Ljud vid utskjutning
		rts

; --- SPINDASH LADDNING & SLÄPP ---
@DoSpindash:
		btst	#bitDn,(v_jpadhold2).w	; Hålls Ner fortfarande inne?
		beq.s	@ReleaseSpindash	; Om släppt -> rulla iväg!
		move.b	#id_Roll,obAnim(a0)
		move.b	(v_jpadpress2).w,d0
		andi.b	#btnABC,d0
		beq.s	@HoldDash
		cmpi.b	#8,$3B(a0)
		bcc.s	@HoldDash
		addq.b	#2,$3B(a0)
		sfx	sfx_Roll
		bra.s	@HoldDash

@ReleaseSpindash:
		clr.b	$3A(a0)
		moveq	#0,d0
		move.b	$3B(a0),d0
		lsl.w	#7,d0			; Multiplicera laddning med $80
		addi.w	#$800,d0		; Basfart $800 upp till $C00
		btst	#0,obStatus(a0)
		beq.s	@SpinRight
		neg.w	d0
@SpinRight:
		move.w	d0,obInertia(a0)
		move.b	#$E,obHeight(a0)
		move.b	#7,obWidth(a0)
		move.b	#id_Roll,obAnim(a0)
		bset	#2,obStatus(a0)		; Sätt rull-flagga
		addq.w	#5,obY(a0)
		sfx	sfx_Teleport
		rts

@HoldDash:
		clr.w	obInertia(a0)
		clr.w	obVelX(a0)
		addq.l	#4,sp			; Lås Sonic på plats medan han laddar
@NotDashing:
		rts

; --- BOOST (Tryck B medan du redan rör dig på marken) ---
Sonic_CheckBoost:
		tst.b	$3A(a0)			; Boosta inte om vi laddar dash
		bne.s	@NoBoost
		tst.w	obInertia(a0)		; Står Sonic helt stilla? (Då ska B hoppa)
		beq.s	@NoBoost
		move.b	(v_jpadpress2).w,d0
		andi.b	#btnB,d0		; Trycks B-knappen ner i fart?
		beq.s	@NoBoost

		move.w	#$B00,d0		; Boost-hastighet
		btst	#0,obStatus(a0)
		beq.s	@BoostRight
		neg.w	d0
@BoostRight:
		move.w	d0,obInertia(a0)
		sfx	sfx_Teleport
@NoBoost:
		rts
