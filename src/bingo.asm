; ============================================================
; PROJECT : Two-Player Bingo Game            (8086 asm, emu8086)
; COURSE  : COAL | BS(IT)-6A | Bahria University | Spring 2026
; ------------------------------------------------------------
; Member 1 - Muhammad Ehsan   (01-135232-057)
;            Data segment, NextRandom, Shuffle, SortCalled
; Member 2 - Raja Abdulrehman (01-135232-081)
;            Main, game loop, FlushKeys, ReadNum, MarkBoth,
;            CheckCalled
; Member 3 - Noorullah        (01-135232-079)
;            CalcOffset, PutChar, PrintText, PrintNum, DrawCard,
;            DrawMark, CountLines, ShowCalled, ShowStatus
; ------------------------------------------------------------
; HOW TO PLAY: each player gets a 5x5 card with 1-25 in random
; order. Players take turns typing a number (1-25) + Enter.
; That number becomes XX on BOTH cards. 5 XX in a row, column
; or diagonal = 1 line. First player to 5 lines wins (BINGO).
; Keep the emu8086 screen at 80x25 and step delay at 0.
; ------------------------------------------------------------
; REQUIREMENTS - search for the tag to find each one:
;   [R1] video memory B800h   [R2] data + addressing modes
;   [R3] CMP + JA/JB/JG/JL    [R4] main loop, nested loop, JMP
;   [R5] bubble sort          [R6] procedures, stack, locals
;   [R7] number->ASCII, key ASCII test   [R8] memory map
; ------------------------------------------------------------
; [R8] MEMORY MAP - worked example (check in emu8086 memory):
;   First number of Player 1 card = row 4, column 8
;   offset   = (4 x 80 + 8) x 2 = 656 = 0290h
;   address  = B800:0290
;   physical = B800h x 10h + 0290h = B8000h + 0290h = B8290h
; ============================================================

.model small
.stack 200h

WIN_LINES equ 5             ; lines needed to win
CARD_ROW  equ 4             ; screen row of each card's first row
CARD1_COL equ 8             ; screen column of Player 1 card
CARD2_COL equ 48            ; screen column of Player 2 card

; ============================================================
; [R2] DATA SEGMENT - all game state is kept here
; ============================================================
.data
card1       db 25 dup(0)    ; Player 1 card (5x5 stored in a row)
card2       db 25 dup(0)    ; Player 2 card
mark1       db 25 dup(0)    ; Player 1 marks: 1 = XX, 0 = not
mark2       db 25 dup(0)    ; Player 2 marks
pool        db 25 dup(0)    ; numbers 1-25 used for shuffling
called      db 25 dup(0)    ; numbers called so far (sorted)
calledCount dw 0            ; how many numbers called
swapped     db 0            ; bubble sort flag: 1 = a swap happened
seed        dw 1234h        ; random number seed
num         db 0            ; number typed this turn
turn        db 1            ; 1 = Player 1, 2 = Player 2
lines1      dw 0            ; lines completed by Player 1
lines2      dw 0            ; lines completed by Player 2

txtTitle    db 'TWO PLAYER BINGO GAME', 0
txtStart    db 'PRESS ANY KEY TO START', 0
txtP1       db 'PLAYER 1', 0
txtP2       db 'PLAYER 2', 0
txtTie      db 'TIE     ', 0
txtLines    db 'LINES:', 0
txtLead     db 'LEADER:', 0
txtCalled   db 'CALLED NUMBERS (SORTED):', 0
txtAsk1     db 'PLAYER 1, TYPE A NUMBER (1-25) + ENTER:', 0
txtAsk2     db 'PLAYER 2, TYPE A NUMBER (1-25) + ENTER:', 0
txtInvalid  db 'INVALID! ENTER A NUMBER FROM 1 TO 25.', 0
txtRepeat   db 'ALREADY CALLED! PICK ANOTHER NUMBER. ', 0
txtWin1     db '* BINGO! PLAYER 1 WINS! *', 0
txtWin2     db '* BINGO! PLAYER 2 WINS! *', 0
txtDraw     db '* BINGO! IT IS A DRAW!  *', 0
txtExit     db 'PRESS ANY KEY TO EXIT', 0
txtXX       db 'XX', 0
txtBlank4   db '    ', 0
txtBlank    db 40 dup(' '), 0

; PUTTEXT row, col, text -> pushes 3 parameters, calls PrintText
PUTTEXT macro prow, pcol, ptext
    mov ax, prow
    push ax
    mov ax, pcol
    push ax
    mov ax, offset ptext
    push ax
    call PrintText
endm

.code
; ============================================================
; CalcOffset   in: AX = row, BX = column   out: DI = offset
; [R1] offset = (row x 80 + column) x 2,  row x 80 = row x 64 + row x 16
; ============================================================
CalcOffset proc
    push cx                 ; [R6] save registers we change
    mov di, ax
    mov cl, 6
    shl ax, cl              ; row x 64
    mov cl, 4
    shl di, cl              ; row x 16
    add ax, di              ; row x 80
    add ax, bx              ; + column
    shl ax, 1               ; x 2 (1 byte ASCII + 1 byte colour)
    mov di, ax
    pop cx                  ; [R6] restore
    ret
CalcOffset endp

; ============================================================
; PutChar(row, col, cell)   [R1] writes 1 cell to video memory
; [R6] parameters on the stack: [bp+8]=row [bp+6]=col [bp+4]=cell
; ============================================================
PutChar proc
    push bp
    mov bp, sp
    push ax
    push bx
    push di
    push es
    mov ax, 0B800h          ; [R1] video memory segment
    mov es, ax
    mov ax, [bp+8]          ; row
    mov bx, [bp+6]          ; column
    call CalcOffset
    mov ax, [bp+4]          ; AH = colour, AL = ASCII
    mov es:[di], ax         ; [R1] write directly to the screen
    pop es
    pop di
    pop bx
    pop ax
    pop bp
    ret 6                   ; [R6] remove 3 parameters
PutChar endp

; ============================================================
; PrintText(row, col, textAddress)  prints text ending with 0
; ============================================================
PrintText proc
    push bp
    mov bp, sp
    push ax
    push bx
    push si
    push di
    push es
    mov ax, 0B800h          ; [R1]
    mov es, ax
    mov ax, [bp+8]
    mov bx, [bp+6]
    call CalcOffset         ; DI = first cell
    mov si, [bp+4]          ; SI = address of text
    mov ah, 0Fh             ; white colour
pt_next:
    mov al, [si]            ; [R2-INDIRECT] read char at address in SI
    cmp al, 0               ; 0 = end of text
    je pt_done
    mov es:[di], ax         ; [R1] write char + colour
    add di, 2               ; next screen cell
    inc si                  ; next character
    jmp pt_next
pt_done:
    pop es
    pop di
    pop si
    pop bx
    pop ax
    pop bp
    ret 6
PrintText endp

; ============================================================
; PrintNum(row, col, value)  prints 0-99 as 2 characters
; [R7] number -> ASCII digits
; ============================================================
PrintNum proc
    push bp
    mov bp, sp
    push ax
    push bx
    push di
    push es
    mov ax, 0B800h          ; [R1]
    mov es, ax
    mov ax, [bp+8]
    mov bx, [bp+6]
    call CalcOffset
    mov ax, [bp+4]          ; value
    mov bl, 10
    div bl                  ; AL = tens, AH = ones
    mov bl, ah              ; keep ones digit
    mov ah, 0Fh             ; white colour
    cmp al, 0
    jne pn_tens
    mov al, ' '             ; no tens digit -> space
    jmp pn_put
pn_tens:
    add al, '0'             ; [R7] digit -> ASCII (3 -> '3' = 33h)
pn_put:
    mov es:[di], ax         ; [R1] tens
    mov al, bl
    add al, '0'             ; [R7] digit -> ASCII
    mov es:[di+2], ax       ; [R1] ones
    pop es
    pop di
    pop bx
    pop ax
    pop bp
    ret 6
PrintNum endp

; ============================================================
; ClearScreen - 80x25 text mode (clears screen) + hide cursor
; ============================================================
ClearScreen proc
    push ax
    push cx
    mov ah, 00h
    mov al, 03h
    int 10h
    mov ah, 01h
    mov cx, 2000h
    int 10h
    pop cx
    pop ax
    ret
ClearScreen endp

; ============================================================
; NextRandom - returns random number in AX
; seed = seed x 25173 + 13849  (formula from the manual)
; ============================================================
NextRandom proc
    push dx
    mov ax, seed            ; [R2-DIRECT]
    mov dx, 25173
    mul dx                  ; DX:AX = seed x 25173 (keep AX)
    add ax, 13849
    mov seed, ax
    pop dx
    ret
NextRandom endp

; ============================================================
; Shuffle(cardAddress) - fills a card with 1-25 in random order
; [R6] parameter on the stack: [bp+4] = card address
; ============================================================
Shuffle proc
    push bp
    mov bp, sp
    push ax
    push bx
    push cx
    push dx
    push si
    push di
    mov si, 0               ; pool = 1, 2, 3 ... 25
    mov al, 1
    mov cx, 25
sh_fill:
    mov pool[si], al        ; [R2-INDEXED] pool + SI
    inc si
    inc al
    loop sh_fill
    mov bx, 24              ; i = 24 down to 1
sh_mix:
    call NextRandom         ; AX = random
    xor dx, dx
    mov cx, bx
    inc cx
    div cx                  ; DX = random j from 0 to i
    mov si, dx
    mov al, pool[bx]        ; swap pool[i] and pool[j]
    xchg al, pool[si]
    mov pool[bx], al
    dec bx
    jnz sh_mix
    mov di, [bp+4]          ; DI = card address
    mov si, 0
    mov cx, 25
sh_copy:
    mov al, pool[si]
    mov [di], al            ; [R2-INDIRECT] card cell at address DI
    inc di
    inc si
    loop sh_copy
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    pop bp
    ret 2
Shuffle endp

; ============================================================
; DrawCard(row, col, cardAddress, markAddress)
; [R6] stack parameters: [bp+10]=row [bp+8]=col
;      [bp+6]=card address [bp+4]=mark address
; [R6] local variables: [bp-2]=current row [bp-4]=current col
; [R4] NESTED LOOP: outer loop = 5 rows, inner loop = 5 columns
; ============================================================
DrawCard proc
    push bp
    mov bp, sp
    sub sp, 4               ; [R6] make room for 2 local variables
    push ax                 ; [R6] save registers we change
    push bx
    push cx
    push si
    mov ax, [bp+10]
    mov [bp-2], ax          ; local: current row
    mov si, 0               ; cell index 0-24
    mov cx, 5               ; [R4] outer loop: 5 rows
dc_row:
    push cx                 ; save outer count (LOOP uses CX)
    mov ax, [bp+8]
    mov [bp-4], ax          ; local: current col = first col
    mov cx, 5               ; [R4] inner loop: 5 columns
dc_cell:
    mov bx, [bp+4]          ; mark array
    cmp byte ptr [bx+si], 1 ; [R2-INDEXED] base BX + index SI
    je dc_xx
    mov bx, [bp+6]          ; card array
    mov al, [bx+si]         ; the number in this cell
    mov ah, 0
    push word ptr [bp-2]
    push word ptr [bp-4]
    push ax
    call PrintNum
    jmp dc_next
dc_xx:
    push word ptr [bp-2]    ; PrintText(row, col, txtXX)
    push word ptr [bp-4]
    mov ax, offset txtXX
    push ax
    call PrintText
dc_next:
    add word ptr [bp-4], 3  ; next cell is 3 columns right
    inc si
    loop dc_cell            ; [R4] inner loop
    pop cx
    inc word ptr [bp-2]     ; next row
    loop dc_row             ; [R4] outer loop
    pop si                  ; [R6] restore in reverse order
    pop cx
    pop bx
    pop ax
    mov sp, bp              ; [R6] remove local variables
    pop bp
    ret 8                   ; [R6] remove 4 parameters
DrawCard endp

; ============================================================
; DrawMark(cellIndex, cardCol) - draws XX on one cell only
; row = CARD_ROW + index / 5, col = cardCol + (index mod 5) x 3
; ============================================================
DrawMark proc
    push bp
    mov bp, sp
    push ax
    push bx
    mov ax, [bp+6]          ; cell index 0-24
    mov bl, 5
    div bl                  ; AL = row in card, AH = column in card
    mov bl, ah
    mov ah, 0
    add ax, CARD_ROW
    push ax                 ; screen row
    mov al, 3
    mul bl                  ; AX = column in card x 3
    add ax, [bp+4]
    push ax                 ; screen column
    mov ax, offset txtXX
    push ax
    call PrintText
    pop bx
    pop ax
    pop bp
    ret 4
DrawMark endp

; ============================================================
; CountLines(markAddress) - returns in AX the number of full
; lines (5 rows + 5 columns + 2 diagonals).
; Marks are 0 or 1, so AND of 5 marks = 1 only if all are XX.
; [R6] stack parameter: [bp+4] = mark address
; [R6] local variable:  [bp-2] = lines found
; ============================================================
CountLines proc
    push bp
    mov bp, sp
    sub sp, 2               ; [R6] room for 1 local variable
    push bx                 ; [R6] save registers
    push cx
    push si
    mov word ptr [bp-2], 0  ; lines = 0
    mov bx, [bp+4]          ; BX = mark array
    mov si, 0               ; rows: cells si .. si+4
    mov cx, 5
cl_row:
    mov al, [bx+si]
    and al, [bx+si+1]
    and al, [bx+si+2]
    and al, [bx+si+3]
    and al, [bx+si+4]
    jz cl_row_no            ; ZF = 1 -> not all 5 marked
    inc word ptr [bp-2]
cl_row_no:
    add si, 5
    loop cl_row
    mov si, 0               ; columns: si, si+5 ... si+20
    mov cx, 5
cl_col:
    mov al, [bx+si]
    and al, [bx+si+5]
    and al, [bx+si+10]
    and al, [bx+si+15]
    and al, [bx+si+20]
    jz cl_col_no
    inc word ptr [bp-2]
cl_col_no:
    inc si
    loop cl_col
    mov al, [bx]            ; diagonal 0, 6, 12, 18, 24
    and al, [bx+6]
    and al, [bx+12]
    and al, [bx+18]
    and al, [bx+24]
    jz cl_diag2
    inc word ptr [bp-2]
cl_diag2:
    mov al, [bx+4]          ; diagonal 4, 8, 12, 16, 20
    and al, [bx+8]
    and al, [bx+12]
    and al, [bx+16]
    and al, [bx+20]
    jz cl_done
    inc word ptr [bp-2]
cl_done:
    mov ax, [bp-2]          ; return lines in AX
    pop si                  ; [R6] restore
    pop cx
    pop bx
    mov sp, bp              ; [R6] remove local variable
    pop bp
    ret 2
CountLines endp

; ============================================================
; MarkBoth - finds 'num' on both cards, marks it, draws XX
; ============================================================
MarkBoth proc
    push ax
    push cx
    push si
    mov cx, 25
    mov si, 0
mb_loop:
    mov al, card1[si]       ; [R2-INDEXED] card1 + SI
    cmp al, num
    jne mb_card2
    mov mark1[si], 1
    push si                 ; DrawMark(index, CARD1_COL)
    mov ax, CARD1_COL
    push ax
    call DrawMark
mb_card2:
    mov al, card2[si]
    cmp al, num
    jne mb_next
    mov mark2[si], 1
    push si                 ; DrawMark(index, CARD2_COL)
    mov ax, CARD2_COL
    push ax
    call DrawMark
mb_next:
    inc si
    loop mb_loop
    pop si
    pop cx
    pop ax
    ret
MarkBoth endp

; ============================================================
; CheckCalled - AL = 1 if 'num' was already called, else 0
; ============================================================
CheckCalled proc
    push cx
    push si
    mov al, 0
    mov cx, calledCount
    jcxz cc_done            ; nothing called yet
    mov si, 0
cc_loop:
    mov ah, called[si]
    cmp ah, num
    je cc_found
    inc si
    loop cc_loop
    jmp cc_done
cc_found:
    mov al, 1
cc_done:
    pop si
    pop cx
    ret
CheckCalled endp

; ============================================================
; [R5] SortCalled - BUBBLE SORT of called[] (small to big)
; Each pass compares neighbours from the end to the start and
; swaps them if the left one is bigger, so small numbers
; "bubble" to the front. 'swapped' flag: stop when a whole
; pass makes no swap.
; ============================================================
SortCalled proc
    push ax
    push cx
    push si
sc_pass:
    mov swapped, 0          ; [R5] flag = no swap yet
    mov cx, calledCount
    cmp cx, 2
    jb sc_done              ; [R3-UNSIGNED] count is never negative
    dec cx                  ; compares = count - 1
    mov si, calledCount
    sub si, 2               ; SI = index of the last pair
sc_compare:
    mov al, called[si]      ; left number
    cmp al, called[si+1]    ; [R5] compare with right number
    jbe sc_noswap           ; [R3-UNSIGNED] 1-25 are never negative
    xchg al, called[si+1]   ; [R5] swap the pair
    mov called[si], al
    mov swapped, 1          ; [R5] flag = a swap happened
sc_noswap:
    dec si
    loop sc_compare
    cmp swapped, 1
    je sc_pass              ; [R5] a swap happened -> another pass
sc_done:
    pop si
    pop cx
    pop ax
    ret
SortCalled endp

; ============================================================
; ShowCalled - prints the sorted called numbers on row 15
; ============================================================
ShowCalled proc
    push ax
    push bx
    push cx
    push dx
    mov cx, calledCount
    jcxz scl_done
    mov bx, 0               ; index into called[]
    mov dx, 2               ; screen column
scl_next:
    mov ax, 15
    push ax
    push dx
    mov al, called[bx]      ; [R2-INDEXED] called + BX
    mov ah, 0
    push ax
    call PrintNum
    add dx, 3
    inc bx
    loop scl_next
scl_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret
ShowCalled endp

; ============================================================
; ShowStatus - counts and shows lines, shows the leader
; ============================================================
ShowStatus proc
    push ax
    push bx
    mov ax, offset mark1
    push ax
    call CountLines
    mov lines1, ax
    mov ax, offset mark2
    push ax
    call CountLines
    mov lines2, ax
    mov ax, 10              ; Player 1 lines at row 10, col 15
    push ax
    mov ax, 15
    push ax
    push lines1
    call PrintNum
    mov ax, 10              ; Player 2 lines at row 10, col 55
    push ax
    mov ax, 55
    push ax
    push lines2
    call PrintNum
    ; [R3-SIGNED] lead = lines1 - lines2 can be NEGATIVE:
    ; 1 - 3 = -2 = FFFEh. Signed JG/JL read FFFEh as -2 (correct).
    ; Unsigned JA/JB would read it as 65534 (wrong leader).
    mov ax, lines1
    sub ax, lines2
    cmp ax, 0
    jg ss_p1                ; [R3-SIGNED] lead > 0 -> Player 1 ahead
    jl ss_p2                ; [R3-SIGNED] lead < 0 -> Player 2 ahead
    mov bx, offset txtTie
    jmp ss_show
ss_p1:
    mov bx, offset txtP1
    jmp ss_show
ss_p2:
    mov bx, offset txtP2
ss_show:
    mov ax, 12              ; PrintText(12, 16, bx)
    push ax
    mov ax, 16
    push ax
    push bx
    call PrintText
    pop bx
    pop ax
    ret
ShowStatus endp

; ============================================================
; FlushKeys - throws away old key presses
; ============================================================
FlushKeys proc
    push ax
fk_check:
    mov ah, 01h
    int 16h                 ; ZF = 1 -> no key waiting
    jz fk_done
    mov ah, 00h
    int 16h                 ; remove the old key
    jmp fk_check
fk_done:
    pop ax
    ret
FlushKeys endp

; ============================================================
; ReadNum - reads 1 or 2 digits + Enter, shows them in yellow.
; Returns the number in AX (0 = invalid).
; [R7] tests each key by its ASCII code
; ============================================================
ReadNum proc
    push bx
    push cx
    push dx
    xor bx, bx              ; BX = number so far
    xor cx, cx              ; CX = digits typed
rn_key:
    mov ah, 00h
    int 16h                 ; wait for key: AL = ASCII code
    cmp al, 13              ; [R7] 13 = ASCII of Enter
    je rn_enter
    ; [R3-UNSIGNED] ASCII codes are 0-255 (never negative) -> JB / JA
    cmp al, '0'             ; [R7] '0' = 30h
    jb rn_bad               ; [R3-UNSIGNED] JB: below '0' = not a digit
    cmp al, '9'             ; [R7] '9' = 39h
    ja rn_bad               ; [R3-UNSIGNED] JA: above '9' = not a digit
    cmp cx, 2
    jae rn_bad              ; already 2 digits
    mov dl, al              ; keep the key
    mov ax, 17              ; PutChar(17, 42 + count, yellow digit)
    push ax
    mov ax, 42
    add ax, cx
    push ax
    mov al, dl
    mov ah, 0Eh
    push ax
    call PutChar
    sub dl, '0'             ; [R7] ASCII -> number ('7' -> 7)
    mov ax, bx
    mov bl, 10
    mul bl                  ; AX = number x 10
    add al, dl              ; + new digit
    mov bl, al
    mov bh, 0
    inc cx
    jmp rn_key
rn_enter:
    cmp cx, 0
    je rn_bad               ; Enter without digits
    mov ax, bx
    jmp rn_done
rn_bad:
    mov ax, 0
rn_done:
    pop dx
    pop cx
    pop bx
    ret
ReadNum endp

; ============================================================
; MAIN
; ============================================================
main proc
    mov ax, @data           ; [R2] DS = our data segment
    mov ds, ax

    call ClearScreen
    PUTTEXT 10, 29, txtTitle
    PUTTEXT 12, 29, txtStart
    call FlushKeys
wait_key:                   ; seed grows while we wait, so the
    inc seed                ; cards are different every game
    mov ah, 01h
    int 16h
    jz wait_key             ; ZF = 1 -> no key yet
    mov ah, 00h
    int 16h

    mov ax, offset card1    ; Shuffle(card1)
    push ax
    call Shuffle
    mov ax, offset card2    ; Shuffle(card2)
    push ax
    call Shuffle

    call ClearScreen
    PUTTEXT 0, 29, txtTitle
    PUTTEXT 2, CARD1_COL, txtP1
    PUTTEXT 2, CARD2_COL, txtP2
    PUTTEXT 10, CARD1_COL, txtLines
    PUTTEXT 10, CARD2_COL, txtLines
    PUTTEXT 12, CARD1_COL, txtLead
    PUTTEXT 14, 2, txtCalled

    mov ax, CARD_ROW        ; DrawCard(row, col, card1, mark1)
    push ax
    mov ax, CARD1_COL
    push ax
    mov ax, offset card1
    push ax
    mov ax, offset mark1
    push ax
    call DrawCard
    mov ax, CARD_ROW        ; DrawCard(row, col, card2, mark2)
    push ax
    mov ax, CARD2_COL
    push ax
    mov ax, offset card2
    push ax
    mov ax, offset mark2
    push ax
    call DrawCard
    call ShowStatus

; ------------------------------------------------------------
; [R4] MAIN LOOP - one pass = one turn
; ------------------------------------------------------------
game_loop:
    call FlushKeys          ; ignore keys pressed too early
    mov bx, offset txtAsk1
    cmp turn, 1             ; [R2-DIRECT] read 'turn' by its name
    je gl_ask
    mov bx, offset txtAsk2
gl_ask:
    mov ax, 17              ; PrintText(17, 2, bx)
    push ax
    mov ax, 2
    push ax
    push bx
    call PrintText

get_input:
    PUTTEXT 17, 42, txtBlank4
    call ReadNum            ; AX = number (0 = invalid)
    cmp al, 1
    jb bad_input            ; [R3-UNSIGNED] JB: below 1 (no negatives)
    cmp al, 25
    ja bad_input            ; [R3-UNSIGNED] JA: above 25
    mov num, al             ; [R2-DIRECT]
    call CheckCalled
    cmp al, 1
    jne good_input
    PUTTEXT 19, 2, txtRepeat
    jmp get_input
bad_input:
    PUTTEXT 19, 2, txtInvalid
    jmp get_input

good_input:
    PUTTEXT 19, 2, txtBlank
    mov si, calledCount     ; add number to called[]
    mov al, num
    mov called[si], al      ; [R2-INDEXED]
    inc calledCount
    call MarkBoth           ; XX on both cards
    call SortCalled         ; [R5] bubble sort
    call ShowCalled
    call ShowStatus

    mov bx, offset txtDraw  ; win check
    cmp lines1, WIN_LINES
    jb p1_not_won           ; lines are counts (never negative)
    cmp lines2, WIN_LINES
    jae game_end            ; both have 5 lines = draw
    mov bx, offset txtWin1
    jmp game_end            ; [R4] JMP: state PLAYING -> GAME OVER
p1_not_won:
    mov bx, offset txtWin2
    cmp lines2, WIN_LINES
    jae game_end

    cmp turn, 1             ; switch turn
    je set_p2
    mov turn, 1
    jmp game_loop           ; [R4] JMP back to the main loop
set_p2:
    mov turn, 2
    jmp game_loop

game_end:
    mov ax, 19              ; PrintText(19, 2, bx) = result message
    push ax
    mov ax, 2
    push ax
    push bx
    call PrintText
    PUTTEXT 21, 2, txtExit
    call FlushKeys
    mov ah, 00h
    int 16h                 ; wait for a key
    mov ah, 4Ch
    int 21h                 ; end program
main endp

end main
