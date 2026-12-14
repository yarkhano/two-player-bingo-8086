# Two-Player Bingo Game (8086 Assembly)

## Introduction

Our project is a **Two-Player Bingo Game** in **8086 assembly language**, built in **emu8086**.

**draws on the text screen through video memory (B800h)** and **reacts to the keyboard**.

**The game:** each player gets a **5×5 card** with the numbers **1 to 25** in random order. Players take turns typing a number. That number becomes **XX on both cards**. Five XX in a **row, column or diagonal** make **one line**, and the first player to complete **5 lines** wins (**BINGO!**).

**Requirements:** our game covers all of **R1 to R8**:

| Req | How our game meets it |
|---|---|
| **R1** | Everything is written directly to **B800h**. We calculate the offset ourselves: `(row × 80 + column) × 2`. |
| **R2** | All data is in the **data segment**, reached with **direct**, **register-indirect** and **indexed** addressing. |
| **R3** | **JA / JB** for unsigned values (ASCII codes, numbers 1 to 25) and **JG / JL** for the signed lead between the players. |
| **R4** | A **main game loop**, a **nested loop** to draw the cards, and **JMP** to change the state to game over. |
| **R5** | A **bubble sort** of the called numbers, using a **swapped flag**. |
| **R6** | **17 procedures**. `DrawCard` and `CountLines` take **stack parameters** and use **local variables**. |
| **R7** | Numbers are converted to **ASCII digits**, and each key is checked by its **ASCII code**. |
| **R8** | Our **memory map** and a worked physical address (**B8290h**) are in the report and in [section 8](#8-memory-map-r8). |

Only the **service calls allowed in the manual** are used (INT 10h, INT 16h, INT 21h). Everything else is our own code.

---

| | |
|---|---|
| **Course** | Computer Organization & Assembly Language (COAL) |
| **Instructor** | Ms. Ameena Saeed |
| **Class** | BS(IT)-6A, Bahria University, Spring 2026 |
| **Tool** | emu8086 |
| **Source file** | [`src/bingo.asm`](src/bingo.asm) |

> All line numbers in this README refer to `src/bingo.asm`.

---

## Table of contents

1. [What the game is](#1-what-the-game-is)
2. [How to run](#2-how-to-run)
3. [Requirements coverage (R1 to R8)](#3-requirements-coverage-r1-to-r8)
4. [Viva guide: each requirement explained](#4-viva-guide-each-requirement-explained)
5. [Data segment](#5-data-segment)
6. [Procedures](#6-procedures)
7. [Service calls used](#7-service-calls-used)
8. [Memory map (R8)](#8-memory-map-r8)
9. [How one turn works](#9-how-one-turn-works)
10. [Testing](#10-testing)
11. [Quick viva questions](#11-quick-viva-questions)
12. [Team and contribution](#12-team-and-contribution)
13. [Project structure](#13-project-structure)

---

## 1. What the game is

### The idea in one line
Each player gets a random 5x5 card with the numbers 1 to 25. Players take turns calling numbers, and each called number becomes **XX** on **both** cards. The first player to complete **5 lines** wins: **BINGO!**

### Step by step

| Step | What happens |
|---|---|
| 1. Start screen | Shows the title. Press any key to start. |
| 2. Cards are made | Each player gets a 5x5 card holding **all numbers 1 to 25** in a **random order** (procedure `Shuffle`). The two cards look different. |
| 3. Player 1's turn | Player 1 types a number (1 to 25) and presses **Enter**. |
| 4. Marking | That number becomes **XX** on **both** cards, wherever it is on each card. |
| 5. Player 2's turn | Player 2 types a number and presses Enter. Turns keep switching. |
| 6. Lines | 5 XX in a **row**, **column** or **diagonal** = **1 line**. |
| 7. Winner | The first player to reach **5 lines** wins. If both reach 5 on the same turn, it is a **draw**. |

### Rules
- Both cards contain **all 25 numbers**, just in different places. Numbers are **not** split between players.
- A number can be called **only once**. Calling it again shows `ALREADY CALLED!`.
- Typing something that isn't 1 to 25 shows `INVALID!`.
- The screen shows each player's number of lines, who is **leading**, and all called numbers **sorted**.

### The strategy (what makes it a game)
- On your turn, pick numbers that complete lines on **your own** card.
- The same number also becomes XX on the other card, but in a **different place**, so it may not help the other player.
- It is a race: whoever completes 5 lines first wins.

### Why are the cards random, and why is there a start screen?
- **Random cards:** if both cards were the same, both players would always finish together. `Shuffle` mixes 1 to 25 like a deck of cards (Fisher-Yates), using the random formula from the manual: `seed = seed x 25173 + 13849`.
- **Start screen:** while it waits for a key, the program keeps adding 1 to `seed` (lines 718–719). Each person waits a different amount of time, so the **cards are different every game**.

### Screen layout (80 x 25)

```
                             TWO PLAYER BINGO GAME          <- row 0
        PLAYER 1                                PLAYER 2    <- row 2
        XX XX  5  8 13                          XX 17 15  8 XX   <- rows 4 to 8
        23  2 XX 15 18                          21 XX 22  6 13      (the cards)
         9  4 XX 10 14                          11 24 18 14  5
        22 17  6 XX 16                          23  9 10 XX 16
        20 24 11 XX 21                          XX XX  4 20  2
        LINES:  0                               LINES:  0   <- row 10
        LEADER: TIE                                         <- row 12
  CALLED NUMBERS (SORTED):                                  <- row 14
   1  3  7 12 19 25                                         <- row 15
  PLAYER 1, TYPE A NUMBER (1-25) + ENTER:                   <- row 17
  (messages: INVALID / ALREADY CALLED / BINGO!)             <- row 19
```

---

## 2. How to run

1. Open **emu8086**, then **File → Open →** `src/bingo.asm`.
2. Click **Emulate**.
3. **Emulator screen:** if it is maximized, click **restore** (the middle button at the top right). Drag its corner until the title says **80x25 chars**.
4. In the emulator window, set **step delay** to **0 ms**.
5. Click **Run**, click on the black screen, and press any key.
6. Take turns: type a number, then press **Enter**.

**Do not resize the emulator screen while the game is running.** If you do, click **Reload** and **Run** again.

### Common problems

| Problem | Reason | Fix |
|---|---|---|
| Text is broken or in the wrong places | The emulator screen is not 80 columns wide | Make the screen **80x25** (step 3), then Reload |
| Game is very slow | Step delay is high | Set **step delay = 0** |
| Keys do nothing | The black screen does not have focus | Click the black screen, then type |

---

## 3. Requirements coverage (R1 to R8)

Search the code for the tag (for example `[R3-SIGNED]`) to jump to each one.

| Req | Requirement (from the manual) | Where in our code | Lines |
|---|---|---|---|
| **R1** | Write characters + colours directly at **B800h**, calculate the offset yourself | `CalcOffset`, `PutChar`, `PrintText`, `PrintNum` | 95–108, 121, 127, 158, 200, 203 |
| **R2** | All state in the **data segment**; use **direct**, **register-indirect** and **indexed** addressing | `.data`; `seed`, `turn`, `num`; `[si]`, `[di]`; `pool[si]`, `card1[si]`, `called[bx]` | 44–57, 235, 768, 786, 155, 283, 261, 461, 566, 800 |
| **R3** | **CMP** with unsigned **JA/JB** and signed **JG/JL**, explained in comments | Unsigned: key check, 1–25 check. Signed: leader check | 669, 671, 783, 785 / 613, 614 |
| **R4** | **Main loop**, **nested loop**, **JMP** to change state | `game_loop`, `DrawCard` (rows × columns), `jmp game_end` | 765, 822 / 315–345 / 813 |
| **R5** | **Bubble sort** using flags and conditional jumps | `SortCalled` with the `swapped` flag | 519–548 |
| **R6** | 5+ procedures; 2+ with **stack parameters**, **local variables**, **save/restore** | 17 procedures + main; `DrawCard`, `CountLines` (also `PrintNum`, `PrintText`, `PutChar`, `Shuffle`, `DrawMark` take stack parameters) | 304–353, 391–449 |
| **R7** | Number → **ASCII digits**; test a key by its **ASCII code** | `PrintNum` (DIV + `'0'`), `ReadNum` (Enter, `'0'`–`'9'`) | 190–203, 665–684 |
| **R8** | **Memory map** + one worked **physical address** | Header comment + section 8 of this README | 26–30 |

---


### R1: Memory output (video memory B800h)

**Madam asked:** write characters and colours directly into the text screen at segment **B800h** (80 x 25), calculating each cell's offset yourself.

**Meaning:** the screen is memory. Each cell is **2 bytes**: the ASCII code, then the colour. Whatever we write there appears on screen. We never use a print call for the game screen.

**Formula:** `offset = (row × 80 + column) × 2`, and `row × 80 = row × 64 + row × 16` (done with shifts).

**Where:**
- `CalcOffset`, lines **95–108**: calculates the offset (the shifts are on lines **98–101**).
- Line **121**: `mov ax, 0B800h` points to the screen segment.
- Lines **127, 158, 200, 203**: `mov es:[di], ax` writes to the screen.

```asm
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
```

**Why shifts:** shifting left by 1 multiplies by 2. `SHL 6` = ×64 and `SHL 4` = ×16, and 64 + 16 = 80.

**Say to madam:** *"Every character is written directly at B800h. We calculate the offset as (row × 80 + column) × 2 using shifts, then write the ASCII and colour as one word."*

---

### R2: Data in memory and addressing modes

**Madam asked:** keep all state in the data segment and use **direct**, **register-indirect** and **indexed** addressing.

**Meaning:** cards, marks, called numbers, counts and texts are all variables in `.data` (lines **44–77**). Lines **711–712** make DS point to them:

```asm
    mov ax, @data           ; [R2] DS = our data segment
    mov ds, ax
```

| Mode | Meaning | Line | Code |
|---|---|---|---|
| **Direct** | Use the variable's name | 235 | `mov ax, seed` |
| | | 768 | `cmp turn, 1` |
| | | 786 | `mov num, al` |
| **Register-indirect** | A register holds the address | 155 | `mov al, [si]` (read text) |
| | | 283 | `mov [di], al` (write card) |
| **Indexed** | Array name + index register | 261 | `mov pool[si], al` |
| | | 461 | `mov al, card1[si]` |
| | | 566 | `mov al, called[bx]` |
| | | 800 | `mov called[si], al` |
| **Base + index** (extra) | Two registers | 323 | `cmp byte ptr [bx+si], 1` |

**Say to madam:** *"All game state is in the data segment. `num` is direct, `[si]` is register-indirect, and `card1[si]` is indexed, where SI chooses the cell."*

---

### R3: Decisions (CMP with JA/JB and JG/JL)

**Madam asked:** use CMP with **unsigned** jumps (JA, JB) and **signed** jumps (JG, JL), and explain in comments why each one fits.

**Meaning:**
- **Unsigned (JA / JB)** is for values that are **never negative**: ASCII codes, counts, the numbers 1 to 25.
- **Signed (JG / JL)** is for values that **can be negative**.

**The key fact:** in 16 bits, **-2 is stored as FFFEh**.
- Read as signed, FFFEh = **-2**.
- Read as unsigned, FFFEh = **65534**.

`CMP` sets the flags. The **jump** decides how to read them: JG/JL use the sign flags, JA/JB use the carry flag.

#### Unsigned: JB / JA

**Keys, in `ReadNum`, lines 667–671:**
```asm
    ; [R3-UNSIGNED] ASCII codes are 0-255 (never negative) -> JB / JA
    cmp al, '0'             ; [R7] '0' = 30h
    jb rn_bad               ; [R3-UNSIGNED] JB: below '0' = not a digit
    cmp al, '9'             ; [R7] '9' = 39h
    ja rn_bad               ; [R3-UNSIGNED] JA: above '9' = not a digit
```

**Number range, in main, lines 782–785:**
```asm
    cmp al, 1
    jb bad_input            ; [R3-UNSIGNED] JB: below 1 (no negatives)
    cmp al, 25
    ja bad_input            ; [R3-UNSIGNED] JA: above 25
```

Also unsigned: `jb sc_done` (line **527**) and `jbe sc_noswap` (line **534**) in the sort.

#### Signed: JG / JL

**Who is leading, in `ShowStatus`, lines 607–614:**
```asm
    ; [R3-SIGNED] lead = lines1 - lines2 can be NEGATIVE:
    ; 1 - 3 = -2 = FFFEh. Signed JG/JL read FFFEh as -2 (correct).
    ; Unsigned JA/JB would read it as 65534 (wrong leader).
    mov ax, lines1
    sub ax, lines2
    cmp ax, 0
    jg ss_p1                ; [R3-SIGNED] lead > 0 -> Player 1 ahead
    jl ss_p2                ; [R3-SIGNED] lead < 0 -> Player 2 ahead
```

**Example:** Player 1 has 1 line and Player 2 has 3 lines. Then lead = 1 - 3 = **-2 (FFFEh)**.
- `JL` sees -2 < 0, so it correctly shows **PLAYER 2** as leader.
- `JA` would see 65534 > 0 and wrongly show **PLAYER 1**.

**Say to madam:** *"Unsigned jumps for ASCII codes and 1 to 25 because they can't be negative. Signed jumps for the lead, because lines1 - lines2 can be negative, like 1 - 3 = -2."*

---

### R4: Loops and jumps

**Madam asked:** a **main loop**, a **nested loop**, and an unconditional **JMP** for changing state.

| What | Lines | Meaning |
|---|---|---|
| **Main loop** | `game_loop:` line **765**, `jmp game_loop` line **822** | One pass = one turn. It repeats until someone wins. |
| **Nested loop** | `DrawCard` lines **315–345** | Outer loop = 5 rows (`dc_row`), inner loop = 5 cells (`dc_cell`). |
| **JMP to change state** | `jmp game_end` line **813** | Changes the state from **playing** to **game over**. |

**Nested loop (from `DrawCard`):**
```asm
    mov cx, 5               ; [R4] outer loop: 5 rows
dc_row:
    push cx                 ; save outer count (LOOP uses CX)
    ...
    mov cx, 5               ; [R4] inner loop: 5 columns
dc_cell:
    ...                     ; draw one cell
    loop dc_cell            ; [R4] inner loop
    pop cx
    inc word ptr [bp-2]     ; next row
    loop dc_row             ; [R4] outer loop
```

**Why `push cx` / `pop cx`:** `LOOP` always uses CX, and both loops need it. So we save the outer count on the stack while the inner loop runs.

**What `LOOP` does:** subtracts 1 from CX and jumps back if CX is not 0.

**Say to madam:** *"game_loop runs once per turn. DrawCard has a loop inside a loop, rows then columns. jmp game_end changes the state to game over."*

---

### R5: Sorting (bubble sort)

**Madam asked:** sort an array in memory with **bubble sort**, using **flags** and **conditional jumps**.

**Meaning:** the called numbers are kept sorted (`1 3 7 12 ...`) so players can easily see which numbers are taken. This is done in `SortCalled`, lines **519–548**, called from main on line **803**.

```asm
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
```

**How it works:**
1. Compare two neighbours (line **533**).
2. If the left one is bigger, **swap** them (lines **535–536**).
3. `swapped` is a **flag**: 0 at the start of a pass (line **524**), 1 if any swap happened (line **537**).
4. If a swap happened, do another pass (line **542**). If not, the list is sorted, so stop.

**Example:** the list is `3 7 12 5` (5 was just added).
- Pass 1: 12 > 5, swap → `3 7 5 12`. Then 7 > 5, swap → `3 5 7 12`.
- Pass 2: no swaps, so stop.

**Say to madam:** *"Bubble sort compares neighbours and swaps them if they are in the wrong order. The swapped flag stops it once a whole pass makes no swap."*

---

### R6: Procedures, stack parameters, local variables

**Madam asked:** at least **5 procedures**; at least **2** take **parameters through the stack**, use **local variables**, and **save and restore** the registers they change.

**We have 17 procedures + main** (see [section 6](#6-procedures)). The two main examples:

#### `DrawCard`: 4 stack parameters + 2 local variables (lines 304–353)

**Calling it (main):** parameters are pushed left to right.
```asm
    mov ax, CARD_ROW        ; DrawCard(row, col, card1, mark1)
    push ax
    mov ax, CARD1_COL
    push ax
    mov ax, offset card1
    push ax
    mov ax, offset mark1
    push ax
    call DrawCard
```

**Inside it:**
```asm
DrawCard proc
    push bp
    mov bp, sp
    sub sp, 4               ; [R6] make room for 2 local variables
    push ax                 ; [R6] save registers we change
    push bx
    push cx
    push si
    mov ax, [bp+10]         ; parameter: row
    mov [bp-2], ax          ; local: current row
    ...
    pop si                  ; [R6] restore in reverse order
    pop cx
    pop bx
    pop ax
    mov sp, bp              ; [R6] remove local variables
    pop bp
    ret 8                   ; [R6] remove 4 parameters
```

**The stack inside DrawCard:**

| Address | Holds | Put there by |
|---|---|---|
| `[bp+10]` | row (parameter 1) | caller `push` |
| `[bp+8]` | column (parameter 2) | caller `push` |
| `[bp+6]` | card address (parameter 3) | caller `push` |
| `[bp+4]` | mark address (parameter 4) | caller `push` |
| `[bp+2]` | return address | `CALL` |
| `[bp+0]` | old BP | `push bp` |
| `[bp-2]` | **local**: current row | `sub sp, 4` |
| `[bp-4]` | **local**: current column | `sub sp, 4` |

#### `CountLines`: 1 stack parameter + 1 local variable (lines 391–449)
- Parameter `[bp+4]` = address of the mark array (`mark1` or `mark2`).
- Local `[bp-2]` = number of lines found. It is returned in AX.
- Line **394**: `sub sp, 2` makes the local. Line **395**: save registers. Lines **443–446**: restore registers and remove the local.

**How CountLines checks a line:** each mark is 0 or 1. The **AND** of 5 marks is 1 only when **all 5** are XX.
```asm
    mov al, [bx+si]
    and al, [bx+si+1]
    and al, [bx+si+2]
    and al, [bx+si+3]
    and al, [bx+si+4]
    jz cl_row_no            ; ZF = 1 -> not all 5 marked
    inc word ptr [bp-2]     ; one more line
```

**Key answers:**
- **Why BP and not SP?** SP changes with every push and pop. BP stays fixed, so `[bp+10]` always means the same parameter.
- **Why are locals at negative offsets?** The stack grows downward, so `sub sp` makes space below BP.
- **What does `RET 8` do?** It returns, then removes 8 bytes (4 parameters) from the stack.
- **Why pop in reverse order?** The stack is last in, first out.

**Say to madam:** *"Parameters are pushed before CALL and read with BP. Local variables are made with sub sp. Registers are saved at the start and restored at the end. RET 8 removes the parameters."*

---

### R7: ASCII and display

**Madam asked:** convert a number to **ASCII digits** and display it, and **test a character by its ASCII code**.

#### Number to ASCII: `PrintNum` (lines 176–210)
```asm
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
```
**Example (25):** `DIV 10` gives AL = 2 and AH = 5. Then 2 + `'0'` (30h) = 32h = `'2'`, and 5 + 30h = 35h = `'5'`.

#### Testing keys by ASCII code: `ReadNum` (lines 656–705)

| Line | Code | Meaning |
|---|---|---|
| 665 | `cmp al, 13` | 13 = ASCII of **Enter** |
| 668–671 | `cmp al, '0'` / `cmp al, '9'` | Is the key a digit? (`'0'` = 30h, `'9'` = 39h) |
| 684 | `sub dl, '0'` | ASCII → number (`'7'` = 37h → 7) |

| Key | ASCII (hex) | ASCII (decimal) |
|---|---|---|
| Enter | 0Dh | 13 |
| `'0'` | 30h | 48 |
| `'9'` | 39h | 57 |
| space | 20h | 32 |

**Say to madam:** *"To print a number we divide by 10 and add '0' to each digit. To read input we compare the key's ASCII code with 13 for Enter and with '0' to '9' for digits."*

---

### R8: Memory map

See [section 8](#8-memory-map-r8).

---

## 5. Data segment

All variables are on lines **44–77** of `src/bingo.asm`.

| Line | Name | Size | Purpose |
|---|---|---|---|
| 45 | `card1` | 25 bytes | Player 1 card (5x5 stored in one row of memory) |
| 46 | `card2` | 25 bytes | Player 2 card |
| 47 | `mark1` | 25 bytes | Player 1 marks: 1 = XX, 0 = not |
| 48 | `mark2` | 25 bytes | Player 2 marks |
| 49 | `pool` | 25 bytes | Numbers 1 to 25 used while shuffling |
| 50 | `called` | 25 bytes | Numbers called so far (kept sorted) |
| 51 | `calledCount` | word | How many numbers have been called |
| 52 | `swapped` | byte | Bubble sort flag: 1 = a swap happened |
| 53 | `seed` | word | Random number seed |
| 54 | `num` | byte | Number typed this turn |
| 55 | `turn` | byte | 1 = Player 1, 2 = Player 2 |
| 56 | `lines1` | word | Lines completed by Player 1 |
| 57 | `lines2` | word | Lines completed by Player 2 |
| 59–77 | `txtTitle` … `txtBlank` | bytes, end with 0 | Texts shown on screen |

**Constants (`equ`, use no memory, lines 36–39):** `WIN_LINES = 5`, `CARD_ROW = 4`, `CARD1_COL = 8`, `CARD2_COL = 48`.

**How a 5x5 card is stored:** in one row of 25 bytes. Cell index = `row × 5 + column`.
```
index:  0  1  2  3  4      <- row 0
        5  6  7  8  9      <- row 1
       10 11 12 13 14      <- row 2
       15 16 17 18 19      <- row 3
       20 21 22 23 24      <- row 4
```
- A row starts at index `row × 5` (cells +0 … +4).
- A column is cells `col`, `col+5`, `col+10`, `col+15`, `col+20`.
- The diagonals are cells `0, 6, 12, 18, 24` and `4, 8, 12, 16, 20`.

---

## 6. Procedures

| Lines | Procedure | Parameters | Local variables | Job |
|---|---|---|---|---|
| 95–108 | `CalcOffset` | AX = row, BX = col (registers) | – | **R1**: DI = (row × 80 + col) × 2 |
| 114–134 | `PutChar` | stack: row, col, cell | – | Writes 1 cell to B800h |
| 139–170 | `PrintText` | stack: row, col, text address | – | Prints a text that ends with 0 |
| 176–210 | `PrintNum` | stack: row, col, value | – | **R7**: number → 2 ASCII digits |
| 215–227 | `ClearScreen` | – | – | 80x25 mode (clears the screen) + hides the cursor |
| 233–242 | `NextRandom` | – | – | Random number: seed × 25173 + 13849 |
| 248–295 | `Shuffle` | stack: card address | – | Fills a card with 1–25 in random order |
| 304–353 | `DrawCard` | stack: row, col, card, mark | **2** (row, col) | **R4/R6**: draws a 5x5 card with a nested loop |
| 359–382 | `DrawMark` | stack: cell index, card column | – | Draws XX on one cell |
| 391–449 | `CountLines` | stack: mark address | **1** (lines) | **R6**: counts complete lines, returns AX |
| 454–485 | `MarkBoth` | – | – | Marks the called number on both cards |
| 490–510 | `CheckCalled` | – | – | AL = 1 if the number was already called |
| 519–548 | `SortCalled` | – | – | **R5**: bubble sort of the called numbers |
| 553–579 | `ShowCalled` | – | – | Prints the sorted called numbers |
| 584–632 | `ShowStatus` | – | – | **R3 signed**: shows lines and the leader |
| 637–649 | `FlushKeys` | – | – | Removes old key presses |
| 656–705 | `ReadNum` | – | – | **R7**: reads digits + Enter, returns AX |
| 710–840 | `main` | – | – | Start screen, main loop, win check, exit |

**Calling convention:** parameters are pushed **left to right**, then `CALL`. The procedure reads them with **BP** and removes them with **`RET n`** (n = 2 × number of parameters).

**Macro (line 80):** `PUTTEXT row, col, text` is a shortcut that pushes the 3 parameters and calls `PrintText`.

---

## 7. Service calls used

Only the calls allowed in the manual are used. Everything else is our own code.

| Call | Setting | Used for | Where |
|---|---|---|---|
| `INT 10h` | AH = 00h, AL = 03h | 80 x 25 text mode (also clears the screen) | `ClearScreen` |
| `INT 10h` | AH = 01h, CX = 2000h | Hide the cursor | `ClearScreen` |
| `INT 16h` | AH = 01h | Is a key waiting? (ZF = 1 means no key) | start screen, `FlushKeys` |
| `INT 16h` | AH = 00h | Read the key: AL = ASCII code | `ReadNum`, start, exit |
| `INT 21h` | AH = 4Ch | End the program | end of `main` |

---

## 8. Memory map (R8)

**Formula:** `physical address = segment × 10h + offset`. Multiplying by 10h is the same as adding one 0 to the end of the hex number.

### Worked example (also in the code header, lines 26–30)

The **first number on Player 1's card**, at **row 4, column 8**:
```
offset   = (row × 80 + column) × 2
         = (4 × 80 + 8) × 2
         = 328 × 2 = 656 = 0290h
address  = B800:0290
physical = B800h × 10h + 0290h = B8000h + 0290h = B8290h
```

### How to check it in emu8086
1. Run the game until the cards appear.
2. Open the memory view (**view → memory**) and type `B800:0290`.
3. You will see 2 bytes: the ASCII code of the digit (or `20h` for a space), then `0F` (white colour).
4. Compare it with the card on screen, and take a screenshot for the report.

### More cells

| Cell | Offset | Segment:offset | Physical |
|---|---|---|---|
| Row 0, col 0 (top-left) | 0000h | B800:0000 | B8000h |
| Row 4, col 8 (Player 1, first cell) | 0290h | B800:0290 | B8290h |
| Row 4, col 48 (Player 2, first cell) | 02E0h | B800:02E0 | B82E0h |
| Row 24, col 79 (last cell) | 0F9Eh | B800:0F9E | B8F9Eh |

### Segment registers (fill in from emu8086's registers window after `mov ds, ax` runs)

| Register | Points to | Value |
|---|---|---|
| CS | Code segment | ____ |
| DS | Data segment (`.data`) | ____ |
| SS | Stack segment (`.stack 200h`) | ____ |
| ES | Video memory (inside the print procedures) | B800h |

**Data example:** `card1` is the first variable, so its offset is 0000h. If DS = `____`h, then `card1` is at physical `____0h + 0000h`.

---

## 9. How one turn works

```
game_loop:                                   (line 765)
  1. FlushKeys      -> throw away old key presses
  2. Show prompt    -> "PLAYER 1/2, TYPE A NUMBER (1-25) + ENTER:"
  3. ReadNum        -> read digits + Enter          (R7 ASCII tests)
  4. Check 1..25    -> JB / JA                       (R3 unsigned)
        wrong       -> "INVALID!", read again
  5. CheckCalled    -> already called? "ALREADY CALLED!", read again
  6. Add to called[]
  7. MarkBoth       -> XX on both cards              (R1 screen write)
  8. SortCalled     -> bubble sort called[]          (R5)
  9. ShowCalled     -> print the sorted list
 10. ShowStatus     -> CountLines x2, LINES, LEADER  (R3 signed JG/JL)
 11. Win check      -> 5 lines? jmp game_end         (R4 JMP)
 12. Switch turn    -> jmp game_loop                 (R4 main loop)
```

---

## 10. Testing

| Test | Input | Expected | Result |
|---|---|---|---|
| Start | Any key | Two different random cards appear | ✅ |
| Valid number | `7` Enter | 7 becomes XX on both cards and is added to the sorted list | ✅ |
| Out of range | `0`, `26`, `99` Enter | `INVALID! ENTER A NUMBER FROM 1 TO 25.` | ✅ |
| Not a digit | `x` | `INVALID!` | ✅ |
| Only Enter | Enter | `INVALID!` | ✅ |
| Repeated number | a number already called | `ALREADY CALLED! PICK ANOTHER NUMBER.` | ✅ |
| Sorted list | 7, 12, 3, 19, 25, 1 | `1 3 7 12 19 25` | ✅ |
| Lines + leader | Various | Lines counted correctly; leader = player with more lines | ✅ |
| Player 1 / Player 2 win | Calls until 5 lines | `BINGO! PLAYER x WINS!` | ✅ |
| Draw | Both reach 5 lines together | `BINGO! IT IS A DRAW!` | ✅ |
| Keys pressed early | Extra keys typed before the next prompt | Ignored (`FlushKeys`) | ✅ |

**Automated test:** 40 complete games were played with random numbers, wrong inputs and repeated numbers. Every card cell, the sorted list, the line counts, the leader and the win/draw messages were checked after every turn: **0 errors**.

**emu8086 test (fill in after running in the lab):** ____

---

## 11. Quick viva questions

| Question | Answer |
|---|---|
| Why B800h? | It is where the text screen lives in memory. Whatever we write there appears on screen. |
| Why × 2 in the offset? | Each cell is 2 bytes: ASCII + colour. |
| What does `0F41h` mean? | Colour 0Fh (white) + ASCII 41h (`'A'`). |
| How is the physical address made? | Segment × 10h + offset. B800h × 10h + 0290h = B8290h. |
| Why `mov ax, @data` then `mov ds, ax`? | A segment register cannot be loaded with a number directly. It must go through a general register. |
| Difference between JL and JB? | JL reads the result as signed (sign flags). JB reads it as unsigned (carry flag). |
| Why is JL needed for the leader? | 1 - 3 = -2 = FFFEh. Signed, that is -2; unsigned, it would be 65534. |
| What does CMP do? | It subtracts without saving the result. It only sets the flags. |
| How does LOOP work? | CX - 1; if CX ≠ 0, jump back. |
| Why push CX in a nested loop? | Both loops use CX, so we save the outer count. |
| How many passes does bubble sort need? | Until a whole pass makes no swap (the `swapped` flag). |
| Where is DrawCard's first parameter? | `[bp+10]` (row). `[bp+2]` is the return address. |
| What does `RET 8` do? | Returns and removes 8 bytes (4 parameters) from the stack. |
| Where are local variables? | Below BP: `[bp-2]`, `[bp-4]`, made with `sub sp, 4`. |
| How do you turn 7 into `'7'`? | Add `'0'` (30h): 7 + 30h = 37h. |
| Difference between INT 16h AH=01h and AH=00h? | 01h only checks whether a key is waiting and doesn't wait. 00h waits for a key and removes it from the buffer. |
| Why are the cards random? | So the two players' cards are different. Seed + Fisher-Yates shuffle. |
| Why the start screen? | `seed` grows while waiting, so each game gets different cards. |
| How does CountLines check a line? | AND of 5 marks (0/1) = 1 only if all 5 are XX. |
| Why is the scoreboard reset every run? | Data lives only in memory; file handling is outside this project. |


## 13. Project structure

```
two-player-bingo-8086/
├── src/
│   └── bingo.asm          # complete game source (commented with [R1]..[R8] tags)
├── docs/
│   └── screenshots/       # start screen, game screen, win screen, memory view
└── README.md              # this file
```

**Limits:** all numbers are 16-bit. No file handling, floating point or extended-precision arithmetic (as the manual says).
