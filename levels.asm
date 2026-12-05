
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
; ============================================================
; PART 4: GAME STATES, LEVEL MANAGEMENT AND LEVEL 2
; ============================================================

DisplayTitleScreen:
        mov     byte [gameState],STATE_TITLE
        mov     byte [menuSelection],0
        call    ClearKeyboardPressBuffer
        ret

ResetLevelData:
        pusha
        mov     si,originalLevelMap
        mov     di,levelTileMap
        mov     cx,LEVEL_WIDTH*LEVEL_HEIGHT/2
        rep     movsw
        mov     si,initialEnemyRecords
        mov     di,enemyRecords
        mov     cx,ENEMY_RECORD_COUNT*ENEMY_RECORD_SIZE/2
        rep     movsw
        mov     word [marioPositionX],32
        mov     byte [marioPositionXFraction],0
        mov     word [marioPositionY],144
        mov     byte [marioPositionYFraction],0
        mov     word [marioVelocityX],0
        mov     word [marioVelocityY],0
        mov     byte [marioFacingDirection],0
        mov     byte [marioIsOnGround],0
        mov     byte [marioPowerForm],0
        mov     byte [marioHealth],1
        mov     word [marioHeight],16
        mov     word [playerInvulnerabilityTimer],0
        mov     byte [enemyStompChain],0
        mov     byte [jumpKeyLatch],0
        mov     byte [marioDeathRequested],0
        mov     byte [levelFlagFound],0
        mov     byte [marioIsHidden],0
        mov     word [cameraPositionX],0
        mov     word [timeLeft],300
        mov     byte [secondTickCounter],0
        call    ApplyCurrentLevelData       ; LEVEL 2 HOOK
        popa
        ret

StartNewGameSession:
        mov     word [playerScore],0
        mov     word [playerScore+2],0
        mov     word [coinCount],0
        mov     word [lifeCount],3
        mov     byte [currentLevelNumber],0 ; LEVEL 2 HOOK
        call    ResetLevelData
        mov     byte [gameState],STATE_PLAYING
        call    ClearKeyboardPressBuffer
        ret

StartPlayerDeathSequence:
        push    bp
        mov     bp,sp
        mov     byte [gameState],STATE_DYING
        mov     word [deathTimer],0
        mov     word [marioVelocityX],0
        mov     word [marioVelocityY],0
        mov     word [playerInvulnerabilityTimer],0
        mov     byte [marioIsOnGround],0
        mov     byte [marioPositionYFraction],0
        cmp     word [bp+4],0
        je      near .pit
        mov     word [marioVelocityY],PLAYER_DEATH_JUMP_SPEED
.pit:   pop     bp
        ret     2

StartLevelWinSequence:
        pusha
        mov     ax,[marioPositionY]
        add     ax,[marioHeight]
        dec     ax
        shr     ax,4
        cmp     ax,11
        jbe     near .ok
        mov     ax,11
.ok:    mov     bx,ax
        shl     bx,1
        push word [flagpoleScoreTable+bx]
        call    IncreasePlayerScore
        mov     byte [gameState],STATE_WINNING
        mov     byte [winPhase],0
        mov     word [winTimer],0
        mov     ax,[levelFlagColumn]
        shl     ax,4
        sub     ax,12
        mov     [marioPositionX],ax
        mov     byte [marioPositionXFraction],0
        mov     word [marioVelocityX],0
        mov     word [marioVelocityY],0
        mov     byte [marioIsOnGround],1
        mov     word [playerInvulnerabilityTimer],0
        popa
        ret

CompleteCurrentLevel:
        pusha
        mov     ax,[playerScore]
        mov     [previousLevelScore],ax
        mov     ax,[playerScore+2]
        mov     [previousLevelScore+2],ax
        mov     ax,[timeLeft]
        mov     dx,50
        mul     dx
        mov     [scoreBonus],ax
        push    ax
        call    IncreasePlayerScore
        mov     byte [gameState],STATE_LEVEL_COMPLETE
        call    ClearKeyboardPressBuffer
        popa
        ret

HandleTitleState:
        IF_KEY_PRESSED   KEY_UP,.toggle
        IF_KEY_PRESSED   KEY_DOWN,.toggle
        IF_KEY_PRESSED   KEY_ENTER,.enter
        IF_KEY_PRESSED   KEY_ESCAPE,.exit
        jmp     .draw
.toggle:
        xor     byte [menuSelection],1
        jmp     .draw
.enter: cmp     byte [menuSelection],0
        jne     near .exit
        call    StartNewGameSession
        ret
.exit:  mov     byte [gameState],STATE_EXIT
        ret
.draw:  call    DrawTitleScreen
        call    DisplayGraphicsBuffer
        ret

HandlePlayingState:
        IF_KEY_PRESSED   KEY_P,.pause
        IF_KEY_PRESSED   KEY_ESCAPE,.title
        inc     word [gameFrameCount]
        call    UpdateMarioPlayer
        call    UpdateAllEnemies
        call    CheckMarioEnemyCollisions
        call    ApplyLevelTileEffects
        inc     byte [secondTickCounter]
        cmp     byte [secondTickCounter],FRAMES_PER_SECOND
        jb      near .nosec
        mov     byte [secondTickCounter],0
        cmp     word [timeLeft],0
        je      near .nosec
        dec     word [timeLeft]
.nosec: cmp     word [playerInvulnerabilityTimer],0
        je      near .noinv
        dec     word [playerInvulnerabilityTimer]
.noinv: cmp     byte [marioDeathRequested],0
        jne     near .hop
        cmp     word [marioPositionY],192
        jge     near .pit
        cmp     word [timeLeft],0
        je      near .hop
        cmp     byte [levelFlagFound],0
        jne     near .win
        jmp     .cam
.hop:   push    1
        call    StartPlayerDeathSequence
        jmp     .cam
.pit:   push    0
        call    StartPlayerDeathSequence
        jmp     .cam
.win:   call    StartLevelWinSequence
.cam:   call    UpdateCamera
        call    DrawGameScreen
        call    DisplayGraphicsBuffer
        ret
.pause: mov     byte [gameState],STATE_PAUSED
        call    DrawPauseScreenBox
        call    DisplayGraphicsBuffer
        ret
.title: call    DisplayTitleScreen
        ret

HandlePausedState:
        IF_KEY_PRESSED   KEY_P,.resume
        IF_KEY_PRESSED   KEY_ESCAPE,.title
        ret
.resume:
        mov     byte [gameState],STATE_PLAYING
        ret
.title: call    DisplayTitleScreen
        ret

HandleDyingState:
        inc     word [deathTimer]
        mov     ax,[marioVelocityY]
        add     ax,GRAVITY
        cmp     ax,MAX_FALL_SPEED
        jle     near .g
        mov     ax,MAX_FALL_SPEED
.g:     mov     [marioVelocityY],ax
        mov     al,[marioVelocityY]
        add     [marioPositionYFraction],al
        mov     al,[marioVelocityY+1]
        cbw
        adc     [marioPositionY],ax
        call    DrawGameScreen
        call    DisplayGraphicsBuffer
        cmp     word [deathTimer],PLAYER_DEATH_FRAMES
        jb      near .r
        dec     word [lifeCount]
        jz      near .over
        mov     byte [gameState],STATE_LIFE_LOST
        mov     word [stateTimer],0
        call    ClearKeyboardPressBuffer
        ret
.over:  mov     byte [gameState],STATE_GAME_OVER
        call    ClearKeyboardPressBuffer
.r:     ret

HandleLifeLostState:
        inc     word [stateTimer]
        call    DrawLifeLostScreen
        call    DisplayGraphicsBuffer
        cmp     word [stateTimer],LIFE_LOST_FRAMES
        jb      near .r
        call    ResetLevelData
        mov     byte [gameState],STATE_PLAYING
.r:     ret

HandleWinState:
        inc     word [gameFrameCount]
        inc     word [winTimer]
        cmp     byte [winPhase],0
        jne     near .walk
        mov     ax,[marioPositionY]
        add     ax,3
        mov     [marioPositionY],ax
        add     ax,[marioHeight]
        cmp     ax,144
        jl      near .draw
        mov     ax,144
        sub     ax,[marioHeight]
        mov     [marioPositionY],ax
        mov     byte [winPhase],1
        mov     word [winTimer],0
        jmp     .draw
.walk:  cmp     byte [winPhase],1
        jne     near .wait
        add     word [marioPositionX],2
        mov     word [marioVelocityX],0180h
        mov     ax,[levelFlagColumn]
        shl     ax,4
        add     ax,16
        cmp     [marioPositionX],ax
        jl      near .still
        mov     ax,160
        sub     ax,[marioHeight]
        mov     [marioPositionY],ax
.still: cmp     word [marioPositionX],930
        jb      near .draw
        mov     byte [marioIsHidden],1
        mov     byte [winPhase],2
        mov     word [winTimer],0
        jmp     .draw
.wait:  cmp     word [winTimer],30
        jb      near .draw
        call    CompleteCurrentLevel
        ret
.draw:  call    DrawGameScreen
        call    DisplayGraphicsBuffer
        ret

HandleLevelCompleteState:
        cmp     byte [currentLevelNumber],0 ; LEVEL 2 HOOK
        je      near HandleLevelOneCompleteState
        IF_KEY_PRESSED   KEY_ENTER,.go
        call    DrawLevelCompleteScreen
        call    DisplayGraphicsBuffer
        ret
.go:    call    DisplayTitleScreen
        ret

HandleGameOverState:
        IF_KEY_PRESSED   KEY_ENTER,.go
        call    DrawGameOverScreen
        call    DisplayGraphicsBuffer
        ret
.go:    call    DisplayTitleScreen
        ret

HandleExitState: ret

gameStateProcedureTable dw HandleTitleState,HandlePlayingState,HandlePausedState,HandleDyingState,HandleLifeLostState,HandleWinState,HandleLevelCompleteState,HandleGameOverState,HandleExitState

enemyStompScoreTable dw 100,200,400,500,800,1000,2000,4000,5000,8000
flagpoleScoreTable  dw 5000,5000,5000,5000,2000,800,400,400,100,100,100,100

%macro ENT 3
        db      %1, ENEMY_STATE_WAITING
        dw      (%2)*16, %3, 0
        db      0, 0
        dw      0
        db      0
        db      0,0,0
%endmacro

initialEnemyRecords:
        ENT     ENEMY_TYPE_GOOMBA,14,144
        ENT     ENEMY_TYPE_GOOMBA,21,144
        ENT     ENEMY_TYPE_GOOMBA,23,144
        ENT     ENEMY_TYPE_GOOMBA,29,144
        ENT     ENEMY_TYPE_GOOMBA,47,144
        ENT     ENEMY_TYPE_KOOPA,32,144
        ENT     ENEMY_TYPE_KOOPA,45,144
        times   ENEMY_RECORD_COUNT*ENEMY_RECORD_SIZE-7*ENEMY_RECORD_SIZE db 0

originalLevelMap:
        db "............................................................"
        db "............................................................"
        db "........................................................T..."
        db "........................................................F..."
        db "........................................................F..."
        db "........................................................F..."
        db ".....Q....BMBBB.....ooo.......BBBQ....M........Q....S...F..."
        db "....................SSS..ooo......ab.....oo........SS...F..."
        db "..................ab..............cd........oo....SSS...F..."
        db "............................................................"
        db "GGGGGGGGGGGGGGGGGGGGGGGGG...GGGGGGGGGGGGG..GGGGGGGGGGGGGGGGG"
        db "GGGGGGGGGGGGGGGGGGGGGGGGG...GGGGGGGGGGGGG..GGGGGGGGGGGGGGGGG"

; ============================================================
; GAME VARIABLES AND BUFFERS
; ============================================================

frameBufferSegment    dw 0
originalTimerInterruptVector    dd 0
originalKeyboardInterruptVector    dd 0
timerTickCount    dw 0
previousTimerTick dw 0
timerTickAccumulator      dw 0
extendedKeyboardKeyFlag   db 0
gameState    db 0
menuSelection  db 0
gameFrameCount dw 0
marioPositionX       dw 32
marioPositionXFraction      db 0
marioPositionY       dw 144
marioPositionYFraction      db 0
marioVelocityX       dw 0
marioVelocityY       dw 0
marioHeight       dw 16
marioFacingDirection     db 0
marioIsOnGround db 0
marioPowerForm     db 0
marioHealth       db 1
playerInvulnerabilityTimer   dw 0
enemyStompChain    db 0
jumpKeyLatch   db 0
previousMarioFeetPosition    dw 0
marioDeathRequested db 0
levelFlagFound db 0
levelFlagColumn  dw 0
marioIsHidden    db 0
cameraPositionX     dw 0
playerScore    dd 0
previousLevelScore dd 0
scoreBonus    dw 0
coinCount    dw 0
lifeCount    dw 3
timeLeft dw 300
secondTickCounter   db 0
deathTimer   dw 0
stateTimer   dw 0
winTimer   dw 0
winPhase   db 0
keyboardKeyState     times 128 db 0
keyboardKeyPress     times 128 db 0
characterFontBuffer  times 1024 db 0
levelTileMap   times LEVEL_WIDTH*LEVEL_HEIGHT db 0
enemyRecords     times ENEMY_RECORD_COUNT*ENEMY_RECORD_SIZE db 0

; ============================================================
; LEVEL 2: MAP, ENEMIES AND LOADING SYSTEM
; ============================================================

currentLevelNumber  db 0                ; 0 = level 1, 1 = level 2

; Called at the end of ResetLevelData (every level start / life restart).
; Level 1: only makes sure the world text says 1-1 (no visible change).
; Level 2: replaces the level-1 map and enemies with the level-2 ones.

ApplyCurrentLevelData:
        pusha
        mov     al,'1'
        cmp     byte [currentLevelNumber],0
        je      near .world
        mov     al,'2'
.world: mov     [textWorldNumber+2],al
        mov     [textWorldOneOne+8],al
        cmp     byte [currentLevelNumber],0
        je      near .done
        mov     si,level2MapLetters
        mov     di,levelTileMap
        mov     cx,LEVEL_WIDTH*LEVEL_HEIGHT
.tile:  lodsb
        push    cx
        push    di
        mov     di,levelCharacterMap
        mov     cx,16
        repne   scasb
        mov     al,15
        sub     al,cl
        pop     di
        pop     cx
        stosb
        loop    .tile
        mov     si,level2EnemyRecords
        mov     di,enemyRecords
        mov     cx,ENEMY_RECORD_COUNT*ENEMY_RECORD_SIZE/2
        rep     movsw
.done:  popa
        ret

; Level 1 finished: Enter continues to level 2 (score, coins, lives are kept).

HandleLevelOneCompleteState:
        IF_KEY_PRESSED   KEY_ENTER,.next
        call    DrawLevelCompleteScreen
        call    DisplayGraphicsBuffer
        ret
.next:  jmp     StartNextLevel

StartNextLevel:
        mov     byte [currentLevelNumber],1
        call    ResetLevelData
        mov     byte [gameState],STATE_PLAYING
        call    ClearKeyboardPressBuffer
        ret

; Level 2 map: same size and same ending (pole, castle) as level 1.
; Letters are converted to tile codes when the level is loaded.

level2MapLetters:
        db "............................................................"
        db "............................................................"
        db "........................................................T..."
        db "........................................................F..."
        db "...................................ooooo................F..."
        db "........................................................F..."
        db "......BMB..........................BQBMB............S...F..."
        db "...................ooo..ab....Sooo........ooo......SS...F..."
        db "............ab..........cd...SS.........ab........SSS...F.KK"
        db "............cd..........cd..SSS.........cd........SSS...S.DK"
        db "GGGGGGGGGGGGGGGGGGG...GGGGGGGGG...GGGGGGGG...GGGGGGGGGGGGGGG"
        db "GGGGGGGGGGGGGGGGGGG...GGGGGGGGG...GGGGGGGG...GGGGGGGGGGGGGGG"

; Level 2 enemies: type, column, y. The first 8 records are level enemies.

level2EnemyRecords:
        ENT     ENEMY_TYPE_GOOMBA,10,144
        ENT     ENEMY_TYPE_GOOMBA,16,144
        ENT     ENEMY_TYPE_GOOMBA,27,144
        ENT     ENEMY_TYPE_GOOMBA,36,144
        ENT     ENEMY_TYPE_KOOPA,38,144
        ENT     ENEMY_TYPE_GOOMBA,46,144
        ENT     ENEMY_TYPE_KOOPA,48,144
        times   ENEMY_RECORD_COUNT*ENEMY_RECORD_SIZE-7*ENEMY_RECORD_SIZE db 0