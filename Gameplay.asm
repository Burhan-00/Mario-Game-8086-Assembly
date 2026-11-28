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
