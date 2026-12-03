
ClearKeyboardPressBuffer:
        push    ax
        push    cx
        push    di
        mov     di,keyboardKeyPress
        mov     cx,64
        xor     ax,ax
        rep     stosw
        pop     di
        pop     cx
        pop     ax
        ret

ClearGraphicsBuffer:
        push    es
        push    di
        push    cx
        push    ax
        mov     es,[frameBufferSegment]
        xor     di,di
        mov     ax,0101h
        mov     cx,32000
        rep     stosw
        pop     ax
        pop     cx
        pop     di
        pop     es
        ret

DisplayGraphicsBuffer:
        push    ds
        push    es
        push    si
        push    di
        push    cx
        mov     ds,[frameBufferSegment]
        mov     ax,0A000h
        mov     es,ax
        xor     si,si
        xor     di,di
        mov     cx,32000
        rep     movsw
        pop     cx
        pop     di
        pop     si
        pop     es
        pop     ds
        ret

DrawPixel:
        push    bp
        mov     bp,sp
        push    ax
        push    bx
        push    di
        push    es
        mov     ax,[bp+8]
        cmp     ax,SCREEN_WIDTH
        jae     near .o
        mov     bx,[bp+6]
        cmp     bx,SCREEN_HEIGHT
        jae     near .o
        mov     di,bx
        shl     di,6
        shl     bx,8
        add     di,bx
        add     di,ax
        mov     es,[frameBufferSegment]
        mov     al,[bp+4]
        mov     [es:di],al
.o:     pop     es
        pop     di
        pop     bx
        pop     ax
        pop     bp
        ret     6

DrawRectangle:
        push    bp
        mov     bp,sp
        pusha
        push    es
        mov     es,[frameBufferSegment]
        mov     ax,[bp+12]
        mov     bx,[bp+8]
        test    ax,ax
        jns     near .xl
        add     bx,ax
        xor     ax,ax
.xl:    mov     dx,ax
        add     dx,bx
        cmp     dx,SCREEN_WIDTH
        jle     near .xr
        mov     bx,SCREEN_WIDTH
        sub     bx,ax
.xr:    test    bx,bx
        jle     near .done
        mov     dx,[bp+10]
        mov     cx,[bp+6]
        test    dx,dx
        jns     near .yt
        add     cx,dx
        xor     dx,dx
.yt:    mov     si,dx
        add     si,cx
        cmp     si,SCREEN_HEIGHT
        jle     near .yb
        mov     cx,SCREEN_HEIGHT
        sub     cx,dx
.yb:    test    cx,cx
        jle     near .done
        mov     di,dx
        shl     di,6
        mov     si,dx
        shl     si,8
        add     di,si
        add     di,ax
        mov     al,[bp+4]
.row:   push    cx
        push    di
        mov     cx,bx
        rep     stosb
        pop     di
        add     di,SCREEN_WIDTH
        pop     cx
        loop    .row
.done:  pop     es
        popa
        pop     bp
        ret     10

DrawBox:
        push    bp
        mov     bp,sp
        push    ax
        push word [bp+14]
        push word [bp+12]
        push word [bp+10]
        push word [bp+8]
        push word [bp+6]
        call    DrawRectangle
        mov     ax,[bp+14]
        add     ax,2
        push    ax
        mov     ax,[bp+12]
        add     ax,2
        push    ax
        mov     ax,[bp+10]
        sub     ax,4
        push    ax
        mov     ax,[bp+8]
        sub     ax,4
        push    ax
        push word [bp+4]
        call    DrawRectangle
        pop     ax
        pop     bp
        ret     12

IsSolidLevelTile:
        push    bp
        mov     bp,sp
        push word [bp+6]
        push word [bp+4]
        call    GetLevelTile
        cmp     al,1
        jb      near .no
        cmp     al,10
        ja      near .no
        mov     ax,1
        jmp     .o
.no:    xor     ax,ax
.o:     pop     bp
        ret     4

CheckPlayerSolidCollision:
        push    bp
        mov     bp,sp
        push    bx
        mov     bx,[bp+6]
        inc     bx
        push word [bp+8]
        push    bx
        call    IsSolidLevelTile
        test    ax,ax
        jnz     near .out
        mov     bx,[bp+4]
        shr     bx,1
        add     bx,[bp+6]
        push word [bp+8]
        push    bx
        call    IsSolidLevelTile
        test    ax,ax
        jnz     near .out
        mov     bx,[bp+6]
        add     bx,[bp+4]
        sub     bx,2
        push word [bp+8]
        push    bx
        call    IsSolidLevelTile
.out:   pop     bx
        pop     bp
        ret     6

CheckObjectRectangleOverlap:
        push    bp
        mov     bp,sp
        push    bx
        xor     ax,ax
        mov     bx,[bp+18]
        add     bx,[bp+14]
        cmp     [bp+10],bx
        jge     near .no
        mov     bx,[bp+10]
        add     bx,[bp+6]
        cmp     [bp+18],bx
        jge     near .no
        mov     bx,[bp+16]
        add     bx,[bp+12]
        cmp     [bp+8],bx
        jge     near .no
        mov     bx,[bp+8]
        add     bx,[bp+4]
        cmp     [bp+16],bx
        jge     near .no
        inc     ax
.no:    pop     bx
        pop     bp
        ret     16

IncreasePlayerScore:
        push    bp
        mov     bp,sp
        push    ax
        mov     ax,[bp+4]
        add     [playerScore],ax
        adc     word [playerScore+2],0
        cmp     word [playerScore+2],0Fh
        jb      near .ok
        ja      near .clamp
        cmp     word [playerScore],423Fh
        jbe     near .ok
.clamp: mov     word [playerScore+2],0Fh
        mov     word [playerScore],423Fh
.ok:    pop     ax
        pop     bp
        ret     2

AddExtraLife:
        cmp     word [lifeCount],99
        jae     near .r
        inc     word [lifeCount]
.r:     ret

CollectCoin:
        inc     word [coinCount]
        cmp     word [coinCount],100
        jb      near .r
        mov     word [coinCount],0
        call    AddExtraLife
.r:     ret

GiveEnemyStompPoints:
        push    bx
        xor     bx,bx
        mov     bl,[enemyStompChain]
        cmp     bl,10
        jae     near .up
        shl     bx,1
        push word [enemyStompScoreTable+bx]
        call    IncreasePlayerScore
        jmp     .inc
.up:    call    AddExtraLife
.inc:   cmp     byte [enemyStompChain],11
        jae     near .r
        inc     byte [enemyStompChain]
.r:     pop     bx
        ret

SpawnEnemy:
        push    bp
        mov     bp,sp
        pusha
        mov     bx,enemyRecords+DYNAMIC_ENEMY_COUNT*ENEMY_RECORD_SIZE
        mov     cx,ENEMY_RECORD_COUNT-DYNAMIC_ENEMY_COUNT
.f:     cmp     byte [bx+ENEMY_TYPE_OFFSET],0
        je      near .got
        add     bx,ENEMY_RECORD_SIZE
        loop    .f
        jmp     .out
.got:   mov     di,bx
        xor     ax,ax
        mov     cx,ENEMY_RECORD_SIZE/2
        rep     stosw
        mov     al,[bp+8]
        mov     [bx+ENEMY_TYPE_OFFSET],al
        mov     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_WALKING
        mov     ax,[bp+6]
        mov     [bx+ENEMY_POSITION_X_OFFSET],ax
        mov     ax,[bp+4]
        mov     [bx+ENEMY_POSITION_Y_OFFSET],ax
        mov     word [bx+ENEMY_TIMER_OFFSET],24
.out:   popa
        pop     bp
        ret     6

HitQuestionBlock:
        push    bp
        mov     bp,sp
        pusha
        mov     di,[bp+4]
        shr     di,4
        mov     cx,[bp+6]
        shr     cx,4
        mov     ax,di
        mov     bx,LEVEL_WIDTH
        mul     bx
        add     ax,cx
        mov     si,ax
        mov     al,[levelTileMap+si]
        cmp     al,2
        je      near .brick
        cmp     al,3
        je      near .qcoin
        cmp     al,4
        je      near .qmush
        jmp     .end
.brick: cmp     byte [marioPowerForm],0
        je      near .end
        mov     byte [levelTileMap+si],0
        push    50
        call    IncreasePlayerScore
        jmp     .end
.qcoin: mov     byte [levelTileMap+si],5
        push    200
        call    IncreasePlayerScore
        call    CollectCoin
        push    ENEMY_TYPE_POP
        mov     ax,cx
        shl     ax,4
        push    ax
        mov     ax,di
        dec     ax
        shl     ax,4
        push    ax
        call    SpawnEnemy
        jmp     .end
.qmush: mov     byte [levelTileMap+si],5
        push    ENEMY_TYPE_MUSHROOM
        mov     ax,cx
        shl     ax,4
        push    ax
        mov     ax,di
        dec     ax
        shl     ax,4
        push    ax
        call    SpawnEnemy
.end:   popa
        pop     bp
        ret     4

HandlePlayerTile:
        push    bp
        mov     bp,sp
        pusha
        push word [bp+6]
        push word [bp+4]
        call    GetLevelTile
        cmp     al,11
        je      near .coin
        cmp     al,12
        je      near .flag
        cmp     al,13
        je      near .flag
        jmp     .end
.coin:  mov     ax,[bp+4]
        shr     ax,4
        mov     bx,LEVEL_WIDTH
        mul     bx
        mov     bx,[bp+6]
        shr     bx,4
        add     bx,ax
        mov     byte [levelTileMap+bx],0
        push    200
        call    IncreasePlayerScore
        call    CollectCoin
        jmp     .end
.flag:  mov     byte [levelFlagFound],1
        mov     ax,[bp+6]
        shr     ax,4
        mov     [levelFlagColumn],ax
.end:   popa
        pop     bp
        ret     4

ApplyLevelTileEffects:
        pusha
        mov     si,[marioHeight]
        shr     si,1
        mov     bx,[marioPositionX]
        add     bx,2
        mov     cx,2
.xl:    push    bx
        mov     ax,[marioPositionY]
        inc     ax
        push    ax
        call    HandlePlayerTile
        push    bx
        mov     ax,[marioPositionY]
        add     ax,si
        push    ax
        call    HandlePlayerTile
        push    bx
        mov     ax,[marioPositionY]
        add     ax,[marioHeight]
        sub     ax,2
        push    ax
        call    HandlePlayerTile
        add     bx,11
        loop    .xl
        popa
        ret

PowerUpMario:
        mov     byte [marioPowerForm],1
        mov     byte [marioHealth],2
        mov     word [marioHeight],32
        sub     word [marioPositionY],16
        ret

HurtMarioPlayer:
        cmp     byte [marioPowerForm],0
        je      near .die
        mov     byte [marioPowerForm],0
        mov     byte [marioHealth],1
        mov     word [marioHeight],16
        add     word [marioPositionY],16
        mov     word [playerInvulnerabilityTimer],INVULNERABLE_FRAMES
        ret
.die:   mov     byte [marioDeathRequested],1
        ret

UpdateMarioPlayer:
        pusha
        mov     ax,[marioPositionY]
        add     ax,[marioHeight]
        mov     [previousMarioFeetPosition],ax
        xor     bx,bx
        cmp     byte [keyboardKeyState+KEY_LEFT],0
        je      near .nl
        dec     bx
.nl:    cmp     byte [keyboardKeyState+KEY_RIGHT],0
        je      near .nr
        inc     bx
.nr:    mov     cx,MAX_WALK_SPEED
        cmp     byte [keyboardKeyState+KEY_SHIFT],0
        je      near .ms
        mov     cx,MAX_RUN_SPEED
.ms:    mov     ax,[marioVelocityX]
        test    bx,bx
        jz      near .fric
        js      near .left
        mov     byte [marioFacingDirection],0
        test    ax,ax
        js      near .brkr
        add     ax,PLAYER_ACCELERATION
        cmp     ax,cx
        jle     near .store
        mov     ax,cx
        jmp     .store
.brkr:  add     ax,PLAYER_BRAKING
        jmp     .store
.left:  mov     byte [marioFacingDirection],1
        neg     cx
        test    ax,ax
        jg      near .brkl
        sub     ax,PLAYER_ACCELERATION
        cmp     ax,cx
        jge     near .store
        mov     ax,cx
        jmp     .store
.brkl:  sub     ax,PLAYER_BRAKING
        jmp     .store
.fric:  test    ax,ax
        jz      near .store
        js      near .fneg
        sub     ax,PLAYER_FRICTION
        jns     near .store
        xor     ax,ax
        jmp     .store
.fneg:  add     ax,PLAYER_FRICTION
        js      near .store
        xor     ax,ax
.store: mov     [marioVelocityX],ax
        cmp     byte [keyboardKeyState+KEY_SPACE],0
        jne     near .sp
        mov     byte [jumpKeyLatch],0
        jmp     .grav
.sp:    cmp     byte [jumpKeyLatch],0
        jne     near .grav
        cmp     byte [marioIsOnGround],0
        je      near .grav
        mov     word [marioVelocityY],PLAYER_JUMP_SPEED
        ; Start a full jump when Mario is on the ground.
        mov     byte [marioIsOnGround],0
        mov     byte [jumpKeyLatch],1
.grav:  mov     ax,[marioVelocityY]
        add     ax,GRAVITY
        cmp     ax,MAX_FALL_SPEED
        jle     near .gs
        mov     ax,MAX_FALL_SPEED
.gs:    mov     [marioVelocityY],ax
        mov     al,[marioVelocityX]
        add     [marioPositionXFraction],al
        mov     al,[marioVelocityX+1]
        cbw
        adc     [marioPositionX],ax
        mov     ax,[cameraPositionX]
        cmp     [marioPositionX],ax
        jge     near .l1
        mov     [marioPositionX],ax
        mov     byte [marioPositionXFraction],0
        mov     word [marioVelocityX],0
.l1:    cmp     word [marioPositionX],MAX_MARIO_POSITION_X
        jle     near .l2
        mov     word [marioPositionX],MAX_MARIO_POSITION_X
        mov     byte [marioPositionXFraction],0
        mov     word [marioVelocityX],0
.l2:
        mov     ax,[marioVelocityX]
        test    ax,ax
        jz      near .xdone
        js      near .xl
        mov     ax,[marioPositionX]
        add     ax,13
        push    ax
        push word [marioPositionY]
        push word [marioHeight]
        call    CheckPlayerSolidCollision
        test    ax,ax
        jz      near .xdone
        mov     ax,[marioPositionX]
        add     ax,13
        shr     ax,4
        shl     ax,4
        sub     ax,14
        mov     [marioPositionX],ax
        mov     byte [marioPositionXFraction],0
        mov     word [marioVelocityX],0
        jmp     .xdone
.xl:    mov     ax,[marioPositionX]
        add     ax,2
        push    ax
        push word [marioPositionY]
        push word [marioHeight]
        call    CheckPlayerSolidCollision
        test    ax,ax
        jz      near .xdone
        mov     ax,[marioPositionX]
        add     ax,2
        shr     ax,4
        inc     ax
        shl     ax,4
        sub     ax,2
        mov     [marioPositionX],ax
        mov     byte [marioPositionXFraction],0
        mov     word [marioVelocityX],0
.xdone:
        mov     al,[marioVelocityY]
        add     [marioPositionYFraction],al
        mov     al,[marioVelocityY+1]
        cbw
        adc     [marioPositionY],ax
        mov     ax,[marioVelocityY]
        test    ax,ax
        js      near .rising
        mov     byte [marioIsOnGround],0
        mov     dx,[marioPositionY]
        add     dx,[marioHeight]
        mov     ax,[marioPositionX]
        add     ax,2
        push    ax
        push    dx
        call    IsSolidLevelTile
        test    ax,ax
        jnz     near .land
        mov     ax,[marioPositionX]
        add     ax,13
        push    ax
        push    dx
        call    IsSolidLevelTile
        test    ax,ax
        jz      near .vdone
.land:  mov     ax,dx
        shr     ax,4
        shl     ax,4
        sub     ax,[marioHeight]
        mov     [marioPositionY],ax
        mov     byte [marioPositionYFraction],0
        mov     word [marioVelocityY],0
        mov     byte [marioIsOnGround],1
        mov     byte [enemyStompChain],0
        jmp     .vdone
.rising:
        mov     byte [marioIsOnGround],0
        mov     dx,[marioPositionY]
        mov     ax,[marioPositionX]
        add     ax,8
        push    ax
        push    dx
        call    IsSolidLevelTile
        test    ax,ax
        jz      near .vdone
        mov     ax,dx
        shr     ax,4
        inc     ax
        shl     ax,4
        mov     [marioPositionY],ax
        mov     byte [marioPositionYFraction],0
        mov     word [marioVelocityY],0
        mov     ax,[marioPositionX]
        add     ax,8
        push    ax
        push    dx
        call    HitQuestionBlock
.vdone: popa
        ret

UpdateCamera:
        push    ax
        mov     ax,[marioPositionX]
        sub     ax,[cameraPositionX]
        cmp     ax,160
        jle     near .left
        mov     ax,[marioPositionX]
        sub     ax,160
        cmp     ax,MAX_CAMERA_POSITION_X
        jle     near .ok
        mov     ax,MAX_CAMERA_POSITION_X
.ok:    cmp     ax,[cameraPositionX]
        jle     near .left
        mov     [cameraPositionX],ax
.left:  mov     ax,[cameraPositionX]
        cmp     [marioPositionX],ax
        jge     near .r
        mov     [marioPositionX],ax
        mov     byte [marioPositionXFraction],0
        mov     word [marioVelocityX],0
.r:     pop     ax
        ret

CheckEnemyBlocked:
        push    bp
        mov     bp,sp
        push    bx
        push    cx
        push    si
        mov     si,[bp+4]
        mov     bx,enemyRecords
        mov     cx,ENEMY_RECORD_COUNT
.l:     cmp     bx,si
        je      near .n
        mov     al,[bx+ENEMY_TYPE_OFFSET]
        cmp     al,ENEMY_TYPE_GOOMBA
        jb      near .n
        cmp     al,ENEMY_TYPE_KOOPA
        ja      near .n
        mov     al,[bx+ENEMY_STATE_OFFSET]
        cmp     al,ENEMY_STATE_WALKING
        je      near .chk
        cmp     al,ENEMY_STATE_SHELL
        jne     near .n
.chk:   mov     ax,[bx+ENEMY_POSITION_X_OFFSET]
        sub     ax,[si+ENEMY_POSITION_X_OFFSET]
        jns     near .a1
        neg     ax
.a1:    cmp     ax,14
        jge     near .n
        mov     ax,[bx+ENEMY_POSITION_Y_OFFSET]
        sub     ax,[si+ENEMY_POSITION_Y_OFFSET]
        jns     near .a2
        neg     ax
.a2:    cmp     ax,12
        jge     near .n
        mov     ax,1
        jmp     .out
.n:     add     bx,ENEMY_RECORD_SIZE
        loop    .l
        xor     ax,ax
.out:   pop     si
        pop     cx
        pop     bx
        pop     bp
        ret     2

CheckShellHitEnemy:
        push    bp
        mov     bp,sp
        pusha
        mov     si,[bp+4]
        mov     bx,enemyRecords
        mov     cx,ENEMY_RECORD_COUNT
.l:     cmp     bx,si
        je      near .n
        mov     al,[bx+ENEMY_TYPE_OFFSET]
        cmp     al,ENEMY_TYPE_GOOMBA
        jb      near .n
        cmp     al,ENEMY_TYPE_KOOPA
        ja      near .n
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_WAITING
        je      near .n
        mov     ax,[bx+ENEMY_POSITION_X_OFFSET]
        sub     ax,[si+ENEMY_POSITION_X_OFFSET]
        jns     near .a1
        neg     ax
.a1:    cmp     ax,14
        jge     near .n
        mov     ax,[bx+ENEMY_POSITION_Y_OFFSET]
        sub     ax,[si+ENEMY_POSITION_Y_OFFSET]
        jns     near .a2
        neg     ax
.a2:    cmp     ax,12
        jge     near .n
        mov     byte [bx+ENEMY_TYPE_OFFSET],0
        push    500
        call    IncreasePlayerScore
.n:     add     bx,ENEMY_RECORD_SIZE
        dec     cx
        jnz     near .l
        popa
        pop     bp
        ret     2

MoveSingleEnemy:
        push    bp
        mov     bp,sp
        pusha
        mov     bx,[bp+4]
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_FLATTENED
        jne     near .nf
        dec     word [bx+ENEMY_TIMER_OFFSET]
        jnz     near .ret
        mov     byte [bx+ENEMY_TYPE_OFFSET],0
        jmp     .ret
.nf:    cmp     word [bx+ENEMY_TIMER_OFFSET],0
        je      near .t0
        dec     word [bx+ENEMY_TIMER_OFFSET]
.t0:
        mov     ax,[bx+ENEMY_VELOCITY_Y_OFFSET]
        add     ax,GRAVITY
        cmp     ax,MAX_FALL_SPEED
        jle     near .gok
        mov     ax,MAX_FALL_SPEED
.gok:   mov     [bx+ENEMY_VELOCITY_Y_OFFSET],ax
        mov     al,[bx+ENEMY_VELOCITY_Y_OFFSET]
        add     [bx+ENEMY_POSITION_Y_FRACTION_OFFSET],al
        mov     al,[bx+ENEMY_VELOCITY_Y_OFFSET+1]
        cbw
        adc     [bx+ENEMY_POSITION_Y_OFFSET],ax
        cmp     word [bx+ENEMY_POSITION_Y_OFFSET],200
        jl      near .inmap
        mov     byte [bx+ENEMY_TYPE_OFFSET],0
        jmp     .ret
.inmap: mov     ax,[bx+ENEMY_VELOCITY_Y_OFFSET]
        test    ax,ax
        js      near .vend
        mov     dx,[bx+ENEMY_POSITION_Y_OFFSET]
        add     dx,16
        mov     ax,[bx+ENEMY_POSITION_X_OFFSET]
        add     ax,3
        push    ax
        push    dx
        call    IsSolidLevelTile
        test    ax,ax
        jnz     near .land
        mov     ax,[bx+ENEMY_POSITION_X_OFFSET]
        add     ax,12
        push    ax
        push    dx
        call    IsSolidLevelTile
        test    ax,ax
        jz      near .vend
.land:  mov     ax,dx
        shr     ax,4
        shl     ax,4
        sub     ax,16
        mov     [bx+ENEMY_POSITION_Y_OFFSET],ax
        mov     byte [bx+ENEMY_POSITION_Y_FRACTION_OFFSET],0
        mov     word [bx+ENEMY_VELOCITY_Y_OFFSET],0
.vend:  cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_SHELL
        je      near .ret
        mov     dx,GOOMBA_SPEED
        mov     al,[bx+ENEMY_TYPE_OFFSET]
        cmp     al,ENEMY_TYPE_KOOPA
        jne     near .t1
        mov     dx,KOOPA_SPEED
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_SLIDING
        jne     near .spd
        mov     dx,SHELL_SPEED
        jmp     .spd
.t1:    cmp     al,ENEMY_TYPE_MUSHROOM
        jne     near .spd
        mov     dx,MUSHROOM_SPEED
.spd:   cmp     byte [bx+ENEMY_DIRECTION_OFFSET],0
        je      near .dok
        neg     dx
.dok:   mov     si,[bx+ENEMY_POSITION_X_OFFSET]
        mov     al,[bx+ENEMY_POSITION_X_FRACTION_OFFSET]
        xor     ah,ah
        mov     di,ax
        add     [bx+ENEMY_POSITION_X_FRACTION_OFFSET],dl
        mov     al,dh
        cbw
        adc     [bx+ENEMY_POSITION_X_OFFSET],ax
        mov     ax,[bx+ENEMY_POSITION_X_OFFSET]
        cmp     byte [bx+ENEMY_DIRECTION_OFFSET],0
        jne     near .wl
        add     ax,15
.wl:    push    ax
        push word [bx+ENEMY_POSITION_Y_OFFSET]
        push    16
        call    CheckPlayerSolidCollision
        test    ax,ax
        jnz     near .blocked
        cmp     byte [bx+ENEMY_TYPE_OFFSET],ENEMY_TYPE_KOOPA
        jne     near .noledge
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_WALKING
        jne     near .noledge
        cmp     word [bx+ENEMY_VELOCITY_Y_OFFSET],0
        jne     near .noledge
        mov     ax,[bx+ENEMY_POSITION_X_OFFSET]
        cmp     byte [bx+ENEMY_DIRECTION_OFFSET],0
        jne     near .el
        add     ax,15
.el:    mov     dx,[bx+ENEMY_POSITION_Y_OFFSET]
        add     dx,16
        push    ax
        push    dx
        call    IsSolidLevelTile
        test    ax,ax
        jz      near .blocked
.noledge:
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_SLIDING
        je      near .slide
        cmp     byte [bx+ENEMY_TYPE_OFFSET],ENEMY_TYPE_MUSHROOM
        je      near .ret
        push    bx
        call    CheckEnemyBlocked
        test    ax,ax
        jnz     near .blocked
        jmp     .ret
.slide: push    bx
        call    CheckShellHitEnemy
        jmp     .ret
.blocked:
        mov     [bx+ENEMY_POSITION_X_OFFSET],si
        mov     ax,di
        mov     [bx+ENEMY_POSITION_X_FRACTION_OFFSET],al
        xor     byte [bx+ENEMY_DIRECTION_OFFSET],1
.ret:   popa
        pop     bp
        ret     2

UpdateAllEnemies:
        pusha
        mov     bx,enemyRecords
        mov     cx,ENEMY_RECORD_COUNT
.loop:  mov     al,[bx+ENEMY_TYPE_OFFSET]
        test    al,al
        jz      near .next
        cmp     al,ENEMY_TYPE_POP
        je      near .pop
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_WAITING
        jne     near .active
        mov     ax,[cameraPositionX]
        add     ax,SCREEN_WIDTH+TILE_SIZE
        cmp     [bx+ENEMY_POSITION_X_OFFSET],ax
        jge     near .next
        mov     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_WALKING
        mov     byte [bx+ENEMY_DIRECTION_OFFSET],1
.active:
        mov     ax,[cameraPositionX]
        sub     ax,32
        cmp     [bx+ENEMY_POSITION_X_OFFSET],ax
        jl      near .remove
        push    bx
        call    MoveSingleEnemy
        jmp     .next
.pop:   dec     word [bx+ENEMY_TIMER_OFFSET]
        jz      near .remove
        cmp     word [bx+ENEMY_TIMER_OFFSET],12
        jbe     near .dn
        sub     word [bx+ENEMY_POSITION_Y_OFFSET],3
        jmp     .next
.dn:    add     word [bx+ENEMY_POSITION_Y_OFFSET],3
        jmp     .next
.remove:
        mov     byte [bx+ENEMY_TYPE_OFFSET],0
.next:  add     bx,ENEMY_RECORD_SIZE
        dec     cx
        jnz     near .loop
        popa
        ret

CheckMarioEnemyCollisions:
        pusha
        mov     bx,enemyRecords
        mov     cx,ENEMY_RECORD_COUNT
.loop:  mov     al,[bx+ENEMY_TYPE_OFFSET]
        cmp     al,ENEMY_TYPE_GOOMBA
        jb      near .next
        cmp     al,ENEMY_TYPE_MUSHROOM
        ja      near .next
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_WAITING
        je      near .next
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_FLATTENED
        je      near .next
        mov     ax,[marioPositionX]
        add     ax,2
        push    ax
        push word [marioPositionY]
        push    12
        push word [marioHeight]
        push word [bx+ENEMY_POSITION_X_OFFSET]
        push word [bx+ENEMY_POSITION_Y_OFFSET]
        push    16
        push    16
        call    CheckObjectRectangleOverlap
        test    ax,ax
        jz      near .next
        cmp     byte [bx+ENEMY_TYPE_OFFSET],ENEMY_TYPE_MUSHROOM
        je      near .mush
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_SHELL
        je      near .shell
        cmp     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_SLIDING
        jne     near .stomp?
        cmp     word [bx+ENEMY_TIMER_OFFSET],0
        jne     near .next
.stomp?:
        mov     ax,[marioVelocityY]
        test    ax,ax
        jle     near .side
        mov     ax,[bx+ENEMY_POSITION_Y_OFFSET]
        add     ax,8
        cmp     [previousMarioFeetPosition],ax
        jg      near .side
        cmp     byte [bx+ENEMY_TYPE_OFFSET],ENEMY_TYPE_GOOMBA
        jne     near .kstomp
        mov     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_FLATTENED
        mov     word [bx+ENEMY_TIMER_OFFSET],FRAMES_PER_SECOND
        jmp     .sdone
.kstomp:
        mov     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_SHELL
        mov     word [bx+ENEMY_TIMER_OFFSET],0
.sdone: call    GiveEnemyStompPoints
        mov     word [marioVelocityY],ENEMY_STOMP_SPEED
        cmp     byte [keyboardKeyState+KEY_SPACE],0
        je      near .nb
        mov     word [marioVelocityY],SHELL_STOMP_SPEED
.nb:    mov     ax,[bx+ENEMY_POSITION_Y_OFFSET]
        sub     ax,[marioHeight]
        mov     [marioPositionY],ax
        mov     byte [marioPositionYFraction],0
        mov     byte [marioIsOnGround],0
        jmp     .next
.side:  cmp     word [playerInvulnerabilityTimer],0
        jne     near .next
        call    HurtMarioPlayer
        jmp     .next
.shell: cmp     word [bx+ENEMY_TIMER_OFFSET],0
        jne     near .next
        mov     byte [bx+ENEMY_STATE_OFFSET],ENEMY_STATE_SLIDING
        mov     word [bx+ENEMY_TIMER_OFFSET],8
        mov     byte [bx+ENEMY_DIRECTION_OFFSET],0
        mov     ax,[marioPositionX]
        add     ax,8
        mov     dx,[bx+ENEMY_POSITION_X_OFFSET]
        add     dx,8
        cmp     ax,dx
        jl      near .kd
        mov     byte [bx+ENEMY_DIRECTION_OFFSET],1
.kd:    push    400
        call    IncreasePlayerScore
        jmp     .next
.mush:  mov     byte [bx+ENEMY_TYPE_OFFSET],0
        push    1000
        call    IncreasePlayerScore
        cmp     byte [marioPowerForm],0
        jne     near .next
        call    PowerUpMario
.next:  add     bx,ENEMY_RECORD_SIZE
        dec     cx
        jnz     near .loop
        popa
        ret