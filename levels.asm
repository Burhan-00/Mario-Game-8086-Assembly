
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