    .text
    .align 2

| ============================================================================
| DEL 1: GENESIS MAIN-CPU RUTINER (Körs på Mega Drive / 32X-sidan)
| ============================================================================
    .global SCD_Init
    .global SCD_PlayTrack
    .global SCD_Stop

SCD_Init:
    cmpi.l  #0x53454741, 0x415800   | Kolla efter "SEGA" på $415800 (Mode 1)
    bne.s   1f                      | Avbryt om ingen Sega CD är inkopplad

    move.w  #0x2700, %sr            | Stäng av interrupts
    move.b  #0x02, 0xA12001         | Sätt Sub-CPU i Reset, begär PRG-RAM
2:  btst    #1, 0xA12001            | Vänta på buss-åtkomst
    beq.s   2b

    | Kopiera Sub-CPU-programmet till PRG-RAM ($426000 = Sub-CPU $006000)
    lea     Sub_Start(%pc), %a0
    lea     0x426000, %a1
    move.w  #((Sub_End - Sub_Start) / 4) - 1, %d0
3:  move.l  (%a0)+, (%a1)+
    dbra    %d0, 3b

    move.b  #0x01, 0xA12001         | Släpp Sub-CPU från Reset
    move.w  #0x2000, %sr            | Slå på interrupts igen
1:  rts

| Skicka kommando för att spela CD-spår (spårnummer i d0.w)
SCD_PlayTrack:
    cmpi.l  #0x53454741, 0x415800
    bne.s   1f
    move.w  %d0, 0xA12012           | Skriv spårnummer till Comm Reg 1
    move.w  #0x0001, 0xA12010       | Kommando 1 = Spela spår (loop)
2:  tst.w   0xA12020                | Vänta tills Sub-CPU kvitterat
    beq.s   2b
    move.w  #0x0000, 0xA12010       | Nollställ kommando
1:  rts

| Stoppa CD-musik
SCD_Stop:
    cmpi.l  #0x53454741, 0x415800
    bne.s   1f
    move.w  #0x0002, 0xA12010       | Kommando 2 = Stoppa CD
2:  tst.w   0xA12020
    beq.s   2b
    move.w  #0x0000, 0xA12010
1:  rts

| ============================================================================
| DEL 2: SEGA CD SUB-CPU PROGRAM (Kopieras till $006000 i Sega CD RAM)
| ============================================================================
    .align 4
Sub_Start:
    | Sub-CPU Header (Krävs av Sega CD BIOS)
    .ascii  "MAIN       "
    .byte   0x00, 0x01, 0x00, 0x00
    .long   0x00000000
    .long   0x00000000
    .long   0x00000020              | Offset till User Header
    .long   0x00000000

    | User Header (Pekar på Init, Main och INT2)
    .word   0x0018                  | Offset till Sub_Init
    .word   0x001E                  | Offset till Sub_Main
    .word   0x0046                  | Offset till Sub_Int2
    .word   0x0000

Sub_Init:
    move.b  #0x00, 0xFF8003         | Sätt Word RAM till 2M-läge
    rts

Sub_Main:
    move.w  0xFF8010, %d0           | Läs kommando från Genesis ($A12010)
    beq.s   Sub_Main                | Vänta om inget kommando finns

    cmpi.w  #1, %d0
    beq.s   Cmd_Play
    cmpi.w  #2, %d0
    beq.s   Cmd_Stop
    bra.s   Cmd_Done

Cmd_Play:
    lea     Track_Arg(%pc), %a0
    move.w  0xFF8012, (%a0)         | Hämta spårnummer ($A12012)
    move.w  #0x0011, %d0            | _CDBIOS: MSCPLAYR (Spela och loopa)
    jsr     0x005F22                | Anropa Sega CD BIOS
    bra.s   Cmd_Done

Cmd_Stop:
    move.w  #0x0013, %d0            | _CDBIOS: MSCSTOP (Stoppa CD)
    jsr     0x005F22

Cmd_Done:
    move.w  #0x0001, 0xFF8020       | Kvittera till Genesis ($A12020)
1:  tst.w   0xFF8010                | Vänta tills Genesis nollställer kommandot
    bne.s   1b
    move.w  #0x0000, 0xFF8020       | Nollställ kvittens
    bra.s   Sub_Main

Sub_Int2:
    rts

Track_Arg:
    .word   0x0002                  | Standardspår 2

    .align 4
Sub_End:
