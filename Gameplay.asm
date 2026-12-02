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

DrawGameSprite:
        push    bp
        mov     bp,sp
        sub     sp,10
        pusha
        push    es
        mov     es,[frameBufferSegment]
        mov     ax,[bp+10]
        xor     cx,cx
        test    ax,ax
        jns     near .xp
        mov     cx,ax
        neg     cx
.xp:    mov     dx,SCREEN_WIDTH
        sub     dx,ax
        cmp     dx,16
        jle     near .ce
        mov     dx,16
.ce:    sub     dx,cx
        jle     near .done
        mov     [bp-2],cx
        mov     [bp-4],dx
        add     ax,cx
        mov     [bp-6],ax
        mov     ax,[bp+6]
        mov     [bp-8],ax
        mov     word [bp-10],16
        mov     bx,[bp+8]
.row:   test    bx,bx
        js      near .nextrow
        cmp     bx,SCREEN_HEIGHT
        jge     near .done
        mov     di,bx
        shl     di,6
        mov     ax,bx
        shl     ax,8
        add     di,ax
        add     di,[bp-6]
        mov     si,[bp-8]
        mov     cx,[bp-4]
        test    word [bp+4],1
        jnz     near .mir
        add     si,[bp-2]
        test    word [bp+4],2
        jz      near .trn
        rep     movsb
        jmp     .nextrow
.trn:   lodsb
        test    al,al
        jz      near .t1
        mov     [es:di],al
.t1:    inc     di
        loop    .trn
        jmp     .nextrow
.mir:   add     si,15
        sub     si,[bp-2]
.m1:    mov     al,[si]
        dec     si
        test    al,al
        jz      near .m2
        mov     [es:di],al
.m2:    inc     di
        loop    .m1
.nextrow:
        add     word [bp-8],16
        inc     bx
        dec     word [bp-10]
        jnz     near .row
.done:  pop     es
        popa
        mov     sp,bp
        pop     bp
        ret     8

DrawCharacter:
        push    bp
        mov     bp,sp
        sub     sp,4
        pusha
        push    es
        mov     es,[frameBufferSegment]
        mov     si,[bp+8]
        and     si,7Fh
        shl     si,3
        add     si,characterFontBuffer
        mov     word [bp-2],8
        mov     dx,[bp+10]
.rowl:  mov     bl,[si]
        inc     si
        mov     ax,[bp+4]
        mov     [bp-4],ax
.sy:    mov     di,dx
        shl     di,6
        mov     ax,dx
        shl     ax,8
        add     di,ax
        add     di,[bp+12]
        mov     bh,80h
        mov     cx,8
.col:   test    bl,bh
        jz      near .skp
        push    cx
        mov     cx,[bp+4]
        mov     al,[bp+6]
        rep     stosb
        pop     cx
        jmp     .nc
.skp:   add     di,[bp+4]
.nc:    shr     bh,1
        loop    .col
        inc     dx
        dec     word [bp-4]
        jnz     near .sy
        dec     word [bp-2]
        jnz     near .rowl
        pop     es
        popa
        mov     sp,bp
        pop     bp
        ret     10

DrawText:
        push    bp
        mov     bp,sp
        pusha
        mov     si,[bp+8]
        mov     bx,[bp+12]
.l:     mov     al,[si]
        test    al,al
        jz      near .e
        inc     si
        xor     ah,ah
        push    bx
        push word [bp+10]
        push    ax
        push word [bp+6]
        push word [bp+4]
        call    DrawCharacter
        mov     ax,[bp+4]
        shl     ax,3
        add     bx,ax
        jmp     .l
.e:     popa
        pop     bp
        ret     10

DrawNumber:
        push    bp
        mov     bp,sp
        sub     sp,4
        pusha
        mov     ax,[bp+12]
        mov     [bp-2],ax
        mov     ax,[bp+10]
        mov     [bp-4],ax
        mov     cx,[bp+8]
        mov     bx,10
.div:   mov     ax,[bp-4]
        xor     dx,dx
        div     bx
        mov     [bp-4],ax
        mov     ax,[bp-2]
        div     bx
        mov     [bp-2],ax
        push    dx
        loop    .div
        mov     cx,[bp+8]
        mov     si,[bp+16]
.pr:    pop     ax
        add     al,'0'
        xor     ah,ah
        push    si
        push word [bp+14]
        push    ax
        push word [bp+6]
        push word [bp+4]
        call    DrawCharacter
        mov     ax,[bp+4]
        shl     ax,3
        add     si,ax
        loop    .pr
        popa
        mov     sp,bp
        pop     bp
        ret     14

GetLevelTile:
        push    bp
        mov     bp,sp
        push    bx
        push    cx
        push    dx
        mov     bx,[bp+4]
        mov     ax,[bp+6]
        test    bx,bx
        js      near .sky
        cmp     bx,192
        jae     near .sky
        test    ax,ax
        js      near .wall
        cmp     ax,LEVEL_WIDTH*TILE_SIZE
        jae     near .wall
        shr     bx,4
        shr     ax,4
        mov     cx,ax
        mov     ax,bx
        mov     bx,LEVEL_WIDTH
        mul     bx
        add     ax,cx
        mov     bx,ax
        mov     al,[levelTileMap+bx]
        xor     ah,ah
        jmp     .out
.sky:   xor     ax,ax
        jmp     .out
.wall:  mov     ax,1
.out:   pop     dx
        pop     cx
        pop     bx
        pop     bp
        ret     4

DrawTile:
        push    bp
        mov     bp,sp
        pusha
        mov     bx,[bp+8]
        xor     ax,ax
        mov     al,[tileSpriteMap+bx]
        shl     ax,8
        add     ax,gameSpriteData
        mov     dx,2
        cmp     bx,11
        jb      near .go
        cmp     bx,13
        ja      near .go
        xor     dx,dx
.go:    push word [bp+6]
        push word [bp+4]
        push    ax
        push    dx
        call    DrawGameSprite
        popa
        pop     bp
        ret     6

DrawLevelTiles:
        push    bp
        mov     bp,sp
        sub     sp,4
        pusha
        mov     ax,[cameraPositionX]
        mov     dx,ax
        shr     ax,4
        and     dx,15
        mov     [bp-2],ax
        mov     [bp-4],dx
        xor     bx,bx
.col:   mov     ax,[bp-2]
        add     ax,bx
        cmp     ax,LEVEL_WIDTH
        jge     near .done
        mov     si,levelTileMap+LEVEL_WIDTH
        add     si,ax
        mov     di,bx
        shl     di,4
        sub     di,[bp-4]
        mov     cx,1
.row:   mov     al,[si]
        test    al,al
        jz      near .nxt
        xor     ah,ah
        push    ax
        push    di
        mov     ax,cx
        shl     ax,4
        push    ax
        call    DrawTile
.nxt:   add     si,LEVEL_WIDTH
        inc     cx
        cmp     cx,LEVEL_HEIGHT
        jb      near .row
        inc     bx
        cmp     bx,21
        jb      near .col
.done:  popa
        mov     sp,bp
        pop     bp
        ret

DrawEnemies:
        pusha
        mov     bx,enemyRecords
        mov     cx,ENEMY_RECORD_COUNT
.l:     mov     al,[bx+ENEMY_TYPE_OFFSET]
        test    al,al
        jz      near .n
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_WAITING
        je      near .n
        mov     dx,[bx+ENEMY_POSITION_X_OFFSET]
        sub     dx,[cameraPositionX]
        cmp     dx,-15
        jl      near .n
        cmp     dx,SCREEN_WIDTH
        jge     near .n
        xor     di,di
        cmp     al,ENEMY_TYPE_GOOMBA
        jne     near .k
        mov     si,7
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_FLATTENED
        jne     near .gw
        mov     si,8
        jmp     .draw
.gw:    test    word [gameFrameCount],8
        jz      near .draw
        mov     di,1
        jmp     .draw
.k:     cmp     al,ENEMY_TYPE_KOOPA
        jne     near .m
        mov     si,9
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_WALKING
        jne     near .shell
        cmp     byte [bx+ENEMY_DIRECTION_OFFSET],0
        jne     near .draw
        mov     di,1
        jmp     .draw
.shell: mov     si,10
        jmp     .draw
.m:     cmp     al,ENEMY_TYPE_MUSHROOM
        jne     near .p
        mov     si,11
        jmp     .draw
.p:     mov     si,12
.draw:  mov     ax,si
        shl     ax,8
        add     ax,gameSpriteData
        push    dx
        push word [bx+ENEMY_POSITION_Y_OFFSET]
        push    ax
        push    di
        call    DrawGameSprite
.n:     add     bx,ENEMY_RECORD_SIZE
        dec     cx
        jnz     near .l
        popa
        ret

DrawPlayer:
        pusha
        cmp     byte [marioIsHidden],0
        jne     near .done
        cmp     word [playerInvulnerabilityTimer],0
        je      near .vis
        test    word [gameFrameCount],1
        jz      near .done
.vis:   mov     bx,2
        cmp     byte [marioIsOnGround],0
        je      near .pose
        xor     bx,bx
        mov     ax,[marioVelocityX]
        test    ax,ax
        jns     near .a
        neg     ax
.a:     cmp     ax,20h
        jb      near .pose
        test    word [gameFrameCount],4
        jz      near .pose
        mov     bx,1
.pose:  mov     dx,[marioPositionX]
        sub     dx,[cameraPositionX]
        xor     di,di
        cmp     byte [marioFacingDirection],0
        je      near .nf
        mov     di,1
.nf:    cmp     byte [marioPowerForm],0
        jne     near .super
        mov     ax,bx
        shl     ax,8
        add     ax,gameSpriteData
        push    dx
        push word [marioPositionY]
        push    ax
        push    di
        call    DrawGameSprite
        jmp     .done
.super: push    dx
        push word [marioPositionY]
        push    gameSpriteData+3*256
        push    di
        call    DrawGameSprite
        mov     ax,bx
        add     ax,4
        shl     ax,8
        add     ax,gameSpriteData
        mov     cx,[marioPositionY]
        add     cx,16
        push    dx
        push    cx
        push    ax
        push    di
        call    DrawGameSprite
.done:  popa
        ret

DrawStatusBar:
        pusha
        DRAW_FILLED_RECTANGLE    0,0,320,16,0
        DRAW_FILLED_RECTANGLE    0,192,320,8,0
        DRAW_TEXT    8,0,textScoreLabel,8,1
        DRAW_TEXT    72,0,textCoinsLabel,8,1
        DRAW_TEXT    128,0,textWorldLabel,8,1
        DRAW_TEXT    184,0,textTimeLabel,8,1
        DRAW_TEXT    224,0,textLivesLabel,8,1
        DRAW_TEXT    272,0,textHealthLabel,8,1
        DRAW_NUMBER     8,8,word [playerScore],word [playerScore+2],6,10,1
        DRAW_TEXT    72,8,textMultiplier,10,1
        DRAW_NUMBER     80,8,word [coinCount],0,2,10,1
        DRAW_TEXT    128,8,textWorldNumber,10,1
        DRAW_NUMBER     184,8,word [timeLeft],0,3,10,1
        DRAW_TEXT    224,8,textMultiplier,10,1
        mov     ax,1
        cmp     word [lifeCount],10
        jb      near .d1
        mov     ax,2
.d1:    DRAW_NUMBER     232,8,word [lifeCount],0,ax,10,1
        mov     ax,2
        push    272
        push    8
        push    3
        push    ax
        push    1
        call    DrawCharacter
        mov     ax,2
        cmp     byte [marioHealth],2
        jae     near .h2
        mov     ax,14
.h2:    push    284
        push    8
        push    3
        push    ax
        push    1
        call    DrawCharacter
        popa
        ret

DrawGameScreen:
        call    ClearGraphicsBuffer
        call    DrawLevelTiles
        call    DrawEnemies
        call    DrawPlayer
        call    DrawStatusBar
        ret

DrawColorTest:
        pusha
        DRAW_FILLED_RECTANGLE    0,0,320,200,0
        xor     si,si
.c:     mov     ax,si
        xor     dx,dx
        mov     bx,6
        div     bx
        mov     bx,dx
        mov     di,ax
        mov     ax,bx
        mov     dx,50
        mul     dx
        add     ax,12
        push    ax
        mov     ax,di
        mov     dx,50
        mul     dx
        add     ax,20
        push    ax
        push    40
        push    40
        push    si
        call    DrawRectangle
        inc     si
        cmp     si,PALETTE_COUNT
        jb      near .c
        xor     bx,bx
.px:    push    bx
        push    190
        mov     ax,bx
        and     ax,15
        inc     ax
        push    ax
        call    DrawPixel
        inc     bx
        cmp     bx,SCREEN_WIDTH
        jb      near .px
        DRAW_TEXT    80,172,textColorTest,10,1
        popa
        ret

DrawTitleScreen:
        pusha
        cmp     byte [keyboardKeyState+KEY_T],0
        je      near .norm
        call    DrawColorTest
        jmp     .done
.norm:  call    ClearGraphicsBuffer
        DRAW_FILLED_RECTANGLE    16,152,288,8,6
        DRAW_FILLED_RECTANGLE    16,160,288,24,4
        xor     bx,bx
.bt:    push    2
        push    bx
        push    0
        call    DrawTile
        push    2
        push    bx
        push    184
        call    DrawTile
        add     bx,16
        cmp     bx,SCREEN_WIDTH
        jb      near .bt
        mov     bx,16
.bs:    push    2
        push    0
        push    bx
        call    DrawTile
        push    2
        push    304
        push    bx
        call    DrawTile
        add     bx,16
        cmp     bx,176
        jbe     near .bs
        push    40
        push    136
        push    gameSpriteData
        push    0
        call    DrawGameSprite
        push    260
        push    136
        push    gameSpriteData+7*256
        push    0
        call    DrawGameSprite
        DRAW_TEXT    30,22,textGameTitle,5,3
        DRAW_TEXT    28,20,textGameTitle,2,3
        DRAW_TEXT    72,52,textGameSubtitle,10,2
        DRAW_TEXT    24,74,textControlHint,10,1
        DRAW_BOX     60,88,200,56,10,0
        mov     ax,10
        mov     dx,10
        cmp     byte [menuSelection],0
        jne     near .s1
        mov     ax,8
        jmp     .go
.s1:    mov     dx,8
.go:    DRAW_TEXT    86,96,textStartGame,ax,2
        DRAW_TEXT    86,120,textExitGame,dx,2
        mov     ax,96
        cmp     byte [menuSelection],0
        je      near .cu
        mov     ax,120
.cu:    DRAW_TEXT    68,ax,textMenuCursor,8,2
        DRAW_TEXT    36,168,textMemberRollNumbers,8,1
.done:  popa
        ret

DrawLifeLostScreen:
        pusha
        DRAW_FILLED_RECTANGLE    0,0,320,200,0
        DRAW_TEXT    52,36,textWorldOneOne,10,3
        push    100
        push    90
        push    gameSpriteData
        push    0
        call    DrawGameSprite
        DRAW_TEXT    140,92,textMultiplier,10,3
        DRAW_NUMBER     170,92,word [lifeCount],0,1,10,3
        DRAW_TEXT    80,140,textLivesLeft,8,2
        popa
        ret

DrawGameOverScreen:
        pusha
        DRAW_FILLED_RECTANGLE    0,0,320,200,0
        DRAW_BOX     24,16,272,168,2,0
        DRAW_TEXT    52,56,textGameOver,2,3
        DRAW_TEXT    72,104,textFinalScore,10,1
        DRAW_NUMBER     176,104,word [playerScore],word [playerScore+2],6,10,1
        DRAW_TEXT    88,128,textCoinsCount,8,1
        DRAW_NUMBER     144,128,word [coinCount],0,2,8,1
        DRAW_TEXT    176,128,textTimeCount,8,1
        DRAW_NUMBER     224,128,word [timeLeft],0,3,8,1
        DRAW_TEXT    60,156,textPressEnterForTitle,6,1
        popa
        ret

DrawLevelCompleteScreen:
        pusha
        DRAW_FILLED_RECTANGLE    0,0,320,200,16
        DRAW_BOX     16,12,288,150,8,16
        DRAW_TEXT    40,28,textLevelComplete,8,2
        DRAW_TEXT    48,64,textScoreLabel,10,1
        DRAW_NUMBER     150,64,word [previousLevelScore],word [previousLevelScore+2],6,10,1
        DRAW_TEXT    48,80,textCoinsLabel,10,1
        DRAW_TEXT    150,80,textMultiplier,10,1
        DRAW_NUMBER     166,80,word [coinCount],0,2,10,1
        DRAW_TEXT    48,96,textTimeLeft,10,1
        DRAW_NUMBER     150,96,word [timeLeft],0,3,10,1
        DRAW_TEXT    182,96,textTimeMultiplier,10,1
        DRAW_NUMBER     238,96,word [scoreBonus],0,5,10,1
        DRAW_TEXT    48,112,textTimeBonus,10,1
        DRAW_TEXT    150,112,textPlusSign,10,1
        DRAW_NUMBER     166,112,word [scoreBonus],0,5,10,1
        DRAW_TEXT    48,132,textFinalScoreLabel,8,1
        DRAW_NUMBER     150,132,word [playerScore],word [playerScore+2],6,8,1
        DRAW_TEXT    48,164,textPressEnterToContinue,6,1
        popa
        ret

DrawPauseScreenBox:
        pusha
        DRAW_BOX     80,76,160,48,10,0
        DRAW_TEXT    112,84,textPaused,8,2
        DRAW_TEXT    92,108,textPressPToResume,10,1
        popa
        ret

spriteCharacterMap db ".SrkbdgGyowtuBaRNl"
levelCharacterMap db ".GBQMEabcdSoFTKD"
tileSpriteMap  db 0,13,14,15,15,16,18,19,20,21,17,12,22,23,24,25

gamePalette:
        db  0, 0, 0
        db 20,38,63
        db 58, 6, 6
        db 63,46,28
        db 36,20, 6
        db 16, 8, 2
        db  8,44, 8
        db  2,24, 4
        db 63,56, 6
        db 63,36, 8
        db 63,63,63
        db 52,40,22
        db  8,12,56
        db 50,16, 6
        db 38,38,38
        db 34, 8, 4
        db  3, 3,20
        db 28,56,28
textScoreLabel   db "SCORE",0
textCoinsLabel   db "COINS",0
textWorldLabel   db "WORLD",0
textTimeLabel    db "TIME",0
textLivesLabel   db "LIVES",0
textHealthLabel  db "HEALTH",0
textWorldNumber      db "1-1",0
textMultiplier       db "x",0
textWorldOneOne db "WORLD 1-1",0
textLivesLeft db "LIVES LEFT",0
textGameTitle  db "SUPER MARIO",0
textGameSubtitle  db "E N G I N E",0
textStartGame   db "START GAME",0
textExitGame    db "EXIT",0
textMenuCursor  db ">",0
textControlHint    db "ARROWS MOVE  SHIFT RUN  SPACE JUMP",0
textMemberRollNumbers    db "25F0066 | 25F0072",0
textGameOver    db "GAME OVER",0
textFinalScore   db "FINAL SCORE:",0
textCoinsCount  db "COINS:",0
textTimeCount   db "TIME:",0
textPressEnterForTitle  db "Press ENTER for the title",0
textLevelComplete     db "LEVEL COMPLETE!",0
textTimeLeft      db "TIME LEFT",0
textTimeBonus      db "TIME BONUS",0
textFinalScoreLabel      db "FINAL SCORE",0
textPressEnterToContinue    db "Press ENTER to continue",0
textPaused  db "PAUSED",0
textPressPToResume  db "Press P to resume",0
textTimeMultiplier     db "x 50 =",0
textPlusSign    db "+",0
textColorTest  db "COLOUR TEST (hold T)",0
textMemoryError db "Not enough memory.",13,10,"$"
gameSpriteData:
        db "....rrrrrr......"
        db "...rrrrrrrrr...."
        db "...bbbkkbk......"
        db "..bkbkkkbkkk...."
        db "..bkbbkkkbkkk..."
        db "..bbkkkkbbbb...."
        db "....kkkkkkk....."
        db "...rrruurrr....."
        db "..rrrruuuurrrr.."
        db ".rrrruuuuuurrrr."
        db ".kkruyuuuuyurkk."
        db ".kkkuuuuuuuukkk."
        db "..kkuuuuuuuukk.."
        db "....uuu..uuu...."
        db "...bbbb..bbbb..."
        db "..bbbbb..bbbbb.."
        db "....rrrrrr......"
        db "...rrrrrrrrr...."
        db "...bbbkkbk......"
        db "..bkbkkkbkkk...."
        db "..bkbbkkkbkkk..."
        db "..bbkkkkbbbb...."
        db "....kkkkkkk....."
        db "...rrruurrr....."
        db "..rrrruuuurrrr.."
        db ".rrrruuuuuurrrr."
        db ".kkruyuuuuyurkk."
        db ".kkkuuuuuuuukkk."
        db "..kkuuuuuuuukk.."
        db "...uuuu..uuu...."
        db "..bbbb....bbb..."
        db "bbbb........bbbb"
        db "....rrrrrr..kk.."
        db "...rrrrrrrrr.kkk"
        db "...bbbkkbk..rrr."
        db "..bkbkkkbkkk.rr."
        db "..bkbbkkkbkkkrr."
        db "..bbkkkkbbbbrr.."
        db "....kkkkkkkrr..."
        db "..rrrruurrrr...."
        db ".rrrrruuuurrrr.."
        db ".rrrruuuuuurrrr."
        db "..rruyuuuuyurr.."
        db "...kuuuuuuuuk..."
        db "...uuuuuuuuuu..."
        db "..uuuu....uuuu.."
        db ".bbbb......bbbb."
        db ".bbbbb....bbbbb."
        db "....rrrrrr......"
        db "...rrrrrrrrr...."
        db "...bbbkkbk......"
        db "..bkbkkkbkkk...."
        db "..bkbbkkkbkkk..."
        db "..bbkkkkbbbb...."
        db "....kkkkkkk....."
        db "...rrruurrr....."
        db "..rrrruuuurrrr.."
        db ".rrrruuuuuurrrr."
        db ".kkrruuuuuurrkk."
        db ".kkkuuyuuyuukkk."
        db ".kkkuuuuuuuukkk."
        db "..kkuuuuuuuukk.."
        db "...uuuuuuuuuu..."
        db "...uuuuuuuuuu..."
        db "...uuuuuuuuuu..."
        db "...uuuuuuuuuu..."
        db "...uuuuuuuuuu..."
        db "...uuuu..uuuu..."
        db "...uuuu..uuuu..."
        db "...uuuu..uuuu..."
        db "...uuuu..uuuu..."
        db "...uuuu..uuuu..."
        db "...uuuu..uuuu..."
        db "...uuuu..uuuu..."
        db "...uuuu..uuuu..."
        db "...bbbb..bbbb..."
        db "..bbbbb..bbbbb.."
        db "..bbbbb..bbbbb.."
        db ".bbbbbb..bbbbbb."
        db ".bbbbbb..bbbbbb."
        db "...uuuuuuuuuu..."
        db "...uuuuuuuuuu..."
        db "...uuuuuuuuuu..."
        db "..uuuu....uuuu.."
        db ".uuuu......uuuu."
        db ".uuuu......uuuu."
        db ".uuu........uuu."
        db ".uuu........uuu."
        db ".uuu........uuu."
        db ".uuu........uuu."
        db ".bbb........bbb."
        db ".bbb........bbb."
        db ".bbb........bbb."
        db ".bbbb......bbbb."
        db "bbbbb......bbbbb"
        db "bbbbb......bbbbb"
        db "...uuuuuuuuuu..."
        db "...uuuuuuuuuu..."
        db "...uuuuuuuuuu..."
        db "..uuuuu..uuuuu.."
        db ".uuuuu....uuuuu."
        db ".uuuu......uuuu."
        db ".uuuu......uuuu."
        db ".uuuu......uuuu."
        db ".uuuu......uuuu."
        db ".bbbb......bbbb."
        db ".bbbb......bbbb."
        db "bbbbb......bbbbb"
        db "bbbbb......bbbbb"
        db "bbbb........bbbb"
        db "bbbb........bbbb"
        db "bbb..........bbb"
        db "................"
        db "......bbbb......"
        db "....bbbbbbbb...."
        db "...bbbbbbbbbb..."
        db "..bbbbbbbbbbbb.."
        db "..bbwwbbbbwwbb.."
        db ".bbwdwbbbbwdwbb."
        db ".bbwdwbbbbwdwbb."
        db ".bbbbbbbbbbbbbb."
        db ".bbbbbbbbbbbbbb."
        db "..bbbbwwwwbbbb.."
        db "....bwwwwwwb...."
        db "....wwwwwwww...."
        db "...dddd..dddd..."
        db "..ddddd..ddddd.."
        db "..ddddd..ddddd.."
        db "................"
        db "................"
        db "................"
        db "................"
        db "................"
        db "................"
        db "................"
        db "................"
        db "................"
        db "................"
        db "...bbbbbbbbbb..."
        db "..bbwdbbbbdwbb.."
        db ".bbbbbbbbbbbbbb."
        db ".bbbbwwwwwwbbbb."
        db "..dddd....dddd.."
        db "..dddd....dddd.."
        db "....yyyy........"
        db "...yyyyyy......."
        db "...ywyyyy......."
        db "...yyyyyy......."
        db "....yyyy.gggg..."
        db "....yyyygggggg.."
        db "...yyyyggGggGg.."
        db "...yyyggGggGgg.."
        db "....yyggGggGgg.."
        db "....yyggggggg..."
        db ".....gggGGggg..."
        db ".....ggggggg...."
        db "....yyyyyyyy...."
        db "....yyyyyyyy...."
        db "...bbbb..bbbb..."
        db "..bbbbb..bbbbb.."
        db "................"
        db "................"
        db "................"
        db "................"
        db "................"
        db "................"
        db "................"
        db "................"
        db "....gggggggg...."
        db "..gggGgggGgggg.."
        db ".ggGgggGgggGggg."
        db ".gggggggggggggg."
        db ".ggGgggGgggGggg."
        db "..wwwwwwwwwwww.."
        db "..wwwwwwwwwwww.."
        db "...wwwwwwwwww..."
        db "....rrrrrrrr...."
        db "..rrwwwwwwrrrr.."
        db ".rrrwwwwwwrrrrr."
        db "rrwwwrrrrrwwwrrr"
        db "rrwwwrrrrrwwwrrr"
        db "rrrrrrrrrrrrrrrr"
        db "rrrrrrrrrrrrrrrr"
        db ".rrrrrrrrrrrrrr."
        db "....kkkkkkkk...."
        db "....kdkkkkdk...."
        db "....kdkkkkdk...."
        db "....kkkkkkkk...."
        db "....kkkkkkkk...."
        db ".....kkkkkk....."
        db ".....kkkkkk....."
        db "......kkkk......"
        db "................"
        db "......yyyy......"
        db ".....yyyyyy....."
        db ".....yyoyyy....."
        db "....yyyoyyyy...."
        db "....yyyoyyyy...."
        db "....yyyoyyyy...."
        db "....yyyoyyyy...."
        db "....yyyoyyyy...."
        db "....yyyoyyyy...."
        db "....yyyoyyyy...."
        db ".....yyoyyy....."
        db ".....yyyyyy....."
        db "......yyyy......"
        db "................"
        db "................"
        db "llllllllllllllll"
        db "gggggggggggggggg"
        db "GGGGGGGGGGGGGGGG"
        db "bbbbbbbbbbbbbbbb"
        db "bbdbbbbbbbbbdbbb"
        db "bbbbbbbbbbbbbbbb"
        db "bbbbbbdbbbbbbbbb"
        db "bdbbbbbbbbbbbdbb"
        db "bbbbbbbbbbdbbbbb"
        db "bbbbbbbbbbbbbbbb"
        db "bbdbbbbbbbbbdbbb"
        db "bbbbbbbbbbbbbbbb"
        db "bbbbbbdbbbbbbbbb"
        db "bdbbbbbbbbbbbdbb"
        db "bbbbbbbbbbdbbbbb"
        db "bbbbbbbbbbbbbbbb"
        db "dddddddddddddddd"
        db "BBBBBBBdBBBBBBBd"
        db "BBBBBBBdBBBBBBBd"
        db "BBBBBBBdBBBBBBBd"
        db "dddddddddddddddd"
        db "BBBdBBBBBBBdBBBB"
        db "BBBdBBBBBBBdBBBB"
        db "BBBdBBBBBBBdBBBB"
        db "dddddddddddddddd"
        db "BBBBBBBdBBBBBBBd"
        db "BBBBBBBdBBBBBBBd"
        db "BBBBBBBdBBBBBBBd"
        db "dddddddddddddddd"
        db "BBBdBBBBBBBdBBBB"
        db "BBBdBBBBBBBdBBBB"
        db "BBBdBBBBBBBdBBBB"
        db "dddddddddddddddd"
        db "dooooooooooooood"
        db "doyooooooooooyod"
        db "dooooooooooooood"
        db "doooooddddoooood"
        db "dooooddooddooood"
        db "dooooddooddooood"
        db "doooooooddoooood"
        db "dooooooddooooood"
        db "dooooooddooooood"
        db "dooooooooooooood"
        db "dooooooddooooood"
        db "dooooooooooooood"
        db "doyooooooooooyod"
        db "dooooooooooooood"
        db "dddddddddddddddd"
        db "dddddddddddddddd"
        db "dbbbbbbbbbbbbbbd"
        db "dbdbbbbbbbbbbdbd"
        db "dbbbbbbbbbbbbbbd"
        db "dbbbbbbbbbbbbbbd"
        db "dbbbbbbbbbbbbbbd"
        db "dbbbbbbbbbbbbbbd"
        db "dbbbbbbbbbbbbbbd"
        db "dbbbbbbbbbbbbbbd"
        db "dbbbbbbbbbbbbbbd"
        db "dbbbbbbbbbbbbbbd"
        db "dbbbbbbbbbbbbbbd"
        db "dbbbbbbbbbbbbbbd"
        db "dbdbbbbbbbbbbdbd"
        db "dbbbbbbbbbbbbbbd"
        db "dddddddddddddddd"
        db "dddddddddddddddd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dttttttttttttttd"
        db "dddddddddddddddd"
        db "GGGGGGGGGGGGGGGG"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "Glllgggggggggggg"
        db "GGGGGGGGGGGGGGGG"
        db "GGGGGGGGGGGGGGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "gggggggggggggGGG"
        db "GGGGGGGGGGGGGGGG"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "SGGlllgggggggggg"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db "gggggggggggggGGS"
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db "......llll......"
        db "......llll......"
        db ".......gg......."
        db "......wgg......."
        db ".....wwgg......."
        db "....wwwgg......."
        db "...wwwwgg......."
        db "....wwwgg......."
        db ".....wwgg......."
        db "......wgg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db ".......gg......."
        db "RRRRRRRdRRRRRRRd"
        db "RRRRRRRdRRRRRRRd"
        db "RRRRRRRdRRRRRRRd"
        db "dddddddddddddddd"
        db "RRRdRRRRRRRdRRRR"
        db "RRRdRRRRRRRdRRRR"
        db "RRRdRRRRRRRdRRRR"
        db "dddddddddddddddd"
        db "RRRRRRRdRRRRRRRd"
        db "RRRRRRRdRRRRRRRd"
        db "RRRRRRRdRRRRRRRd"
        db "dddddddddddddddd"
        db "RRRdRRRRRRRdRRRR"
        db "RRRdRRRRRRRdRRRR"
        db "RRRdRRRRRRRdRRRR"
        db "dddddddddddddddd"
        db "RRRRRRRRRRRRRRRR"
        db "RRRRR......RRRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"
        db "RRRR........RRRR"



%include "levels.asm"