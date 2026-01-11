.386
.model flat, stdcall
option casemap:none

INCLUDE \masm32\include\windows.inc
INCLUDE \masm32\include\user32.inc
INCLUDE \masm32\include\kernel32.inc
INCLUDE \masm32\include\gdi32.inc
INCLUDE \masm32\include\masm32.inc

INCLUDELIB \masm32\lib\user32.lib
INCLUDELIB \masm32\lib\kernel32.lib
INCLUDELIB \masm32\lib\gdi32.lib
INCLUDELIB \masm32\lib\masm32.lib

; ==========================================================
;                        DATA SECTION
; ==========================================================
.data
    ; Board Representation: 0=Empty
    ; White: 1=P, 2=N, 3=B, 4=R, 5=Q, 6=K
    ; Black: 7=P, 8=N, 9=B, 10=R, 11=Q, 12=K
    chessBoard  BYTE 10, 8, 9,11,12, 9, 8,10    ; Row 0 (Black Pieces)
                BYTE  7, 7, 7, 7, 7, 7, 7, 7    ; Row 1 (Black Pawns)
                BYTE  0, 0, 0, 0, 0, 0, 0, 0
                BYTE  0, 0, 0, 0, 0, 0, 0, 0
                BYTE  0, 0, 0, 0, 0, 0, 0, 0
                BYTE  0, 0, 0, 0, 0, 0, 0, 0
                BYTE  1, 1, 1, 1, 1, 1, 1, 1    ; Row 6 (White Pawns)
                BYTE  4, 2, 3, 5, 6, 3, 2, 4    ; Row 7 (White Pieces)

    ; Piece Values for Scoring
    pieceValues DWORD 0, 1, 3, 3, 5, 9, 0    ; White (Index 0-6)
                DWORD 1, 3, 3, 5, 9, 0       ; Black (Index 7-12, mapped later)

    ; Unicode Glyphs (Hex)
    glyphTable  WORD 0000h
                WORD 2659h, 2658h, 2657h, 2656h, 2655h, 2654h ; White
                WORD 265Fh, 265Eh, 265Dh, 265Ch, 265Bh, 265Ah ; Black

    ; Config
    SQUARE_SIZE EQU 75
    OFFSET_XY   EQU 20
    WIN_WIDTH   EQU (SQUARE_SIZE * 8) + (OFFSET_XY * 2) + 16
    WIN_HEIGHT  EQU (SQUARE_SIZE * 8) + (OFFSET_XY * 2) + 50

    className   BYTE "ChessFullClass", 0
    appName     BYTE "Assembly Chess Engine", 0
    fontName    BYTE "MS UI Gothic", 0 
    
    ; Messages
    szCheck     BYTE " - CHECK!", 0
    szScoreFmt  BYTE "White: %d  |  Black: %d  %s", 0
    szInvalid   BYTE "Illegal Move: King is in check!", 0
    szTitle     BYTE "Chess", 0

    ; State
    currentTurn DWORD 0  ; 0=White, 1=Black
    selectedRow DWORD -1
    selectedCol DWORD -1
    
    whiteScore  DWORD 0
    blackScore  DWORD 0
    
    titleBuffer BYTE 128 dup(0)

    ; Move Temps
    srcR DWORD ?
    srcC DWORD ?
    dstR DWORD ?
    dstC DWORD ?
    
.data?
    hInstance   DWORD ?
    hWnd        DWORD ?
    hFont       DWORD ?

.code

; ==========================================================
;                     UTILITIES
; ==========================================================

GetPiece PROC rPos:DWORD, cPos:DWORD
    mov eax, rPos
    shl eax, 3      ; r * 8
    add eax, cPos
    movzx eax, byte ptr [chessBoard + eax]
    ret
GetPiece ENDP

SetPiece PROC rPos:DWORD, cPos:DWORD, pVal:DWORD
    mov eax, rPos
    shl eax, 3
    add eax, cPos
    mov edx, pVal
    mov byte ptr [chessBoard + eax], dl
    ret
SetPiece ENDP

AbsVal PROC val:DWORD
    mov eax, val
    cdq
    xor eax, edx
    sub eax, edx
    ret
AbsVal ENDP

; ==========================================================
;                     LOGIC CORE
; ==========================================================

IsPathClear PROC r1:DWORD, c1:DWORD, r2:DWORD, c2:DWORD
    LOCAL dr:DWORD, dc:DWORD
    LOCAL currR:DWORD, currC:DWORD
    
    ; Calculate Delta
    mov eax, r2
    sub eax, r1
    mov dr, eax
    
    mov eax, c2
    sub eax, c1
    mov dc, eax
    
    ; Normalize DR to -1, 0, 1
    cmp dr, 0
    je r_zero
    jg r_pos
    mov dr, -1
    jmp check_dc
r_pos: mov dr, 1
    jmp check_dc
r_zero: mov dr, 0

check_dc:
    cmp dc, 0
    je c_zero
    jg c_pos
    mov dc, -1
    jmp init_steps
c_pos: mov dc, 1
    jmp init_steps
c_zero: mov dc, 0

init_steps:
    mov eax, r1
    add eax, dr
    mov currR, eax
    
    mov eax, c1
    add eax, dc
    mov currC, eax
    
loop_check:
    mov eax, currR
    cmp eax, r2
    jne do_check
    mov eax, currC
    cmp eax, c2
    je path_ok
    
do_check:
    INVOKE GetPiece, currR, currC
    cmp eax, 0
    jne path_blocked
    
    mov eax, currR
    add eax, dr
    mov currR, eax
    
    mov eax, currC
    add eax, dc
    mov currC, eax
    jmp loop_check

path_blocked:
    xor eax, eax
    ret
path_ok:
    mov eax, 1
    ret
IsPathClear ENDP

ValidateMove PROC r1:DWORD, c1:DWORD, r2:DWORD, c2:DWORD
    LOCAL pVal:DWORD, pType:DWORD ; RENAMED 'type' to 'pType'
    LOCAL diffR:DWORD, absR:DWORD, absC:DWORD
    
    INVOKE GetPiece, r1, c1
    mov pVal, eax
    
    INVOKE GetPiece, r2, c2
    cmp eax, 0
    je check_geo
    
    ; Check Collision
    mov edx, pVal
    cmp edx, 6
    jle p_is_white
    ; pVal is Black
    cmp eax, 7
    jge invalid ; FIXED: 'ge' -> 'jge'
    jmp check_geo
p_is_white:
    cmp eax, 6
    jle invalid ; FIXED: 'le' -> 'jle'

check_geo:
    mov eax, r1
    sub eax, r2
    INVOKE AbsVal, eax
    mov absR, eax
    
    mov eax, c1
    sub eax, c2
    INVOKE AbsVal, eax
    mov absC, eax
    
    ; Determine Type
    mov eax, pVal
    cmp eax, 7
    jl is_white_type
    sub eax, 6
is_white_type:
    mov pType, eax ; 1-6
    
    cmp pType, 1
    je check_pawn
    cmp pType, 2
    je check_knight
    cmp pType, 3
    je check_bishop
    cmp pType, 4
    je check_rook
    cmp pType, 5
    je check_queen
    cmp pType, 6
    je check_king
    jmp invalid

check_pawn:
    mov eax, pVal
    cmp eax, 6
    jle pawn_white
    ; Black Pawn
    mov eax, r2
    sub eax, r1
    mov diffR, eax
    jmp pawn_logic
pawn_white:
    ; White Pawn
    mov eax, r1
    sub eax, r2
    mov diffR, eax
    
pawn_logic:
    mov eax, absC
    cmp eax, 0
    je pawn_forward
    cmp eax, 1
    je pawn_capture
    jmp invalid
    
pawn_forward:
    INVOKE GetPiece, r2, c2
    cmp eax, 0
    jne invalid
    
    cmp diffR, 1
    je valid
    cmp diffR, 2
    jne invalid
    
    mov eax, pVal
    cmp eax, 6
    jle w_start
    cmp r1, 1
    jne invalid
    INVOKE GetPiece, 2, c1
    cmp eax, 0
    jne invalid
    jmp valid
w_start:
    cmp r1, 6
    jne invalid
    INVOKE GetPiece, 5, c1
    cmp eax, 0
    jne invalid
    jmp valid

pawn_capture:
    cmp diffR, 1
    jne invalid
    INVOKE GetPiece, r2, c2
    cmp eax, 0
    je invalid
    jmp valid

check_knight:
    mov eax, absR
    add eax, absC
    cmp eax, 3
    jne invalid
    mov eax, absR
    cmp eax, 0
    je invalid
    mov eax, absC
    cmp eax, 0
    je invalid
    jmp valid

check_rook:
    mov eax, absR
    cmp eax, 0
    je r_ok
    mov eax, absC
    cmp eax, 0
    je r_ok
    jmp invalid
r_ok:
    INVOKE IsPathClear, r1, c1, r2, c2
    cmp eax, 0
    je invalid
    jmp valid

check_bishop:
    mov eax, absR
    cmp eax, absC
    jne invalid
    INVOKE IsPathClear, r1, c1, r2, c2
    cmp eax, 0
    je invalid
    jmp valid

check_queen:
    mov eax, absR
    cmp eax, absC
    je q_diag
    mov eax, absR
    cmp eax, 0
    je q_str
    mov eax, absC
    cmp eax, 0
    je q_str
    jmp invalid
q_diag:
    INVOKE IsPathClear, r1, c1, r2, c2
    cmp eax, 0
    je invalid
    jmp valid
q_str:
    INVOKE IsPathClear, r1, c1, r2, c2
    cmp eax, 0
    je invalid
    jmp valid

check_king:
    cmp absR, 1
    jg invalid
    cmp absC, 1
    jg invalid
    jmp valid

valid:
    mov eax, 1
    ret
invalid:
    xor eax, eax
    ret
ValidateMove ENDP

; ==========================================================
;                CHECK / SAFETY LOGIC
; ==========================================================

IsKingInCheck PROC color:DWORD
    LOCAL kR:DWORD, kC:DWORD, rPos:DWORD, cPos:DWORD, kingVal:DWORD
    
    mov eax, color
    cmp eax, 0
    je find_w
    mov kingVal, 12
    jmp search_k
find_w:
    mov kingVal, 6

search_k:
    mov rPos, 0
loop_r:
    mov cPos, 0
loop_c:
    INVOKE GetPiece, rPos, cPos
    cmp eax, kingVal
    je found_king
    inc cPos
    cmp cPos, 8
    jl loop_c
    inc rPos
    cmp rPos, 8
    jl loop_r
    jmp not_found
    
found_king:
    mov eax, rPos
    mov kR, eax
    mov eax, cPos
    mov kC, eax
    
    mov rPos, 0
atk_r:
    mov cPos, 0
atk_c:
    INVOKE GetPiece, rPos, cPos
    cmp eax, 0
    je next_atk
    
    mov edx, color
    cmp edx, 0
    je check_black_atk
    cmp eax, 6
    jg next_atk
    jmp try_atk
check_black_atk:
    cmp eax, 7
    jl next_atk

try_atk:
    INVOKE ValidateMove, rPos, cPos, kR, kC
    cmp eax, 1
    je is_check
    
next_atk:
    inc cPos
    cmp cPos, 8
    jl atk_c
    inc rPos
    cmp rPos, 8
    jl atk_r
    
not_found:
    xor eax, eax
    ret
is_check:
    mov eax, 1
    ret
IsKingInCheck ENDP

UpdateScores PROC
    LOCAL rPos:DWORD, cPos:DWORD, pVal:DWORD, w:DWORD, b:DWORD
    
    mov w, 0
    mov b, 0
    mov rPos, 0
cnt_r:
    mov cPos, 0
cnt_c:
    INVOKE GetPiece, rPos, cPos
    cmp eax, 0
    je next_cnt
    
    mov pVal, eax
    cmp pVal, 7
    jl is_w
    
    ; Black Score
    cmp pVal, 7
    je add_b1
    cmp pVal, 11
    je add_b9
    cmp pVal, 10
    je add_b5
    cmp pVal, 12
    je next_cnt
    add b, 3
    jmp next_cnt
add_b1: add b, 1
    jmp next_cnt
add_b5: add b, 5
    jmp next_cnt
add_b9: add b, 9
    jmp next_cnt
    
is_w:
    ; White Score
    cmp pVal, 1
    je add_w1
    cmp pVal, 5
    je add_w9
    cmp pVal, 4
    je add_w5
    cmp pVal, 6
    je next_cnt
    add w, 3
    jmp next_cnt
add_w1: add w, 1
    jmp next_cnt
add_w5: add w, 5
    jmp next_cnt
add_w9: add w, 9
    
next_cnt:
    inc cPos
    cmp cPos, 8
    jl cnt_c
    inc rPos
    cmp rPos, 8
    jl cnt_r
    
    mov eax, w
    mov whiteScore, eax
    mov eax, b
    mov blackScore, eax
    ret
UpdateScores ENDP

; ==========================================================
;                     DRAWING & UI
; ==========================================================

DrawBoard PROC hDC:DWORD
    LOCAL rect:RECT, rPos:DWORD, cPos:DWORD
    LOCAL hBrushL:DWORD, hBrushD:DWORD
    LOCAL txt[4]:WORD
    
    INVOKE CreateSolidBrush, 0F0D9B5h
    mov hBrushL, eax
    INVOKE CreateSolidBrush, 0B58863h
    mov hBrushD, eax
    
    INVOKE SetBkMode, hDC, TRANSPARENT
    INVOKE SelectObject, hDC, hFont
    
    mov rPos, 0
d_row:
    mov cPos, 0
d_col:
    mov eax, cPos
    imul eax, SQUARE_SIZE
    add eax, OFFSET_XY
    mov rect.left, eax
    add eax, SQUARE_SIZE
    mov rect.right, eax
    
    mov eax, rPos
    imul eax, SQUARE_SIZE
    add eax, OFFSET_XY
    mov rect.top, eax
    add eax, SQUARE_SIZE
    mov rect.bottom, eax
    
    mov eax, rPos
    add eax, cPos
    test eax, 1
    jnz is_dark
    INVOKE FillRect, hDC, ADDR rect, hBrushL
    jmp chk_sel
is_dark:
    INVOKE FillRect, hDC, ADDR rect, hBrushD
    
chk_sel:
    mov eax, selectedRow
    cmp eax, rPos
    jne draw_p
    mov eax, selectedCol
    cmp eax, cPos
    jne draw_p
    
    INVOKE FrameRect, hDC, ADDR rect, GetStockObject(BLACK_BRUSH)
    
draw_p:
    INVOKE GetPiece, rPos, cPos
    cmp eax, 0
    je next_sq
    
    shl eax, 1
    mov bx, word ptr [glyphTable + eax]
    mov txt[0], bx
    mov txt[2], 0
    
    INVOKE SetTextColor, hDC, 000000h
    INVOKE DrawTextW, hDC, ADDR txt, 1, ADDR rect, DT_CENTER or DT_VCENTER or DT_SINGLELINE
    
next_sq:
    inc cPos
    cmp cPos, 8
    jl d_col
    inc rPos
    cmp rPos, 8
    jl d_row
    
    INVOKE DeleteObject, hBrushL
    INVOKE DeleteObject, hBrushD
    ret
DrawBoard ENDP

UpdateTitle PROC
    LOCAL checkMsg:DWORD
    
    INVOKE UpdateScores
    
    lea eax, szScoreFmt
    
    INVOKE IsKingInCheck, currentTurn
    cmp eax, 1
    je in_check
    lea ecx, szTitle
    mov byte ptr [ecx], 0
    jmp do_fmt
in_check:
    lea ecx, szCheck
    
do_fmt:
    INVOKE wsprintf, ADDR titleBuffer, ADDR szScoreFmt, whiteScore, blackScore, ecx
    INVOKE SetWindowText, hWnd, ADDR titleBuffer
    ret
UpdateTitle ENDP

; ==========================================================
;                     MAIN HANDLER
; ==========================================================

WndProc PROC hWin:DWORD, uMsg:DWORD, wPar:DWORD, lPar:DWORD
    LOCAL ps:PAINTSTRUCT, hDC:DWORD
    LOCAL clickX:DWORD, clickY:DWORD
    LOCAL savedP:DWORD, captureP:DWORD
    
    cmp uMsg, WM_DESTROY
    je do_close
    cmp uMsg, WM_PAINT
    je do_paint
    cmp uMsg, WM_LBUTTONDOWN
    je do_click
    
    INVOKE DefWindowProc, hWin, uMsg, wPar, lPar
    ret
    
do_close:
    INVOKE PostQuitMessage, 0
    xor eax, eax
    ret
    
do_paint:
    INVOKE BeginPaint, hWin, ADDR ps
    mov hDC, eax
    INVOKE DrawBoard, hDC
    INVOKE EndPaint, hWin, ADDR ps
    xor eax, eax
    ret
    
do_click:
    movzx eax, word ptr lPar
    sub eax, OFFSET_XY
    mov ecx, SQUARE_SIZE
    cdq
    idiv ecx
    mov clickX, eax
    
    movzx eax, word ptr lPar[2]
    sub eax, OFFSET_XY
    mov ecx, SQUARE_SIZE
    cdq
    idiv ecx
    mov clickY, eax
    
    cmp clickX, 0
    jl exit_click
    cmp clickX, 7
    jg exit_click
    cmp clickY, 0
    jl exit_click
    cmp clickY, 7
    jg exit_click
    
    mov eax, selectedRow
    cmp eax, -1
    jne try_move
    
    ; --- SELECTION PHASE ---
    INVOKE GetPiece, clickY, clickX
    cmp eax, 0
    je exit_click
    
    mov edx, currentTurn
    cmp edx, 0
    je turn_white
    cmp eax, 7
    jl exit_click
    jmp do_sel
turn_white:
    cmp eax, 7
    jge exit_click ; FIXED: 'ge' -> 'jge'
    
do_sel:
    mov eax, clickY
    mov selectedRow, eax
    mov eax, clickX
    mov selectedCol, eax
    INVOKE InvalidateRect, hWin, NULL, FALSE
    jmp exit_click
    
    ; --- MOVE PHASE ---
try_move:
    mov eax, selectedRow
    mov srcR, eax
    mov eax, selectedCol
    mov srcC, eax
    
    mov eax, clickY
    mov dstR, eax
    mov eax, clickX
    mov dstC, eax
    
    INVOKE ValidateMove, srcR, srcC, dstR, dstC
    cmp eax, 0
    je invalid_move_reset
    
    INVOKE GetPiece, srcR, srcC
    mov savedP, eax
    INVOKE GetPiece, dstR, dstC
    mov captureP, eax
    
    INVOKE SetPiece, dstR, dstC, savedP
    INVOKE SetPiece, srcR, srcC, 0
    
    INVOKE IsKingInCheck, currentTurn
    cmp eax, 1
    je illegal_move
    
    ; Pawn Promotion (Auto-Queen)
    cmp savedP, 1
    jne check_bp
    cmp dstR, 0
    jne finalize
    INVOKE SetPiece, dstR, dstC, 5
    jmp finalize
check_bp:
    cmp savedP, 7
    jne finalize
    cmp dstR, 7
    jne finalize
    INVOKE SetPiece, dstR, dstC, 11
    
finalize:
    xor currentTurn, 1
    mov selectedRow, -1
    mov selectedCol, -1
    INVOKE InvalidateRect, hWin, NULL, TRUE
    INVOKE UpdateTitle
    jmp exit_click
    
illegal_move:
    INVOKE SetPiece, srcR, srcC, savedP
    INVOKE SetPiece, dstR, dstC, captureP
    INVOKE MessageBox, hWin, ADDR szInvalid, ADDR szTitle, MB_OK or MB_ICONWARNING
    
invalid_move_reset:
    mov selectedRow, -1
    mov selectedCol, -1
    INVOKE InvalidateRect, hWin, NULL, TRUE
    
exit_click:
    xor eax, eax
    ret
WndProc ENDP

main PROC
    LOCAL wc:WNDCLASSEX, msg:MSG
    
    INVOKE GetModuleHandle, NULL
    mov hInstance, eax
    
    mov wc.cbSize, SIZEOF WNDCLASSEX
    mov wc.style, CS_HREDRAW or CS_VREDRAW
    mov wc.lpfnWndProc, OFFSET WndProc
    mov wc.cbClsExtra, 0
    mov wc.cbWndExtra, 0
    push hInstance
    pop wc.hInstance
    mov wc.hbrBackground, COLOR_WINDOW+1
    mov wc.lpszMenuName, NULL
    mov wc.lpszClassName, OFFSET className
    INVOKE LoadIcon, NULL, IDI_APPLICATION
    mov wc.hIcon, eax
    mov wc.hIconSm, eax
    INVOKE LoadCursor, NULL, IDC_ARROW
    mov wc.hCursor, eax
    INVOKE RegisterClassEx, ADDR wc
    
    INVOKE CreateWindowEx, 0, ADDR className, ADDR appName, \
           WS_OVERLAPPEDWINDOW or WS_VISIBLE, \
           CW_USEDEFAULT, CW_USEDEFAULT, WIN_WIDTH, WIN_HEIGHT, \
           NULL, NULL, hInstance, NULL
    mov hWnd, eax
    
    INVOKE CreateFont, 48, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE, \
           DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, \
           DEFAULT_QUALITY, DEFAULT_PITCH, ADDR fontName
    mov hFont, eax
    
    INVOKE UpdateTitle
    
msgLoop:
    INVOKE GetMessage, ADDR msg, NULL, 0, 0
    test eax, eax
    jz exitProg
    INVOKE TranslateMessage, ADDR msg
    INVOKE DispatchMessage, ADDR msg
    jmp msgLoop
    
exitProg:
    INVOKE ExitProcess, 0
main ENDP

END main