; langage sans majuscule: routine délai mieu
; Sauvegardé le 06.12.2026 10:34:54
; Émulateur Z80 — github.com/Random-pnj/ASM-z80

; langage
;Modifications dans le fichier :

;ENTER_PRESSED â appelle maintenant TOKENIZE au lieu de CLEAR_SCREEN
;TOKENIZE (nouveau) â dispatch vers PRINT / CLS / PEEK / POKE / LET
;MATCH_KW (nouveau) â comparaison mot-clÃ© avec HL avancÃ© si match
;CMD_PRINT (nouveau) â PRINT "texte" ou PRINT A (variable)
;CMD_CLS (nouveau) â alias propre pour CLEAR_SCREEN
;CMD_PEEK (nouveau) â lit un octet en mÃ©moire : PEEK $0800
;CMD_POKE (nouveau) â Ã©crit en mÃ©moire : POKE $0810,$3E
;CMD_LET (nouveau) â affecte une variable : LET A=5
;PARSE_HEX16 / PARSE_HEX8 / HEX_NIBBLE (nouveau) â parseur hexadÃ©cimal pour PEEK/POKE
;VAR_BASE ($0858) â 26 octets RAM pour les variables AâZ
;Mots-clÃ©s : KW_PRINT, KW_CLS, KW_PEEK, KW_POKE, KW_LET en ROM

;Ce que tu peux tester sur l'Ã©mulateur :

;CLS
;PRINT "HELLO"
;LET A=7
;PRINT A
;PEEK $0800
;POKE $0810,$3E


; SauvegardÃ© le 01/12/26 20:57
; Ãmulateur Z80 â Assembleur Complet
;============================================================

; base optimisÃ© test routine init lcd
; SauvegardÃ© le 22.11.2026 21:04:15
; Ãmulateur Z80 â github.com/Random-pnj/ASM-z80
;
; base optimisÃ© avec annotation
; SauvegardÃ© le 04/03/26 08:04
; Ãmulateur Z80 â Assembleur Complet
;============================================================
;
;===============================================================================
;  Z80 BREADBOARD COMPUTER - random_k200_probable.asm
;  LCD 128x64 | Clavier TRS-80 CoCo2 | 4x PIO Z80
;===============================================================================
;
;--- PIO 1 : LCD 128x64 -------------------------------------------------------
PIO1_DATA_LCD   EQU     $20                     ; Port A : donnÃ©es LCD
PIO1_INST_LCD   EQU     $21                     ; Port B : contrÃ´le LCD
PIO1_CTRL_DATA  EQU     $22                     ; Registre contrÃ´le Port A
PIO1_CTRL_INST  EQU     $23                     ; Registre contrÃ´le Port B
;
;--- PIO 2 : Clavier ----------------------------------------------------------
DATAA           EQU     $40                     ; Port A : scan lignes (sortie)
DATAB           EQU     $41                     ; Port B : lecture colonnes (entrÃ©e)
CTRLA           EQU     $42                     ; Registre contrÃ´le Port A
CTRLB           EQU     $43                     ; Registre contrÃ´le Port B
;
;--- PIO 3 : RÃ©serve ----------------------------------------------------------
DATAA_3         EQU     $60
DATAB_3         EQU     $61
CTRLA_3         EQU     $62
CTRLB_3         EQU     $63
;
;--- PIO 4 : Interruptions ----------------------------------------------------
DATAA_4         EQU     $80
DATAB_4         EQU     $81
CTRLA_4         EQU     $82
CTRLB_4         EQU     $83
;
;--- Modes LCD ----------------------------------------------------------------
GRAPH_MODE      EQU     $3E                     ; Commande init LCD mode graphique 128x64
TEXT_MODE       EQU     $0e                     ; Commande init LCD mode texte 2x16
CLR_LCD         EQU     $01
CRS_BLINK       EQU     $0f
CRS_HOME        EQU     $02
;
;--- Signaux contrÃ´le LCD (cÃ¢blÃ©s sur Port B PIO1) ----------------------------
RS              EQU     %00000001               ; Register Select : 0=commande / 1=donnÃ©e
RW              EQU     %00000100               ; Read/Write      : 0=Ã©criture / 1=lecture
EP              EQU     %00000010               ; Enable          : front montant valide le bus
;--- Modes PIO ----------------------------------------------------------------
;
OUTPUT_MODE     EQU     $0F                     ; Mode 0 : 8 bits sortie
INPUT_MODE      EQU     $4F                     ; Mode 1 : 8 bits entrÃ©e
BIDIRECTIONAL_MODE  EQU     $8F                 ; Mode 2 : bidirectionnel (Port A seulement)
BIT_CONTROL_MODE    EQU     $CF                 ; Mode 3 : contrÃ´le bit Ã  bit
ENABLE_INTERRUPT    EQU     $83                 ; Active les interruptions PIO
DISABLE_INTERRUPT   EQU     $03                 ; DÃ©sactive les interruptions PIO
;
;--- Divers -------------------------------------------------------------------
CHAR_BUFFER_SIZE    EQU     40                  ; Taille max du buffer de saisie clavier
;

;===============================================================================
;  CARTE MÃMOIRE RAM â base $0800
;  Toutes les variables sont des EQU calculÃ©s sÃ©quentiellement.
;  Pour dÃ©placer la RAM, modifier RAM_BASE uniquement.
;===============================================================================
;
RAM_BASE        EQU     $8000                   ; ram
;
DEBUT_RAM       EQU     RAM_BASE+0              ; $0800 â marqueur init ($AA)
KEYBOARD_PTR    EQU     RAM_BASE+1              ; $0801 â pointeur position clavier
CARRIAGE_RET    EQU     RAM_BASE+2              ; $0802 â retour chariot
LCD_AC_X        EQU     RAM_BASE+3              ; $0803 â adresse X curseur graphique (2 oct)
LCD_AC_Y        EQU     RAM_BASE+5              ; $0805 â adresse Y curseur graphique (2 oct)
POS_X           EQU     RAM_BASE+7              ; $0807 â position X texte (2 oct)
POS_Y           EQU     RAM_BASE+9              ; $0809 â position Y texte (2 oct)
MEM_POINTER     EQU     RAM_BASE+11             ; $080B â pointeur PRINT_MEM (2 oct)
ROW             EQU     RAM_BASE+13             ; $080D â ligne courante
COLUMN          EQU     RAM_BASE+14             ; $080E â colonne courante
PIO_TEST        EQU     RAM_BASE+15             ; $080F â octet tournant diagnostic
DISPLAY_MODE    EQU     RAM_BASE+16             ; $0810 â mode LCD ($0E texte / $3E graphique)
COUNTER         EQU     RAM_BASE+17             ; $0811 â compteur IRQ 16 bits (2 oct)
COUNTER_2       EQU     RAM_BASE+19             ; $0813 â compteur secondaire (2 oct)
BUFPTR          EQU     RAM_BASE+21             ; $0815 â pointeur buffer BINâDEC (2 oct)
CURLEN          EQU     RAM_BASE+23             ; $0817 â longueur courante buffer BINâDEC
NGFLAG          EQU     RAM_BASE+24             ; $0818 â signe BINâDEC (0=positif)
DECIMAL_OUT_BUFFER  EQU     RAM_BASE+25         ; $0819 â buffer sortie dÃ©cimale (8 oct)
DISPLAY         EQU     RAM_BASE+33             ; $0821 â passes affichage graphique (2 oct)
KEY_BUFFER      EQU     RAM_BASE+35             ; $0823 â derniÃ¨re touche lue (2 oct)
MEM_BUFFER      EQU     RAM_BASE+37             ; $0825 â buffer mÃ©moire test "12345\0" (6 oct)
BIT_BUFFER      EQU     RAM_BASE+43             ; $082B â buffer bits divers (2 oct)
CURSEUR_ADR     EQU     RAM_BASE+45             ; $082D â offset curseur texte (0 Ã  $40)
CHAR_POS        EQU     RAM_BASE+46             ; $082E â index courant CHAR_BUFFER
CHAR_IN         EQU     RAM_BASE+47             ; $082F â registre lecture IR/port
;
CHAR_BUFFER     EQU     RAM_BASE+48             ; $0830 â buffer saisie clavier (40 oct)
;
;--- Variables BASIC (26 variables A-Z, 1 octet chacune) ----------------------
VAR_BASE        EQU     RAM_BASE+88             ; $0858 â variables A($0858) Ã  Z($0871)
;
RAM_SIZE        EQU     88+CHAR_BUFFER_SIZE+26  ; = 154 octets total utilisÃ©s
;
;
;===============================================================================
;  RESET â vecteur $0000
;===============================================================================
;
.org      $0000
            LD      sp, ffffh
            JP      RAM_CLEAN               ; Au reset, saute vers l'initialisation;
;
;===============================================================================
;  INITIALISATION
;===============================================================================
;
; Remise Ã  zÃ©ro de la RAM de travail ($10 dans chaque octet)
RAM_CLEAN:
            LD      HL, DEBUT_RAM           ; HL pointe sur le dÃ©but de la RAM
            LD      A, $00                  ; Valeur de remplissage
            LD      b, $25                  ; Valeur b Ã  0
RAM_CLEAN1:
;
            LD      (HL), A                 ; Ãcrit $10 dans l'octet courant
            INC     HL                      ; Passe Ã  l'octet suivant
            DJNZ    RAM_CLEAN1              ; RÃ©pÃ¨te B fois (B=256 au dÃ©part)
;
; Copie les valeurs initiales (INIT_REG) vers la RAM de travail (DEBUT_RAM)
INISIALISATION_WORKSPACE:
            LD      HL, INIT_REG            ; HL = source (table en ROM)
            LD      DE, DEBUT_RAM           ; DE = destination (RAM)
            LD      BC, INIT_REG_END-INIT_REG  ; BC = nombre d'octets Ã  copier
            LDIR                            ; Copie BC octets de HL vers DE (auto-incrÃ©mente)
;
; Active le mode interruption 1 (vecteur fixe $0038)
INITIALISATION_INTERUPT:
            IM      1                       ; Mode IRQ 1 : saut automatique vers $0038
            EI                              ; Autorise les interruptions masquables
            JP      INISIALISATION_PERIFERIQUE  ; Continue l'init
;
;
;===============================================================================
;  GESTIONNAIRE D'INTERRUPTION â vecteur $0038 (IRQ mode 1)
;===============================================================================
;
.ORG    $38 ; Le Z80 saute ici sur chaque IRQ
;
INTERRUPT:
            EX      AF, AF' ; Sauvegarde A et flags dans le banc alternatif
            EXX                             ; Sauvegarde BC, DE, HL dans les registres alternatifs
            CALL    INTERUPT_ROUTINE        ; Appelle le traitement IRQ
            EX      AF, AF' ; Restaure A et flags
            EXX                             ; Restaure BC, DE, HL
            EI                              ; RÃ©arme le flip-flop IRQ (dÃ©sactivÃ© Ã  l'entrÃ©e)
            RET                             ; Retour d'interruption
;
; Traitement IRQ : incrÃ©mente COUNTER et l'affiche en dÃ©cimal sur LCD
INTERUPT_ROUTINE:
            LD      b, 1
INTERUPT_ROUTINE1:
;
            NOP
            NOP
            LD      a, (char_in)
            SLA     a
            LD      c, a
            IN      a, ($aa)
            AND     00000001b
            OR      c
;
;
            LD      (char_in), a
            OUT     (PIO1_DATA_LCD), A
;
            DJNZ    INTERUPT_ROUTINE1
;
;
;
            LD      (char_in), a
            RETI
;
;
;===============================================================================
;  VECTEUR NMI â $0066 (interruption non masquable)
;===============================================================================
;
.ORG    $66 ; Le Z80 saute ici sur un NMI
;
NMI:
            JP      NMI_INSTRUCTION         ; Saut vers le handler NMI
;
; Handler NMI : envoie $AA sur le LCD (signal de diagnostic)
NMI_INSTRUCTION:
            LD      A, $AA                  ; Valeur test ($AA = 10101010b, facile Ã  voir sur LED)
            OUT     (PIO1_DATA_LCD), A      ; Envoie sur le port donnÃ©es LCD
            EI                              ; RÃ©arme les interruptions
            RET                             ; Retour NMI
;
;
;===============================================================================
;  TABLE VALEURS INITIALES RAM (copiÃ©e vers $0900 au dÃ©marrage par LDIR)
;===============================================================================
;
INIT_REG:
            DB      $AA                     ; WRKSPC        : marqueur de RAM initialisÃ©e
            DB      $00                     ; KEYBOARD_PTR  : pointeur position clavier
            DB      $00                     ; CARRIAGE_RET  : octet retour chariot
            DB      $00, $80                ; LCD_AC_X      : adresse X curseur graphique (poids faible, poids fort)
            DB      $00, $80                ; LCD_AC_Y      : adresse Y curseur graphique
            DB      $00, $00                ; POS_X         : position X texte
            DB      $00, $08                ; POS_Y         : position Y texte
            DB      $00, $08                ; MEM_POINTER   : pointeur pour PRINT_MEM
            DB      $00                     ; ROW           : ligne courante
            DB      $08                     ; COLUMN        : colonne courante
            DB      $AA                     ; PIO_TEST      : octet tournant pour diagnostic
            DB      text_MODE               ; DISPLAY_MODE  : mode actif ($0E=texte / $3E=graphique)
            DB      $00, $00                ; COUNTER       : compteur IRQ 16 bits
            DB      $00, $00                ; COUNTER_2     : compteur secondaire
            DB      $00, $00                ; BUFPTR        : pointeur courant dans buffer BIN>DEC
            DB      $00                     ; CURLEN        : longueur courante du buffer BIN>DEC
            DB      $00                     ; NGFLAG        : signe du nombre (0=positif, <>0=nÃ©gatif)
            DB      0, 0, 0, 0, 0, 0, 0, 0  ; DECIMAL_OUT_BUFFER : buffer sortie dÃ©cimale (8 octets)
            DB      $00, $00                ; DISPLAY       : compteur de passes affichage graphique
            DB      $00, $00                ; KEY_BUFFER    : derniÃ¨re touche lue
            DB      "12345", $00            ; MEM_BUFFER    : buffer mÃ©moire de test (chaÃ®ne + terminateur)
            DB      $00, $00                ; BIT_BUFFER    : buffer de bits divers
            DB      $00                     ; CURSEUR_ADR   : adresse curseur texte LCD (0 Ã  $40)
            DB      $00                     ; CHAR_POS      : index courant dans CHAR_BUFFER (0 Ã  39)
INIT_REG_END:
;
;
;===============================================================================
;  INITIALISATION DES PÃRIPHÃRIQUES
;===============================================================================
;
INISIALISATION_PERIFERIQUE:
            CALL    SETPIO1                 ; Configure PIO1 pour le LCD
            CALL    SETPIO2                 ; Configure PIO2 pour le clavier
            CALL    INISIALISATION_ECRAN_LCD  ; Lance l'init LCD graphique
            JP      test_pio
            JP      programme
;
; PIO1 : Port A et B en sortie (donnÃ©es LCD + signaux contrÃ´le)
SETPIO1:
            LD      A, OUTPUT_MODE          ; Charge le mot de contrÃ´le mode sortie ($0F)
            OUT     (PIO1_CTRL_DATA), A     ; Configure Port A en sortie (donnÃ©es vers LCD)
            LD      A, OUTPUT_MODE          ; MÃªme valeur pour Port B
            OUT     (PIO1_CTRL_INST), A     ; Configure Port B en sortie (RS/RW/EN vers LCD)
            RET
;
; PIO2 : Port A en sortie (active les lignes clavier), Port B en entrÃ©e (lit les colonnes)
SETPIO2:
            LD      A, OUTPUT_MODE          ; Mode sortie pour Port A
            OUT     (CTRLA), A              ; Port A = sortie : envoie les masques de scan
            LD      A, INPUT_MODE           ; Mode entrÃ©e pour Port B
            OUT     (CTRLB), A              ; Port B = entrÃ©e : reÃ§oit l'Ã©tat des colonnes
            RET
;
; PIO3 : mÃªme config que PIO2 (port de rÃ©serve, non utilisÃ©)
SETPIO3:
            LD      A, OUTPUT_MODE
            OUT     (CTRLA_3), A
            LD      A, INPUT_MODE
            OUT     (CTRLB_3), A
            RET
;
; Diagnostic : fait tourner un bit sur PIO1 (visible sur LED ou oscilloscope)
TEST_PIO:
            LD      A, (PIO_TEST)           ; Charge la valeur courante du registre de test
            RLC     A                       ; Rotation Ã  gauche : le bit tourne de D0 Ã  D7
            LD      (PIO_TEST), A           ; Sauvegarde la nouvelle valeur
;OUT     (PIO1_DATA_LCD), A      ; Envoie sur Port A (donnÃ©es)
;            OUT     (PIO1_INST_LCD), A      ; Envoie sur Port B (contrÃ´le)
            OUT     (dataa), A
            OUT     (datab), A

            CALL    delay_1000ms
            JP      test_pio

            RET
;
;
;===============================================================================
;  BOUCLE PRINCIPALE
;===============================================================================
;
PROGRAMME:
            NOP                             ; Pas d"opÃ©ration (point d"entrÃ©e propre)
            NOP
            NOP

; Tombe dans KEYIN pour lire le clavier
;
;
;===============================================================================
;  CLAVIER MATRICIEL TRS-80 / CoCo2  (matrice 8 lignes x 8 colonnes)
;===============================================================================
;
; Lit une touche et exÃ©cute l'action correspondante
; HL = table de caractÃ¨res active (KEY_MAP ou KEY_MAP_UPPER)
KEYIN:
            LD      HL, KEY_MAP             ; Charge l'adresse de la table minuscules par dÃ©faut
;
KEY_IN:
;LD      BC, 175                 ; DurÃ©e anti-rebond = 175 ms
            CALL    DELAY_20ms              ; Attend la fin du rebond mÃ©canique
;
            LD      E, 00000001b            ; Masque de scan : bit 0 = ligne 0 active
            LD      C, DATAB                ; C = adresse Port B pour l'instruction IN (C)
            LD      D, 0                    ; D = compteur de ligne (index X)
            LD      B, 0                    ; B = stockera la valeur lue sur Port B
;
; Boucle de scan : active une ligne, lit les colonnes, recommence si rien
KEY_KEY:
            LD      A, E                    ; Charge le masque de ligne courant
            OUT     DATAA, A                ; Envoie le masque sur Port A â active la ligne
            RLC     E                       ; DÃ©cale le masque d'un bit vers la gauche (ligne suivante)
            IN      A, (C)                  ; Lit Port B : 0 = colonne inactive, 1 = touche pressÃ©e
            LD      B, A                    ; Sauvegarde l'Ã©tat des colonnes dans B
            ADD     A, 0                    ; Met Ã  jour les flags sans modifier A
            JR      Z, KEY_KEY              ; Si A=0 (aucune touche) â continue le scan
;
; Calcul de l'index de colonne dans D (D = numÃ©ro_ligne Ã 8)
            XOR     A                       ; A = 0, efface aussi les flags
            LD      C, A                    ; C = 0 (compteur de colonne)
X_COUNT:
            INC     D                       ; IncrÃ©mente l'index de ligne
            RRC     E                       ; Rotation droite sur E pour retrouver le bit de ligne actif
            JR      NC, X_COUNT             ; Continue tant que le bit carry n'est pas sorti (bit actif)
            DEC     D                       ; Ajuste (on a incrÃ©mentÃ© une fois de trop)
            RLC     D                       ; DÃ©cale D de 3 bits Ã  gauche = multiplie par 8
            RLC     D
            RLC     D                       ; D = numÃ©ro_ligne Ã 8 = offset dans la table
;
; Calcul de l'index de colonne dans C
Y_COUNT:
            INC     C                       ; IncrÃ©mente l'index de colonne
            RRC     B                       ; Rotation droite sur B (Ã©tat colonnes)
            JR      NC, Y_COUNT             ; Continue tant que le bit actif n'est pas trouvÃ©
            DEC     C                       ; Ajuste (un de trop)
;
; Lecture du caractÃ¨re dans la table Ã  l'index (D + C)
            ADD     A, D                    ; A = offset ligne
            ADD     A, C                    ; A = offset ligne + colonne = index dans la table
            ADD     A, L                    ; A = index + base basse de HL (table)
            LD      L, A                    ; Met Ã  jour L â HL pointe sur le caractÃ¨re
            LD      A, (HL)                 ; Charge le caractÃ¨re de la table en A
;
; Test des touches spÃ©ciales (flÃ¨ches de navigation)
            CP      $F1                     ; Est-ce la flÃ¨che HAUT ?
            JP      Z, UP                   ; Oui â gÃ¨re le dÃ©placement vers le haut
            CP      $F2                     ; Est-ce la flÃ¨che BAS ?
            JP      Z, DOWN
            CP      $F3                     ; Est-ce la flÃ¨che GAUCHE ?
            JP      Z, LEFT
            CP      $F4                     ; Est-ce la flÃ¨che DROITE ?
            JP      Z, RIGHT
;
            JP      sans_prog               ; Pas une flÃ¨che â teste les autres touches
;
; Raccourcis numÃ©riques (touches 1-9 lancent des programmes)
            CP      "1"                     ; Touche "1" â mode texte LCD
            JP      Z, INISIALISATION_ECRAN_LCd
            CP      "2"                     ; Touche "2" â mode graphique LCD
            JP      Z, INISIALISATION_ECRAN_LCD_GRAPH
            CP      "3"
            JP      Z, PROG_3
            CP      "4"
            JP      Z, PROG_4
            CP      "5"
            JP      Z, PROG_5
            CP      "6"
            JP      Z, PROG_6
            CP      "7"
            JP      Z, PROG_7
            CP      "8"
            JP      Z, PROG_8
            CP      "9"
            JP      Z, PROG_9
;
sans_prog:
            CP      $0D                     ; Touche EntrÃ©e (CR) ?
            JP      Z, ENTER_PRESSED
            CP      $1B                     ; Touche Escape ?
            JP      Z, CLEAR_PRESSED
            CP      $08                     ; Touche Backspace ?
            JP      Z, BREAK_PRESSED
            CP      $0F                     ; Touche Shift ?
            JP      Z, SHIFT_PRESSED
;
; CaractÃ¨re ordinaire â stocke dans CHAR_BUFFER et affiche sur LCD
            EX      AF, AF' ; Sauvegarde A (le caractÃ¨re) dans le banc alternatif
            LD      HL, CHAR_POS            ; HL pointe sur la variable de position dans le buffer
            LD      A, (HL)                 ; Charge la position courante
            CP      CHAR_BUFFER_SIZE        ; La position atteint-elle la limite (40) ?
            JP      Z, PROGRAMME            ; Oui â buffer plein, ignore le caractÃ¨re
            INC     (HL)                    ; IncrÃ©mente la position dans le buffer
            LD      HL, CHAR_BUFFER         ; HL = adresse de base du buffer
            ADD     A, L                    ; A = offset dans le buffer
            LD      L, A                    ; HL pointe sur la case courante du buffer
            EX      AF, AF' ; Restaure A (le caractÃ¨re)
            LD      (HL), A                 ; Stocke le caractÃ¨re dans le buffer
            CALL    PRINT_CHAR              ; Affiche le caractÃ¨re sur le LCD
            LD      HL, KEY_MAP             ; Recharge la table minuscules (reset aprÃ¨s Shift)
            JP      PROGRAMME               ; Retour Ã  la boucle principale
;
;
;===============================================================================
;  ENTER â lance le tokenizer BASIC
;===============================================================================
;
ENTER_PRESSED:
            CALL    TOKENIZE                ; Analyse la ligne saisie
            JP      PROGRAMME
;
;
;===============================================================================
;  TOKENIZER BASIC
;  EntrÃ©e : CHAR_BUFFER contient la ligne saisie (terminÃ©e par $00)
;  Dispatch vers CMD_PRINT, CLEAR_SCREEN, CMD_PEEK, CMD_POKE
;===============================================================================
;
TOKENIZE:
            LD      HL, CHAR_BUFFER         ; HL pointe sur le dÃ©but de la saisie
;
; Saute les espaces en tÃªte de ligne
SKIP_SPACES:
            LD      A, (HL)
            OR      A                       ; Fin de chaÃ®ne ?
            JP      Z, TOK_SYNTAX_ERR       ; Ligne vide â erreur
            CP      " "
            JR      NZ, TRY_PRINT
            INC     HL
            JR      SKIP_SPACES
;
; --- Test mot-clÃ© PRINT ---
TRY_PRINT:
            LD      DE, KW_PRINT
            CALL    MATCH_KW
            JP      Z, CMD_PRINT
;
; --- Test mot-clÃ© CLS ---
TRY_CLS:
            LD      DE, KW_CLS
            CALL    MATCH_KW
            JP      Z, CMD_CLS
;
; --- Test mot-clÃ© PEEK ---
TRY_PEEK:
            LD      DE, KW_PEEK
            CALL    MATCH_KW
            JP      Z, CMD_PEEK
;
; --- Test mot-clÃ© POKE ---
TRY_POKE:
            LD      DE, KW_POKE
            CALL    MATCH_KW
            JP      Z, CMD_POKE
;
; --- Test mot-clÃ© LET ---
TRY_LET:
            LD      DE, KW_LET
            CALL    MATCH_KW
            JP      Z, CMD_LET
;
; --- Rien reconnu â erreur syntaxe ---
TOK_SYNTAX_ERR:
            CALL    CLEAR_SCREEN
            LD      HL, MSG_SYNTAX_ERR
            CALL    PRINT_MESSAGE
            RET
;
;
;===============================================================================
;  MATCH_KW â compare (HL) avec le mot-clÃ© en (DE)
;  Z=1 si match, HL avancÃ© aprÃ¨s le mot-clÃ©
;  Z=0 si pas de match, HL restaurÃ©
;===============================================================================
;
MATCH_KW:
            PUSH    HL                      ; Sauvegarde HL de dÃ©part
            PUSH    DE
MKW_LOOP:
            LD      A, (DE)                 ; Caractere du mot-cle (toujours MAJ)
            OR      A
            JR      Z, MKW_OK               ; Fin du mot-cle -> match !
            LD      B, A                    ; Sauvegarde le char du mot-cle dans B
            LD      A, (HL)                 ; Caractere saisi par l'utilisateur
            AND     $DF                     ; Force MAJ : efface bit 5 (a->A, p->P, etc.)
            CP      B                       ; Compare avec le mot-cle (deja en MAJ)
            JR      NZ, MKW_FAIL            ; Caractere different -> pas de match
            INC     HL
            INC     DE
            JR      MKW_LOOP
MKW_OK:
            POP     DE                      ; Jette DE sauvegardÃ©
            POP     DE                      ; Jette HL sauvegardÃ© (on garde HL avancÃ©)
            XOR     A                       ; Z=1
            RET
MKW_FAIL:
            POP     DE                      ; Restaure DE
            POP     HL                      ; Restaure HL original
            OR      $FF                     ; Z=0
            RET
;
;
;===============================================================================
;  CMD_PRINT â affiche une chaÃ®ne entre guillemets
;  Syntaxe : PRINT "texte"
;===============================================================================
;
CMD_PRINT:
; Saute les espaces aprÃ¨s PRINT
CMD_PRINT_SKIP:
            LD      A, (HL)
            CP      " "
            JR      NZ, CMD_PRINT_CHECK
            INC     HL
            JR      CMD_PRINT_SKIP
;
CMD_PRINT_CHECK:
            CP      $22                     ; Guillemet ouvrant " ?
            JP      NZ, CMD_PRINT_VAR       ; Non â essaie d'afficher une variable
            INC     HL                      ; Saute le guillemet ouvrant
;
; Affiche les caractÃ¨res jusqu'au guillemet fermant ou fin de chaÃ®ne
CMD_PRINT_LOOP:
            LD      A, (HL)
            OR      A                       ; Fin de chaÃ®ne ($00) ?
            JP      Z, CMD_PRINT_DONE
            CP      $22                     ; Guillemet fermant ?
            JP      Z, CMD_PRINT_DONE
            CALL    PRINT_CHAR              ; Affiche le caractÃ¨re
            INC     HL
            JR      CMD_PRINT_LOOP
CMD_PRINT_DONE:
            RET
;
; Affiche la valeur d'une variable A-Z
CMD_PRINT_VAR:
            CP      "A"
            JP      C, CMD_PRINT_ERR        ; < 'A' â pas une variable
            CP      "Z"+1
            JP      NC, CMD_PRINT_ERR       ; > 'Z' â pas une variable
            SUB     "A"                     ; A = index 0-25
            LD      HL, VAR_BASE
            ADD     A, L
            LD      L, A                    ; HL pointe sur la variable
            LD      A, (HL)                 ; Charge la valeur
            ADD     A, "0"                  ; Conversion simple en ASCII (0-9)
            CALL    PRINT_CHAR
            RET
CMD_PRINT_ERR:
            LD      HL, MSG_SYNTAX_ERR
            CALL    PRINT_MESSAGE
            RET
;
;
;===============================================================================
;  CMD_CLS â efface l'Ã©cran (alias CLEAR_SCREEN)
;===============================================================================
;
CMD_CLS:
            CALL    CLEAR_SCREEN
            RET
;
;
;===============================================================================
;  CMD_PEEK â affiche l'octet Ã  l'adresse hexadÃ©cimale donnÃ©e
;  Syntaxe : PEEK $XXXX
;===============================================================================
;
CMD_PEEK:
; Saute les espaces
CMD_PEEK_SKIP:
            LD      A, (HL)
            CP      " "
            JR      NZ, CMD_PEEK_ADDR
            INC     HL
            JR      CMD_PEEK_SKIP
CMD_PEEK_ADDR:
            CP      "$"                     ; PrÃ©fixe $ pour hexadÃ©cimal ?
            JR      NZ, CMD_PEEK_ERR
            INC     HL                      ; Saute le $
            CALL    PARSE_HEX16             ; Convertit 4 chiffres hex â HL
            JP      C, CMD_PEEK_ERR         ; Carry = erreur de parsing
            LD      A, (HL)                 ; Lit l'octet Ã  cette adresse
            PUSH    AF
            CALL    CLEAR_SCREEN
            LD      HL, MSG_PEEK_RES
            CALL    PRINT_MESSAGE           ; Affiche "=> $"
            POP     AF
            CALL    BN2HEX                  ; Convertit en hex ASCII (H=nibble haut, L=nibble bas)
            LD      A, H
            CALL    PRINT_CHAR
            LD      A, L
            CALL    PRINT_CHAR
            RET
CMD_PEEK_ERR:
            LD      HL, MSG_SYNTAX_ERR
            CALL    PRINT_MESSAGE
            RET
;
;
;===============================================================================
;  CMD_POKE â Ã©crit un octet Ã  l'adresse hexadÃ©cimale donnÃ©e
;  Syntaxe : POKE $XXXX,$YY
;===============================================================================
;
CMD_POKE:
; Saute les espaces
CMD_POKE_SKIP:
            LD      A, (HL)
            CP      " "
            JR      NZ, CMD_POKE_ADDR
            INC     HL
            JR      CMD_POKE_SKIP
CMD_POKE_ADDR:
            CP      "$"
            JR      NZ, CMD_POKE_ERR
            INC     HL
            CALL    PARSE_HEX16             ; Parse l'adresse â HL
            JP      C, CMD_POKE_ERR
            PUSH    HL                      ; Sauvegarde l'adresse cible
; Cherche la virgule
CMD_POKE_COMMA:
            LD      A, (HL)
            OR      A
            JR      Z, CMD_POKE_ERR         ; Fin de chaÃ®ne sans virgule
            CP      ", "
            JR      Z, CMD_POKE_VAL
            INC     HL
            JR      CMD_POKE_COMMA
CMD_POKE_VAL:
            INC     HL                      ; Saute la virgule
            CP      "$"
            JR      NZ, CMD_POKE_ERR
            INC     HL
            CALL    PARSE_HEX8              ; Parse la valeur â A
            JP      C, CMD_POKE_ERR
            LD      B, A                    ; Sauvegarde la valeur
            POP     HL                      ; Restaure l'adresse cible
            LD      (HL), B                 ; Ãcrit la valeur en mÃ©moire
            CALL    CLEAR_SCREEN
            LD      HL, MSG_POKE_OK
            CALL    PRINT_MESSAGE           ; Affiche "OK"
            RET
CMD_POKE_ERR:
            POP     HL                      ; Nettoyage pile si nÃ©cessaire
            LD      HL, MSG_SYNTAX_ERR
            CALL    PRINT_MESSAGE
            RET
;
;
;===============================================================================
;  CMD_LET â affecte une valeur Ã  une variable A-Z
;  Syntaxe : LET A=5
;===============================================================================
;
CMD_LET:
; Saute les espaces
CMD_LET_SKIP:
            LD      A, (HL)
            CP      " "
            JR      NZ, CMD_LET_VAR
            INC     HL
            JR      CMD_LET_SKIP
CMD_LET_VAR:
            CP      "A"
            JP      C, CMD_LET_ERR
            CP      "Z"+1
            JP      NC, CMD_LET_ERR
            SUB     "A"                     ; Index 0-25
            PUSH    AF                      ; Sauvegarde l'index
            INC     HL                      ; Saute le nom de variable
; Cherche le '='
CMD_LET_EQ:
            LD      A, (HL)
            OR      A
            JR      Z, CMD_LET_ERR2
            CP      "="
            JR      Z, CMD_LET_VAL
            INC     HL
            JR      CMD_LET_EQ
CMD_LET_VAL:
            INC     HL                      ; Saute le '='
; Saute espaces
CMD_LET_VSKIP:
            LD      A, (HL)
            CP      " "
            JR      NZ, CMD_LET_NUM
            INC     HL
            JR      CMD_LET_VSKIP
CMD_LET_NUM:
            CP      "0"
            JP      C, CMD_LET_ERR2
            CP      "9"+1
            JP      NC, CMD_LET_ERR2
            SUB     "0"                     ; Valeur numÃ©rique 0-9
            LD      B, A                    ; B = valeur
            POP     AF                      ; A = index variable
            LD      HL, VAR_BASE
            ADD     A, L
            LD      L, A                    ; HL â variable
            LD      (HL), B                 ; Stocke la valeur
            CALL    CLEAR_SCREEN
            LD      HL, MSG_OK
            CALL    PRINT_MESSAGE
            RET
CMD_LET_ERR2:
            POP     AF                      ; Nettoyage pile
CMD_LET_ERR:
            LD      HL, MSG_SYNTAX_ERR
            CALL    PRINT_MESSAGE
            RET
;
;
;===============================================================================
;  PARSE_HEX16 â convertit 4 chiffres hex ASCII en adresse 16 bits dans HL
;  EntrÃ©e  : HL pointe sur les 4 chiffres hex
;  Sortie  : HL = adresse 16 bits, Carry=0 si OK, Carry=1 si erreur
;  HL avancÃ© de 4 caractÃ¨res si succÃ¨s
;===============================================================================
;
PARSE_HEX16:
            CALL    PARSE_HEX8              ; Octet haut â A
            RET     C                       ; Erreur
            LD      H, A                    ; H = octet haut
            CALL    PARSE_HEX8              ; Octet bas â A
            RET     C
            LD      L, A                    ; L = octet bas
            RET                             ; Carry=0, HL = adresse
;
;
;===============================================================================
;  PARSE_HEX8 â convertit 2 chiffres hex ASCII en octet dans A
;  EntrÃ©e  : HL pointe sur les 2 chiffres hex
;  Sortie  : A = octet, Carry=0 si OK / Carry=1 si erreur
;  HL avancÃ© de 2 caractÃ¨res si succÃ¨s
;===============================================================================
;
PARSE_HEX8:
            LD      A, (HL)
            CALL    HEX_NIBBLE              ; Convertit chiffre ASCII â valeur 0-15
            RET     C                       ; Erreur
            RLCA
            RLCA
            RLCA
            RLCA                            ; DÃ©cale vers nibble haut
            LD      B, A
            INC     HL
            LD      A, (HL)
            CALL    HEX_NIBBLE
            RET     C
            OR      B                       ; Combine nibble haut et bas
            INC     HL
            RET                             ; Carry=0, A = octet
;
; Convertit un caractÃ¨re ASCII hex ('0'-'9','A'-'F') en valeur 0-15
; Carry=1 si caractÃ¨re invalide
HEX_NIBBLE:
            CP      "0"
            JR      C, HEX_ERR
            CP      "9"+1
            JR      C, HEX_DIG              ; Chiffre '0'-'9'
            CP      "A"
            JR      C, HEX_ERR
            CP      "F"+1
            JR      NC, HEX_ERR
            SUB     "A"-10                  ; 'A'=10, 'B'=11...
            RET                             ; Carry=0
HEX_DIG:
            SUB     "0"
            RET                             ; Carry=0
HEX_ERR:
            SCF                             ; Carry=1 â erreur
            RET
;
;
;===============================================================================
;  MINI-CALCULATRICE (ancienne, conservÃ©e pour compatibilitÃ©)
;===============================================================================
;
NUMBER:
            LD      HL, CHAR_BUFFER         ; HL pointe sur le dÃ©but du buffer de saisie
            LD      A, (HL)                 ; Charge le premier caractÃ¨re
;
IS_NUMBER:
            CP      " "                     ; Est-ce un espace ?
            JP      Z, NEXT_CHAR            ; Oui â l'ignore et passe au suivant
            CP      $40                     ; Est-ce "@" ou plus (caractÃ¨re invalide) ?
            JP      Z, ABORD                ; Oui â abandonne l'analyse
            CP      "0"                     ; Est-ce infÃ©rieur Ã  "0" ?
            JP      C, ABORD                ; Oui â pas un chiffre, abandonne
            SUB     $30                     ; Soustrait $30 : convertit ASCII "0"-"9" en valeur 0-9
            LD      B, A                    ; Sauvegarde le premier opÃ©rande dans B
;
NEXT_CHAR1:
            INC     HL                      ; Passe au caractÃ¨re suivant dans le buffer
            LD      A, (HL)                 ; Charge ce caractÃ¨re
            CP      " "                     ; Est-ce un espace ?
            CALL    Z, NEXT_CHAR1           ; Oui â saute les espaces (appel rÃ©cursif)
            CP      "+"                     ; Est-ce un "+" ?
            JP      Z, ADDITION             ; Oui â va effectuer l'addition
            CP      "-"                     ; Est-ce un "-" ?
            JP      Z, SOUSTRCTION          ; Oui â va effectuer la soustraction
            INC     HL                      ; Passe au caractÃ¨re suivant
            JP      IS_NUMBER               ; Recommence l'analyse
;
; Addition : calcule B + C et affiche le rÃ©sultat
ADDITION:
            INC     HL                      ; Passe aprÃ¨s le "+"
            LD      A, (HL)                 ; Charge le caractÃ¨re suivant
            CP      " "                     ; Espace ?
            JP      Z, ADDITION             ; Oui â saute les espaces
            CP      $40                     ; CaractÃ¨re invalide ?
            JP      Z, ABORD
            CP      "0"                     ; InfÃ©rieur Ã  "0" ?
            JP      C, ABORD
            SUB     $30                     ; Convertit ASCII â valeur
            LD      C, A                    ; C = deuxiÃ¨me opÃ©rande
            LD      A, B                    ; A = premier opÃ©rande
            ADD     A, C                    ; A = B + C
            ADD     A, $30                  ; Reconvertit en ASCII
            PUSH    AF                      ; Sauvegarde le rÃ©sultat
            CALL    CLEAR_SCREEN            ; Efface l"Ã©cran avant d"afficher
            POP     AF                      ; Restaure le rÃ©sultat
            CALL    PRINT_CHAR              ; Affiche le caractÃ¨re rÃ©sultat sur LCD
            JP      PROGRAMME
;
; Soustraction : calcule B - C et affiche le rÃ©sultat
SOUSTRCTION:
            INC     HL                      ; Passe aprÃ¨s le "-"
            LD      A, (HL)
            CP      " "
            JP      Z, SOUSTRCTION          ; Saute les espaces
            CP      $40
            JP      Z, ABORD
            CP      "0"
            JP      C, ABORD
            SUB     $30                     ; Convertit ASCII â valeur
            LD      C, A                    ; C = deuxiÃ¨me opÃ©rande
            LD      A, B                    ; A = premier opÃ©rande
            SUB     C                       ; A = B - C
            ADD     A, $30                  ; Reconvertit en ASCII
            PUSH    AF
            CALL    CLEAR_SCREEN
            POP     AF
            CALL    PRINT_CHAR
            JP      PROGRAMME
;
NEXT_CHAR:
            INC     HL                      ; Avance d'un caractÃ¨re dans le buffer
            JP      IS_NUMBER               ; Recommence l'analyse
;
ABORD:
            RET                             ; Fin de l'analyse sans rÃ©sultat
;
;
;===============================================================================
;  HANDLERS TOUCHES SPÃCIALES
;===============================================================================
;
; ESCAPE : efface l'Ã©cran et retourne au programme
CLEAR_PRESSED:
            CALL    CLEAR_SCREEN            ; Efface le LCD et vide le buffer
            JP      PROGRAMME
ENTE_PRESSED:
            CALL    CLEAR_SCREEN            ; Efface le LCD et vide le buffer
            JP      PROGRAMME
;
; BACKSPACE : affiche le contenu mÃ©moire au pointeur MEM_POINTER
BREAK_PRESSED:
            CALL    PRINT_MEM               ; Lance l'affichage hexadÃ©cimal mÃ©moire
            JP      PROGRAMME
;
; SHIFT : bascule sur la table des majuscules et symboles
SHIFT_PRESSED:
            LD      HL, KEY_MAP_UPPER       ; Charge l'adresse de la table majuscules
            JP      KEY_IN                  ; Repart en lecture clavier avec la nouvelle table
;
; FlÃ¨che HAUT : avance MEM_POINTER de 8 octets (affichage mÃ©moire suivant)
UP:
            LD      HL, (MEM_POINTER)       ; Charge le pointeur mÃ©moire courant
            LD      DE, $08                 ; DÃ©placement = 8 octets
            ADD     HL, DE                  ; Avance HL de 8
            LD      (MEM_POINTER), HL       ; Sauvegarde le nouveau pointeur
            RET
;
; FlÃ¨che BAS : recule MEM_POINTER de 8 octets
DOWN:
            LD      HL, (MEM_POINTER)
            LD      DE, $08
            SBC     HL, DE                  ; Recule HL de 8 (soustraction 16 bits)
            LD      (MEM_POINTER), HL
            RET
;
; FlÃ¨che GAUCHE : dÃ©crÃ©mente la position X du curseur texte
LEFT:
            LD      HL, POS_X               ; HL pointe sur la variable POS_X
            DEC     (HL)                    ; DÃ©crÃ©mente la valeur en mÃ©moire
            CALL    CURSOR_LCD              ; Met Ã  jour la position curseur sur LCD
            RET
;
; FlÃ¨che DROITE : incrÃ©mente la position X du curseur texte
RIGHT:
            LD      HL, POS_X
            INC     (HL)
            CALL    CURSOR_LCD
            RET
;
;
;===============================================================================
;  PROGRAMMES NUMÃROTÃS (touches 1-9)
;===============================================================================
;
; PROG 1/2/3 : balayage vertical qui efface l'Ã©cran graphique ligne par ligne
PROG_1:
PROG_2:
PROG_3:
            LD      A, $80                  ; $80 = adresse Y dÃ©part (ligne 0 demi-page haute)
            LD      (LCD_AC_Y), A           ; Initialise le registre Y
            LD      A, $80                  ; $80 = adresse X dÃ©part (demi-page haute)
            LD      (LCD_AC_X), A           ; Initialise le registre X
            XOR     A                       ; A = 0
            LD      HL, DISPLAY             ; HL pointe sur le compteur de passes
            LD      (HL), A                 ; Remet le compteur Ã  0
;
GRAPHIQUE_MODE11:
            CALL    SET_ADRESSE             ; Envoie les coordonnÃ©es X et Y au LCD
            CALL    LIGNE1                  ; Envoie 16 octets nuls (efface la ligne)
            PUSH    HL                      ; Sauvegarde HL (pointeur donnÃ©es)
            LD      HL, LCD_AC_Y            ; HL pointe sur le registre Y
            INC     (HL)                    ; Passe Ã  la ligne suivante (Y+1)
            LD      A, (LCD_AC_Y)           ; Recharge Y pour le comparer
            CP      $80+32                  ; A-t-on atteint la ligne 32 (fin demi-page) ?
            POP     HL                      ; Restaure HL
;LD      BC, 1                   ; DÃ©lai = 1 ms
            CALL    DELAY_1ms
            JP      NZ, GRAPHIQUE_MODE11    ; Non â continue la boucle
;
SUITE1:
            LD      A, $80                  ; Remet Y Ã  0 (ligne 0)
            LD      (LCD_AC_Y), A
            LD      A, $88                  ; $88 = adresse X demi-page basse
            LD      (LCD_AC_X), A           ; Passe Ã  la demi-page basse de l'Ã©cran
            PUSH    HL
            LD      HL, DISPLAY             ; HL pointe sur le compteur de passes
            INC     (HL)                    ; IncrÃ©mente le compteur
            LD      A, (HL)                 ; Charge la valeur
            CP      2                       ; A-t-on fait 2 passes (haut + bas) ?
            POP     HL
            JP      NZ, GRAPHIQUE_MODE11    ; Non â refait une passe sur la demi-page basse
            JP      PROGRAMME
;
; Envoie 16 octets nuls sur la ligne graphique courante (efface une ligne)
LIGNE1:
            LD      B, 16                   ; Compteur = 16 octets par ligne graphique
            XOR     A                       ; A = 0 (octet d'effacement)
            OUT     (PIO1_DATA_LCD), A      ; Envoie l'octet nul sur le bus donnÃ©es
            INC     HL                      ; Avance HL (mÃªme si non utilisÃ© ici, pour la cohÃ©rence)
            CALL    DATAENABLE              ; GÃ©nÃ¨re l'impulsion Enable avec RS=1 (donnÃ©es)
            DJNZ    LIGNE1+2                ; DÃ©crÃ©mente B, recommence si Bâ 0 (saute les 2 premiÃ¨res instr.)
            RET
;
;
PROG_4:
PROG_5:
PROG_6:
PROG_7:
PROG_8:
PROG_9:
; RÃ©servÃ©s pour extensions futures
;
;
;===============================================================================
;  INITIALISATION LCD
;===============================================================================
MESSAGE:    DB      "Random Rom", $00       ; Message d'accueil (mode te
ENTER_PRESSED_MESSAGE: DB      "Enter pressed", $00
BREAK_PRESSED_MESSAGE: DB      "Break pressed", $00
PRINT_MEM_MESSAGE: DB      "ADRESSE:  $", $00  ; En-tÃªte affichage mÃ©moire
;
;--- Messages BASIC -----------------------------------------------------------
MSG_SYNTAX_ERR: DB      "?SYNTAX ERR", $00
MSG_OK:     DB      "OK", $00
MSG_PEEK_RES: DB      "=>$", $00
MSG_POKE_OK: DB      "POKE OK", $00
;
;--- Mots-clÃ©s BASIC ----------------------------------------------------------
KW_PRINT:   DB      "PRINT", $00
KW_CLS:     DB      "CLS", $00
KW_PEEK:    DB      "PEEK", $00
KW_POKE:    DB      "POKE", $00
KW_LET:     DB      "LET", $00
;
; Init LCD en mode texte 2x16 caractÃ¨res
INISIALISATION_ECRAN_LCD:
;LD      BC, 100                 ; Attente 100 ms pour stabilisation alimentation
            CALL    DELAY_100ms
            LD      A, (DISPLAY_MODE)       ; Charge la commande d'init mode texte ($0E)
            OUT     (PIO1_DATA_LCD), A      ; Envoie la commande sur le bus donnÃ©es
            CALL    ENABLE                  ; 1Ã¨re impulsion Enable (LCD nÃ©cessite 2 fois)
            CALL    ENABLE                  ; 2Ã¨me impulsion Enable
            CALL    CLEAR_SCREEN            ; Efface l'Ã©cran
;LD      BC, 20
            CALL    DELAY_20ms
;
            LD      A, (DISPLAY_MODE)
            CP      $3E
            JP      z, INISIALISATION_ECRAN_LCD_GRAPH
            LD      HL, MESSAGE             ; HL pointe sur le message d'accueil
            CALL    PRINT_MESSAGE           ; Affiche "Random K2000"
            RET
;
; Init LCD en mode graphique 128x64
INISIALISATION_ECRAN_LCD_GRAPH:
;LD      BC, 100
            CALL    DELAY_100ms
            LD      A, GRAPH_MODE           ; Charge la commande d'init mode graphique ($3E)
            OUT     (PIO1_DATA_LCD), A
            CALL    ENABLE
            CALL    ENABLE
            JP      GRAPHIQUE_MODE          ; Lance directement l'affichage du bitmap
;
;
;===============================================================================
;  AFFICHAGE GRAPHIQUE 128x64
;===============================================================================
;
; Affiche BITMAP1 sur l'Ã©cran complet
; Organisation : 2 demi-pages (X=$80 haut, X=$88 bas) Ã 32 lignes Ã 16 octets
GRAPHIQUE_MODE:
            LD      A, $80                  ; Y de dÃ©part = ligne 0
            LD      (LCD_AC_Y), A
            LD      A, $80                  ; X = demi-page haute
            LD      (LCD_AC_X), A
            XOR     A                       ; A = 0
            LD      HL, DISPLAY             ; HL â compteur de passes
            LD      (HL), A                 ; Remet Ã  0 (commence par la demi-page haute)
            LD      HL, BITMAP1             ; HL pointe sur les donnÃ©es du bitmap en ROM
;
GRAPHIQUE_MODE1:
            CALL    SET_ADRESSE             ; Positionne le curseur graphique (Y puis X)
            CALL    LIGNE                   ; Envoie 16 octets du bitmap vers le LCD
            PUSH    HL                      ; Sauvegarde HL (avancÃ© de 16 par LIGNE)
            LD      HL, LCD_AC_Y            ; HL pointe sur le registre Y
            INC     (HL)                    ; Passe Ã  la ligne suivante
            LD      A, (LCD_AC_Y)
            CP      $80+32                  ; Fin de la demi-page (32 lignes) ?
            POP     HL
;LD      BC, 1
            CALL    DELAY_1ms
            JP      NZ, GRAPHIQUE_MODE1     ; Non â ligne suivante
;
SUITE:
            LD      A, $80                  ; Retour ligne 0
            LD      (LCD_AC_Y), A
            LD      A, $88                  ; Passe Ã  la demi-page basse (X=$88)
            LD      (LCD_AC_X), A
            PUSH    HL
            LD      HL, DISPLAY
            INC     (HL)                    ; IncrÃ©mente le compteur de passes
            LD      A, (HL)
            CP      2                       ; 2 passes effectuÃ©es = bitmap complet affichÃ© ?
            POP     HL
            JP      NZ, GRAPHIQUE_MODE1     ; Non â affiche la demi-page basse
            JP      PROGRAMME
;
; Envoie 16 octets depuis (HL) vers le LCD (une ligne graphique = 128 pixels / 8 = 16 octets)
LIGNE:
            LD      B, 16                   ; 16 octets par ligne graphique
            LD      A, (HL)                 ; Charge l'octet depuis le bitmap en ROM
            OUT     (PIO1_DATA_LCD), A      ; Envoie l'octet sur le bus donnÃ©es LCD
            INC     HL                      ; Avance le pointeur vers l'octet suivant
            CALL    DATAENABLE              ; Valide l'octet avec impulsion Enable (RS=1)
            DJNZ    LIGNE+2                 ; DÃ©crÃ©mente B, recommence en sautant LD B,16
            RET
;
; Envoie les coordonnÃ©es X et Y au contrÃ´leur LCD graphique KS0108
SET_ADRESSE:
            LD      A, (LCD_AC_Y)           ; Charge l'adresse Y ($80-$9F = lignes 0-31)
            OUT     (PIO1_DATA_LCD), A      ; Envoie Y sur le bus
            CALL    ENABLE                  ; Valide avec Enable (RS=0 = commande)
            LD      A, (LCD_AC_X)           ; Charge l'adresse X ($80=haut / $88=bas)
            OUT     (PIO1_DATA_LCD), A      ; Envoie X sur le bus
            CALL    ENABLE                  ; Valide avec Enable
            RET
;
;
;===============================================================================
;  SOUS-ROUTINES LCD
;===============================================================================
;
; Affiche une chaÃ®ne de caractÃ¨res terminÃ©e par $00
PRINT_MESSAGE:
            LD      A, (HL)                 ; Charge le caractÃ¨re courant depuis la chaÃ®ne
            CALL    BFLAG                   ; Attend que le LCD soit prÃªt (Busy Flag = 0)
            OUT     (PIO1_DATA_LCD), A      ; Envoie le caractÃ¨re sur le bus donnÃ©es
            CALL    DATAENABLE              ; GÃ©nÃ¨re l'impulsion Enable avec RS=1 (donnÃ©es)
            INC     HL                      ; Avance au caractÃ¨re suivant
            LD      A, (HL)                 ; PrÃ©-charge pour tester le terminateur
            OR      A                       ; Met Ã  jour le flag Z (Z=1 si A=0)
            JP      NZ, PRINT_MESSAGE       ; Si pas terminateur â continue
            RET
;
; Affiche le caractÃ¨re ASCII contenu dans A
PRINT_CHAR:
            OUT     (PIO1_DATA_LCD), A      ; Envoie le caractÃ¨re sur le bus donnÃ©es LCD
            CALL    DATAENABLE              ; GÃ©nÃ¨re l'impulsion Enable (RS=1)
            RET
;
; Affiche un espace (commoditÃ©)
SPACE:
            LD      A, " "                  ; Code ASCII espace = $20
            CALL    PRINT_CHAR
            RET
;
; Envoie une commande (instruction) au LCD â RS=0, impulsion Enable
LCD_INST:
            OUT     (PIO1_DATA_LCD), A      ; Envoie la commande sur le bus
            CALL    BFLAG                   ; Attend que le LCD soit prÃªt
            CALL    ENABLE                  ; GÃ©nÃ¨re l'impulsion Enable (RS=0 = commande)
            RET
;
; Efface l'Ã©cran LCD, remet CHAR_POS Ã  0 et vide le CHAR_BUFFER
CLEAR_SCREEN:
            CALL    BFLAG                   ; Attend que le LCD soit libre
            LD      A, clr_lcd              ; Commande HD44780 "Clear Display"
            OUT     (PIO1_DATA_LCD), A      ; Envoie la commande
            CALL    ENABLE                  ; Impulsion Enable pour exÃ©cuter la commande
; LD      BC, 100                 ; Clear Display est lente (~1.5 ms) â attend 100 ms
            CALL    DELAY_100ms
            LD      HL, CHAR_POS            ; HL pointe sur la variable de position clavier
            XOR     A                       ; A = 0
            LD      (HL), A                 ; Remet la position Ã  0
            CALL    CHAR_BUFFER_CLS         ; Efface les 40 octets du buffer de saisie
            RET
;
; Remplit CHAR_BUFFER de 40 octets Ã  0 (efface la saisie en cours)
CHAR_BUFFER_CLS:
            XOR     A                       ; A = 0 (valeur d'effacement)
            LD      B, CHAR_BUFFER_SIZE     ; B = 40 (nombre d'octets Ã  effacer)
            LD      HL, CHAR_BUFFER         ; HL pointe sur le dÃ©but du buffer
CHAR_BUFFER_CLS1:
            LD      (HL), A                 ; Ãcrit 0 dans l'octet courant
            INC     HL                      ; Passe Ã  l'octet suivant
            DJNZ    CHAR_BUFFER_CLS1        ; RÃ©pÃ¨te 40 fois
            RET
;
; Retour curseur en position 0 sans effacer le contenu (Home)
RET_HOME:
            CALL    BFLAG                   ; Attend que le LCD soit libre
            LD      A, $02                  ; Commande HD44780 "Return Home"
            OUT     (PIO1_DATA_LCD), A
            CALL    ENABLE
;LD      BC, 1
            CALL    DELAY_1MS
            RET
;
; Positionne le curseur texte Ã  l'adresse (CURSEUR_ADR) â limite = $40 (2Ã20 maxi)
CURSOR_LCD:
            CALL    BFLAG
            LD      C, $80                  ; Commande HD44780 "Set DDRAM Address" = $80 + offset
            LD      A, (CURSEUR_ADR)        ; Charge l'offset curseur (0 Ã  $40)
            CP      $41                     ; L"offset dÃ©passe la fin de l"Ã©cran ?
            JR      NC, TESTFAILED          ; Oui (A > $40) â remet Ã  0
            JR      Z, TESTFAILED           ; Oui (A = $41) â remet Ã  0
CURS:
            ADD     A, C                    ; Calcule $80 + offset = adresse DDRAM
            OUT     (PIO1_DATA_LCD), A      ; Envoie la commande Set DDRAM Address
            CALL    ENABLE                  ; Valide la commande
;LD      BC, 1
            CALL    DELAY_1MS
            RET
TESTFAILED:
            XOR     A                       ; Remet l"offset Ã  0 (dÃ©but de l"Ã©cran)
            LD      (CURSEUR_ADR), A
            JP      CURS                    ; Repositionne en 0
;
;
;===============================================================================
;  SIGNAUX DE CONTRÃLE LCD (Enable / BusyFlag / DataEnable)
;===============================================================================
;
; Attend que le LCD ne soit plus occupÃ© (Busy Flag bit 7 = 0)
; Bascule temporairement Port A en entrÃ©e pour lire le status
BFLAG:
            EX      AF, AF' ; Sauvegarde AF dans le banc alternatif
            EXX                             ; Sauvegarde BC, DE, HL
            LD      A, INPUT_MODE           ; Charge le mot de contrÃ´le mode entrÃ©e
            OUT     (PIO1_CTRL_DATA), A     ; Bascule Port A en entrÃ©e (pour lire BF)
            LD      A, RW                   ; RW=1 (lecture), RS=0 (registre statut), E=0
            OUT     (PIO1_INST_LCD), A      ; Envoie sur Port B
            LD      A, RW|EP                ; RW=1, E=1 : front montant Enable
            OUT     (PIO1_INST_LCD), A
            LD      A, RW                   ; RW=1, E=0 : front descendant Enable
            OUT     (PIO1_INST_LCD), A
            NOP                             ; Temps de propagation
            NOP
            NOP
BUSY1:
            IN      A, (PIO1_DATA_LCD)      ; Lit le registre de statut du LCD
            BIT     7, A                    ; Teste le Busy Flag (bit 7 : 1=occupÃ©, 0=prÃªt)
            JR      NZ, BUSY1               ; LCD occupÃ© â recommence
            XOR     A                       ; A = 0 : remet RW, RS, E Ã  0
            OUT     (PIO1_INST_LCD), A      ; RelÃ¢che les signaux de contrÃ´le
            LD      A, OUTPUT_MODE          ; Recharge le mode sortie
            OUT     (PIO1_CTRL_DATA), A     ; Rebascule Port A en sortie
            EX      AF, AF' ; Restaure AF
            EXX                             ; Restaure BC, DE, HL
            RET
;
; GÃ©nÃ¨re une impulsion Enable pour une commande LCD (RS=0)
ENABLE:
            CALL    BFLAG                   ; Attend BF=0
            XOR     A                       ; RS=0, RW=0, E=0
            OUT     (PIO1_INST_LCD), A      ; Applique les signaux
            CALL    BFLAG                   ; Attend encore (sÃ©curitÃ©)
            LD      A, EP                   ; E=1 : front montant
            OUT     (PIO1_INST_LCD), A      ; Le LCD lit la commande sur ce front
            XOR     A                       ; E=0 : front descendant
            OUT     (PIO1_INST_LCD), A      ; Fin de l'impulsion Enable
            RET
;
; GÃ©nÃ¨re une impulsion Enable pour une donnÃ©e LCD (RS=1)
DATAENABLE:
            LD      A, RS                   ; RS=1, RW=0, E=0
            OUT     (PIO1_INST_LCD), A      ; SÃ©lectionne le registre donnÃ©es
            CALL    BFLAG                   ; Attend BF=0
            LD      A, RS|EP                ; RS=1, E=1 : front montant Enable
            OUT     (PIO1_INST_LCD), A      ; Le LCD lit la donnÃ©e sur ce front
            LD      A, RS                   ; RS=1, E=0 : front descendant
            OUT     (PIO1_INST_LCD), A      ; Fin de l'impulsion
            RET
;
;
;===============================================================================
;  AFFICHAGE MÃMOIRE (touche BACKSPACE)
;===============================================================================
;
; Affiche 8 octets en hexadÃ©cimal Ã  partir de (MEM_POINTER)
; Format : "ADRESSE: $XXXX  YY YY YY YY YY YY YY YY"
; AprÃ¨s affichage attend une touche (UP/DOWN pour naviguer de 8 en 8)
PRINT_MEM:
            CALL    CLEAR_SCREEN            ; Efface l'Ã©cran
            LD      HL, PRINT_MEM_MESSAGE   ; Charge l'en-tÃªte "ADRESSE: $"
            CALL    PRINT_MESSAGE           ; Affiche l'en-tÃªte
;
; Affiche l"octet haut de l"adresse (H)
            LD      HL, (MEM_POINTER)       ; Charge l'adresse 16 bits
            LD      A, H                    ; Prend l'octet haut
            CALL    BN2HEX                  ; Convertit en 2 chiffres hex â H=chiffre1, L=chiffre2
            LD      A, H                    ; Premier chiffre hex
            CALL    PRINT_CHAR
            LD      A, L                    ; DeuxiÃ¨me chiffre hex
            CALL    PRINT_CHAR
;
; Affiche l"octet bas de l"adresse (L)
            LD      HL, (MEM_POINTER)
            LD      A, L                    ; Prend l'octet bas
            CALL    BN2HEX
            LD      A, H
            CALL    PRINT_CHAR
            LD      A, L
            CALL    PRINT_CHAR
;
; PrÃ©pare le buffer de conversion et ajoute des espaces sÃ©parateurs
            LD      HL, DECIMAL_OUT_BUFFER  ; Pointe sur le buffer
            LD      B, 8                    ; 8 octets Ã  effacer
            CALL    CLEAR_BUFFER            ; Remet le buffer Ã  0
            CALL    SPACE                   ; Espace sÃ©parateur
            CALL    SPACE
;
; Affiche 8 octets consÃ©cutifs en hexadÃ©cimal
            LD      HL, (MEM_POINTER)
            CALL    PRINT_BYTE              ; Affiche (HL) en hex + espace, INC HL
            CALL    PRINT_BYTE
            CALL    PRINT_BYTE
            CALL    PRINT_BYTE
            CALL    PRINT_BYTE
            CALL    PRINT_BYTE
            CALL    PRINT_BYTE
            CALL    PRINT_BYTE
;
            CALL    KEYIN                   ; Attend une touche (UP/DOWN â navigue)
            JP      PRINT_MEM               ; RÃ©-affiche avec la nouvelle adresse
;
; Affiche l'octet (HL) en hex + espace, puis INC HL
PRINT_BYTE:
            PUSH    HL                      ; Sauvegarde HL
            LD      A, (HL)                 ; Charge l'octet Ã  afficher
            CALL    BN2HEX                  ; Convertit â H=nibble haut ASCII, L=nibble bas ASCII
            LD      A, H                    ; Premier chiffre hex
            CALL    PRINT_CHAR
            LD      A, L                    ; DeuxiÃ¨me chiffre hex
            CALL    PRINT_CHAR
            CALL    SPACE                   ; Espace entre les octets
            POP     HL                      ; Restaure HL
            INC     HL                      ; Avance au prochain octet
            RET
;
; Remplit B octets Ã  0 Ã  partir de (HL)
CLEAR_BUFFER:
            XOR     A                       ; A = 0
            LD      (HL), A                 ; Ãcrit 0
            INC     HL                      ; Octet suivant
            DJNZ    CLEAR_BUFFER            ; RÃ©pÃ¨te B fois
            RET
;
;
;===============================================================================
;  CONVERSIONS NUMÃRIQUES
;===============================================================================
;
; Convertit l'octet dans A en deux caractÃ¨res ASCII hexadÃ©cimaux
; RÃ©sultat : H = nibble haut ASCII (ex: "A"), L = nibble bas ASCII (ex: "F")
BN2HEX:
            LD      B, A                    ; Sauvegarde la valeur originale dans B
            AND     $F0                     ; Isole les 4 bits hauts (masque les 4 bas)
            RRCA                            ; DÃ©cale le nibble haut vers les bits 0-3
            RRCA                            ; (4 rotations droite = divise par 16)
            RRCA
            RRCA
            CALL    NASCII                  ; Convertit nibble 0-15 en ASCII "0"-"F"
            LD      H, A                    ; Stocke le premier chiffre hex dans H
            LD      A, B                    ; Recharge la valeur originale
            AND     $0F                     ; Isole les 4 bits bas
            CALL    NASCII                  ; Convertit nibble 0-15 en ASCII
            LD      L, A                    ; Stocke le deuxiÃ¨me chiffre hex dans L
            RET
;
; Convertit un nibble (valeur 0-15) en caractÃ¨re ASCII ("0"-"9" ou "A"-"F")
NASCII:
            CP      10                      ; Valeur < 10 ?
            JR      C, NAS1                 ; Oui â c"est un chiffre "0"-"9'
            ADD     A, 7                    ; Non â ajuste pour "A"-"F" (car "A" - "0" - 10 = 7)
NAS1:
            ADD     A, "0"                  ; Ajoute le code ASCII de "0" ($30)
            RET                             ; Retourne le caractÃ¨re ASCII dans A
;
; Convertit un entier 16 bits (DE) en chaÃ®ne dÃ©cimale ASCII dans le buffer (HL)
; Algorithme : extraction successive des chiffres par division par 10 (rotation 16 bits)
BIN_TO_DEC:
            LD      (BUFPTR), HL            ; Sauvegarde le pointeur de buffer
            EX      DE, HL                  ; HL = valeur Ã  convertir (DE â HL)
            XOR     A                       ; A = 0
            LD      (CURLEN), A             ; Longueur courante du buffer = 0
            LD      A, H                    ; Charge l'octet haut pour tester le signe
            LD      (NGFLAG), A             ; Sauvegarde l'indicateur de signe
            OR      A                       ; Met Ã  jour le flag S (nÃ©gatif si bit 7 = 1)
            JP      P, CNVERT               ; Positif (bit 7=0) â conversion directe
;
; Valeur nÃ©gative : calcul de la valeur absolue (complÃ©ment Ã  2)
            EX      DE, HL                  ; DE = valeur nÃ©gative
            LD      HL, 0                   ; HL = 0
            OR      A                       ; Efface carry
            SBC     HL, DE                  ; HL = 0 - DE (valeur absolue)
;
; Boucle de conversion : extrait les chiffres dÃ©cimaux par division par 10
CNVERT:
            LD      E, 0                    ; E = reste de la division (initialisÃ© Ã  0)
            LD      B, 16                   ; 16 bits Ã  traiter
            OR      A                       ; Efface le carry avant la boucle
DVLOOP:
            RL      L                       ; DÃ©cale L Ã  gauche, MSB â carry
            RL      H                       ; DÃ©cale H Ã  gauche, carry â LSB
            RL      E                       ; DÃ©cale le reste, carry â LSB
            LD      A, E                    ; A = reste courant
            SUB     10                      ; Soustrait 10 (test si reste >= 10)
            CCF                             ; Inverse le carry (si soustraction OK â carry=1)
            JR      NC, DECCNT              ; Carry=0 â reste < 10, garde E intact
            LD      E, A                    ; Carry=1 â reste >= 10, met Ã  jour E = E - 10
DECCNT:
            DJNZ    DVLOOP                  ; RÃ©pÃ¨te pour les 16 bits
            RL      L                       ; RÃ©cupÃ¨re le dernier bit du quotient
            RL      H
;
CHINS:
            LD      A, E                    ; A = chiffre des unitÃ©s (reste final)
            ADD     A, "0"                  ; Convertit en ASCII
            CALL    INSERT                  ; InsÃ¨re le chiffre en tÃªte du buffer
            LD      A, H                    ; Teste si le quotient est nul
            OR      L
            JR      NZ, CNVERT              ; Non â un autre chiffre Ã  extraire
;
EXIT:
            LD      A, (NGFLAG)             ; Recharge l'indicateur de signe
            OR      A
            JP      P, POS                  ; Positif â fin sans signe
            LD      A, "-"                  ; NÃ©gatif â insÃ¨re le signe moins
            CALL    INSERT
POS:
            RET
;
; InsÃ¨re le caractÃ¨re A en tÃªte du buffer (dÃ©cale les caractÃ¨res existants d'une position)
INSERT:
            PUSH    HL                      ; Sauvegarde HL
            PUSH    AF                      ; Sauvegarde A (le caractÃ¨re Ã  insÃ©rer)
            LD      HL, (BUFPTR)            ; HL = pointeur courant dans le buffer
            LD      D, H                    ; DE = HL + 1 (destination du dÃ©calage)
            LD      E, L
            INC     DE
            LD      (BUFPTR), DE            ; Avance le pointeur de 1
            LD      A, (CURLEN)             ; Charge la longueur courante
            OR      A                       ; Longueur = 0 ?
            JR      Z, EXITMR               ; Oui â pas de dÃ©calage nÃ©cessaire
            LD      C, A                    ; BC = longueur (B=0 dÃ©jÃ )
            LD      B, 0
            LDDR                            ; DÃ©cale BC octets de (HL) vers (DE) en dÃ©crÃ©mentant (crÃ©e la place)
EXITMR:
            LD      A, (CURLEN)             ; Recharge la longueur
            INC     A                       ; IncrÃ©mente la longueur
            LD      (CURLEN), A             ; Sauvegarde la nouvelle longueur
            LD      (HL), A                 ; Ãcrit la longueur en premiÃ¨re case du buffer (octet 0)
            EX      DE, HL                  ; HL = BUFPTR + 1 (position d'insertion)
            POP     AF                      ; Restaure A (le caractÃ¨re)
            LD      (HL), A                 ; Ãcrit le caractÃ¨re en tÃªte
            POP     HL                      ; Restaure HL
            RET
;
;
;===============================================================================
;  TEMPORISATION
;===============================================================================
;
; Tempo logicielle â BC = durÃ©e en millisecondes (~4000 cycles d'horloge par ms)
; DELAY 1 ms
DELAY_1MS:
            LD      BC, 1
            JP      DELAY

; DELAY 10 ms
DELAY_10MS:
            LD      BC, 10
            JP      DELAY
; DELAY 20 ms
DELAY_20MS:
            LD      BC, 20
            JP      DELAY

; DELAY 100 ms
DELAY_100MS:
            LD      BC, 100
            JP      DELAY

; DELAY 1 seconde
DELAY_1000mS:
            LD      BC, 1000
            JP      DELAY

; DELAY 5 secondes
DELAY_5000mS:
            LD      BC, 5000
            JP      DELAY
DELAY:
            PUSH    AF                      ; Sauvegarde AF
            PUSH    HL                      ; Sauvegarde HL
            LD      DE,-1                   ; DE = -1 (valeur de dÃ©crÃ©mentation)
LOOP1:
            LD      HL, 172                 ; HL = 172 (calibrÃ© pour ~1 ms Ã  la frÃ©quence du CPU)
LOOP2:
            ADD     HL, DE                  ; DÃ©crÃ©mente HL (HL = HL - 1)
            JR      C, LOOP2                ; Carry = dÃ©bordement â pas encore Ã  0, continue
            DEC     BC                      ; DÃ©crÃ©mente le compteur de ms
            LD      A, B                    ; Teste si BC = 0
            OR      C                       ; A = B OR C
            JP      NZ, LOOP1               ; BC â  0 â continue pour une autre ms
            POP     HL                      ; Restaure HL
            POP     AF                      ; Restaure AF
            RET
;
;
;===============================================================================
;  DONNÃES GRAPHIQUES â BITMAP 128x64
;===============================================================================
;
BITMAP1:
            DB      $ED, $C0, $00, $00, $17, $FF, $FD, $F0, $00, $00, $3C, $7F, $FE, $F8, $80, $03
            DB      $D5, $00, $00, $00, $00, $25, $2A, $A8, $01, $C6, $76, $2F, $6B, $7B, $20, $00
            DB      $FB, $C0, $00, $00, $00, $00, $F5, $80, $07, $FB, $7C, $3F, $FD, $F8, $C0, $00
            DB      $ED, $40, $00, $00, $00, $00, $10, $00, $3F, $BF, $77, $B7, $7F, $F5, $40, $00
            DB      $D5, $80, $00, $00, $00, $00, $00, $01, $FB, $EB, $FD, $7F, $BF, $F0, $20, $00
;
;
;===============================================================================
;  TABLE CLAVIER (org $0780)
;===============================================================================
;
.ORG    $0780
;
KEY_MAP:
            DB      "????????"
            DB      "@abcdefg"
            DB      "hijklmno"
            DB      "pqrstuvw"
            DB      "xyz", $F1, $F2, $F3, $F4, " "
            DB      "01234567"
            DB      "89::,-./"
            DB      $0D, $1B, $08, "????", $0F
;
KEY_MAP_UPPER:
            DB      "????????"
            DB      "@ABCDEFG"
            DB      "HIJKLMNO"
            DB      "PQRSTUVW"
            DB      "XYZ", $5B, $5C, $5D, $5E, " "
            DB      $00, "!", $22, "#", "$", "%", "&", "'"
            DB      "()#+<=>?"
            DB      $0D, $1B, $08, "????", $0F
;
;===============================================================================
;  FIN
;===============================================================================