; i2c
; Sauvegardé le 30/11/26 20:46
; Émulateur Z80 — Assembleur Complet
;============================================================

; =============================================================================
;  TEST I2C ISOLE - clignotement du retro-eclairage du module PCF8574
;  Independant du programme principal (pas de RAM, pas de LCD parallele).
;
;  Il essaie 4 configurations, chacune fait N clignotements puis une pause :
;     1 clignotement  : SDA=bit6  SCL=bit7  adresse $4E ($27)
;     2 clignotements : SDA=bit6  SCL=bit7  adresse $7E ($3F)
;     3 clignotements : SDA=bit7  SCL=bit6  adresse $4E ($27)
;     4 clignotements : SDA=bit7  SCL=bit6  adresse $7E ($3F)
;  Le nombre de clignotements du retro-eclairage = la bonne configuration.
; =============================================================================
PIO1_INST_LCD   EQU     $21                     ; Port B PIO1 : bit6/bit7 = I2C
PIO1_CTRL_INST  EQU     $23                     ; controle Port B PIO1
OUTPUT_MODE     EQU     $0F                     ; mode 0 : 8 bits en sortie
BACKLIGHT_ON    EQU     $08                     ; PCF8574 P3 = retro-eclairage
;
.org      $0000
START:
            LD      A, OUTPUT_MODE
            OUT     (PIO1_CTRL_INST), A     ; Port B en sortie
;
MAIN:
            LD      D, $40                  ; masque SDA = bit 6
            LD      E, $80                  ; masque SCL = bit 7
            LD      L, $4E                  ; adresse ecriture $27
            LD      C, 1                    ; 1 clignotement
            CALL    BLINK
;
            LD      D, $40
            LD      E, $80
            LD      L, $7E                  ; adresse ecriture $3F
            LD      C, 2                    ; 2 clignotements
            CALL    BLINK
;
            LD      D, $80                  ; masque SDA = bit 7
            LD      E, $40                  ; masque SCL = bit 6
            LD      L, $4E
            LD      C, 3                    ; 3 clignotements
            CALL    BLINK
;
            LD      D, $80
            LD      E, $40
            LD      L, $7E
            LD      C, 4                    ; 4 clignotements
            CALL    BLINK
            JP      MAIN
;
; BLINK : C = nombre de clignotements, D = masque SDA, E = masque SCL, L = adresse
BLINK:
BL1:
            LD      A, BACKLIGHT_ON
            CALL    SEND1                   ; retro-eclairage allume
            CALL    LDLY
            LD      A, $00
            CALL    SEND1                   ; retro-eclairage eteint
            CALL    LDLY
            DEC     C
            JR      NZ, BL1
            CALL    LDLY                    ; pause entre deux configurations
            CALL    LDLY
            RET
;
; SEND1 : trame I2C complete  START | adresse L | octet A | STOP
SEND1:
            PUSH    AF                      ; sauvegarde l'octet a envoyer
            LD      A, 1
            CALL    PUT                     ; SDA=1 SCL=0
            LD      A, 3
            CALL    PUT                     ; SDA=1 SCL=1 : bus au repos
            LD      A, 2
            CALL    PUT                     ; SDA=0 SCL=1 : START
            LD      A, 0
            CALL    PUT                     ; SDA=0 SCL=0
            LD      A, L
            CALL    WBYTE                   ; adresse esclave
            POP     AF
            CALL    WBYTE                   ; octet de donnees
            LD      A, 0
            CALL    PUT                     ; SDA=0 SCL=0
            LD      A, 2
            CALL    PUT                     ; SDA=0 SCL=1
            LD      A, 3
            CALL    PUT                     ; SDA=1 SCL=1 : STOP
            RET
;
; WBYTE : envoie A (MSB en premier) + une impulsion d'horloge pour l'ACK
WBYTE:
            PUSH    HL
            PUSH    BC
            LD      H, A                    ; H = octet a envoyer
            LD      B, 8
WB1:
            LD      A, H
            RLA                             ; bit 7 -> Carry
            LD      H, A
            LD      A, 0                    ; LD ne change pas le Carry
            JR      NC, WB2
            LD      A, 1                    ; bit = 1 -> SDA=1
WB2:
            CALL    PUT                     ; SDA=bit, SCL=0
            OR      2
            CALL    PUT                     ; SCL=1 : l'esclave lit SDA
            AND     1
            CALL    PUT                     ; SCL=0
            DJNZ    WB1
            LD      A, 1
            CALL    PUT                     ; SDA relache, SCL=0
            LD      A, 3
            CALL    PUT                     ; SCL=1 : slot ACK
            LD      A, 1
            CALL    PUT                     ; SCL=0
            POP     BC
            POP     HL
            RET
;
; PUT : A bit0 = niveau SDA, bit1 = niveau SCL  ->  ecrit sur le Port B
;       utilise D (masque SDA) et E (masque SCL). Preserve A, BC.
PUT:
            PUSH    AF
            PUSH    BC
            LD      C, A
            XOR     A
            BIT     0, C
            JR      Z, PUT1
            OR      D                       ; SDA a 1
PUT1:
            BIT     1, C
            JR      Z, PUT2
            OR      E                       ; SCL a 1
PUT2:
            OUT     (PIO1_INST_LCD), A
            CALL    DLY
            POP     BC
            POP     AF
            RET
;
; DLY : court delai entre deux changements de ligne
DLY:
            NOP
            NOP
            NOP
            NOP
            NOP
            RET
;
; LDLY : long delai visible (environ 0,5 s), preserve AF et DE
LDLY:
            PUSH    AF
            PUSH    DE
            LD      DE, $0000               ; 65536 tours
LDLY1:
            DEC     DE
            LD      A, D
            OR      E
            JR      NZ, LDLY1
            POP     DE
            POP     AF
            RET