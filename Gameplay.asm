; Member 1: main program, input and graphics


        cpu     386
        bits    16
        org     100h

SCREEN_WIDTH        equ 320
SCREEN_HEIGHT        equ 200
TILE_SIZE        equ 16
LEVEL_WIDTH        equ 60
LEVEL_HEIGHT        equ 12
MAX_CAMERA_POSITION_X     equ (LEVEL_WIDTH*TILE_SIZE-SCREEN_WIDTH)
MAX_MARIO_POSITION_X  equ (LEVEL_WIDTH*TILE_SIZE-TILE_SIZE)
FRAMES_PER_SECOND         equ 30
TIMER_DIVISOR   equ 39772
SPRITE_COUNT        equ 26
PALETTE_COUNT        equ 18

KEY_ESCAPE   equ 01h
KEY_T     equ 14h
KEY_P     equ 19h
KEY_ENTER equ 1Ch
KEY_SHIFT equ 2Ah
KEY_SPACE equ 39h
KEY_UP    equ 48h
KEY_LEFT  equ 4Bh
KEY_RIGHT equ 4Dh
KEY_DOWN  equ 50h

PLAYER_ACCELERATION     equ 0020h
PLAYER_BRAKING   equ 0040h
PLAYER_FRICTION    equ 0010h
MAX_WALK_SPEED equ 0180h
MAX_RUN_SPEED  equ 0280h
GRAVITY    equ 0040h
PLAYER_JUMP_SPEED   equ 0F980h
MAX_FALL_SPEED equ 0400h
ENEMY_STOMP_SPEED  equ 0FD00h
SHELL_STOMP_SPEED equ 0FC00h
PLAYER_DEATH_JUMP_SPEED  equ 0FB00h
GOOMBA_SPEED equ 0080h
KOOPA_SPEED  equ 00C0h
SHELL_SPEED  equ 0300h
MUSHROOM_SPEED   equ 0100h
INVULNERABLE_FRAMES     equ 60
PLAYER_DEATH_FRAMES equ 45
LIFE_LOST_FRAMES equ 60

STATE_TITLE equ 0
STATE_PLAYING  equ 1
STATE_PAUSED equ 2
STATE_DYING equ 3
STATE_LIFE_LOST  equ 4
STATE_WINNING   equ 5
STATE_LEVEL_COMPLETE  equ 6
STATE_GAME_OVER  equ 7
STATE_EXIT  equ 8

ENEMY_TYPE_OFFSET  equ 0
ENEMY_STATE_OFFSET equ 1
ENEMY_POSITION_X_OFFSET     equ 2
ENEMY_POSITION_Y_OFFSET     equ 4
ENEMY_VELOCITY_Y_OFFSET    equ 6
ENEMY_DIRECTION_OFFSET   equ 8
ENEMY_POSITION_X_FRACTION_OFFSET    equ 9
ENEMY_TIMER_OFFSET equ 10
ENEMY_POSITION_Y_FRACTION_OFFSET    equ 12
ENEMY_RECORD_SIZE   equ 16
ENEMY_RECORD_COUNT    equ 16
DYNAMIC_ENEMY_COUNT  equ 8

ENEMY_TYPE_GOOMBA equ 1
ENEMY_TYPE_KOOPA  equ 2
ENEMY_TYPE_MUSHROOM   equ 3
ENEMY_TYPE_POP    equ 4

ENEMY_STATE_WAITING  equ 0
ENEMY_STATE_WALKING  equ 1
ENEMY_STATE_FLATTENED  equ 2
ENEMY_STATE_SHELL equ 3
ENEMY_STATE_SLIDING equ 4

%macro IF_KEY_PRESSED 2
        cmp     byte [keyboardKeyPress+%1],0
        je      near %%no
        mov     byte [keyboardKeyPress+%1],0
        jmp     %2
%%no:
%endmacro

%macro DRAW_FILLED_RECTANGLE 5
        push    %1
        push    %2
        push    %3
        push    %4
        push    %5
        call    DrawRectangle
%endmacro
%macro DRAW_TEXT 5
        push    %1
        push    %2
        push    %3
        push    %4
        push    %5
        call    DrawText
%endmacro
%macro DRAW_NUMBER 7
        push    %1
        push    %2
        push    %3
        push    %4
        push    %5
        push    %6
        push    %7
        call    DrawNumber
%endmacro
%macro DRAW_BOX 6
        push    %1
        push    %2
        push    %3
        push    %4
        push    %5
        push    %6
        call    DrawBox
%endmacro

start:
        cld
        mov     ah,4Ah
        mov     bx,1000h
        int     21h
        jc      near memoryAllocationFailed
        mov     ah,48h
        mov     bx,0FA0h
        int     21h
        jc      near memoryAllocationFailed
        mov     [frameBufferSegment],ax
        call    InitializeGame
        mov     ax,0013h
        int     10h
        call    SetGamePalette
        call    InstallInterrupts
        call    DisplayTitleScreen
mainGameLoop:
        call    WaitForFrame
        mov     bl,[gameState]
        xor     bh,bh
        shl     bx,1
        call    word [gameStateProcedureTable+bx]
        cmp     byte [gameState],STATE_EXIT
        jne     near mainGameLoop
        jmp     ExitGame

memoryAllocationFailed:
        mov     dx,textMemoryError
        mov     ah,9
        int     21h
        mov     ax,4C01h
        int     21h

ExitGame:
        cli
        mov     al,36h
        out     43h,al
        xor     al,al
        out     40h,al
        out     40h,al
        push    ds
        lds     dx,[originalTimerInterruptVector]
        mov     ax,2508h
        int     21h
        pop     ds
        push    ds
        lds     dx,[originalKeyboardInterruptVector]
        mov     ax,2509h
        int     21h
        pop     ds
        sti
        mov     ax,0003h
        int     10h
        mov     ax,4C00h
        int     21h

InitializeGame:
        pusha
        push    es
        mov     si,gameSpriteData
        mov     cx,SPRITE_COUNT*256
.s:     lodsb
        mov     di,spriteCharacterMap
        push    cx
        mov     cx,PALETTE_COUNT
        repne   scasb
        mov     al,PALETTE_COUNT-1
        sub     al,cl
        pop     cx
        mov     [si-1],al
        loop    .s
        mov     si,originalLevelMap
        mov     cx,LEVEL_WIDTH*LEVEL_HEIGHT
.m:     lodsb
        mov     di,levelCharacterMap
        push    cx
        mov     cx,16
        repne   scasb
        mov     al,15
        sub     al,cl
        pop     cx
        mov     [si-1],al
        loop    .m
        mov     ax,1130h
        mov     bh,3
        int     10h
        push    ds
        push    es
        pop     ds
        mov     si,bp
        push    cs
        pop     es
        mov     di,characterFontBuffer
        mov     cx,512
        rep     movsw
        pop     ds
        pop     es
        popa
        ret

SetGamePalette:
        pusha
        mov     ax,1012h
        xor     bx,bx
        mov     cx,PALETTE_COUNT
        mov     dx,gamePalette
        int     10h
        popa
        ret

InstallInterrupts:
        pusha
        push    es
        mov     ax,3509h
        int     21h
        mov     [originalKeyboardInterruptVector],bx
        mov     [originalKeyboardInterruptVector+2],es
        mov     ax,3508h
        int     21h
        mov     [originalTimerInterruptVector],bx
        mov     [originalTimerInterruptVector+2],es
        pop     es
        mov     ax,2509h
        mov     dx,KeyboardHandler
        int     21h
        mov     ax,2508h
        mov     dx,TimerHandler
        int     21h
        cli
        mov     al,36h
        out     43h,al
        mov     ax,TIMER_DIVISOR
        out     40h,al
        mov     al,ah
        out     40h,al
        sti
        popa
        ret

KeyboardHandler:
        push    ax
        push    bx
        push    ds
        push    cs
        pop     ds
        in      al,60h
        cmp     al,0E0h
        jne     near .not_e0
        mov     byte [extendedKeyboardKeyFlag],1
        jmp     .eoi
.not_e0:
        cmp     byte [extendedKeyboardKeyFlag],0
        je      near .proc
        mov     byte [extendedKeyboardKeyFlag],0
        mov     ah,al
        and     ah,7Fh
        cmp     ah,2Ah
        je      near .eoi
        cmp     ah,36h
        je      near .eoi
.proc:  mov     bl,al
        and     bl,7Fh
        xor     bh,bh
        test    al,80h
        jnz     near .rel
        cmp     byte [keyboardKeyState+bx],0
        jne     near .held
        mov     byte [keyboardKeyPress+bx],1
.held:  mov     byte [keyboardKeyState+bx],1
        jmp     .eoi
.rel:   mov     byte [keyboardKeyState+bx],0
.eoi:   mov     al,20h
        out     20h,al
        pop     ds
        pop     bx
        pop     ax
        iret

TimerHandler:
        push    ax
        push    ds
        push    cs
        pop     ds
        inc     word [timerTickCount]
        add     word [timerTickAccumulator],TIMER_DIVISOR
        jc      near .chain
        mov     al,20h
        out     20h,al
        pop     ds
        pop     ax
        iret
.chain: pop     ds
        pop     ax
        jmp     far [cs:originalTimerInterruptVector]

WaitForFrame:
        push    ax
        mov     ax,[previousTimerTick]
.w:     hlt
        cmp     ax,[timerTickCount]
        je      near .w
        mov     ax,[timerTickCount]
        mov     [previousTimerTick],ax
        pop     ax
        ret