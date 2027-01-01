; BOARDRPT - read-only report for 386 and 486 boards. Real-mode DOS .COM.
; Never writes a chipset setting. Writes one new text file (BOARD1.TXT to BOARD9.TXT).
; {NAME} = address of a data item or label. Build with build.py.
        cld
        mov word ptr [{rptr}], 0x4000
; --- CPU must be 386+ (286 forces flag bits 12-14 to 0 in real mode, 8086 sets 12-15)
        pushf
        pop ax
        mov bx, ax
        and ax, 0x0FFF
        push ax
        popf
        pushf
        pop ax
        and ax, 0xF000
        cmp ax, 0xF000
        je no386
        mov ax, bx
        or ax, 0x7000
        push ax
        popf
        pushf
        pop ax
        and ax, 0x7000
        jz no386
        push bx
        popf
        smsw ax
        test al, 1
        jnz inv86
        mov ax, 0x1600
        int 0x2F
        test al, 0x7F
        jnz inwin
        mov ax, cs
        add ax, 0x1000
        movzx eax, ax
        mov dword ptr [{bufseg}], eax
        mov dword ptr [{pbase}], eax
        mov ecx, eax
        sub ecx, 0x1000
        shl ecx, 4
        add ecx, {gdt}
        mov dword ptr [{gdtb}], ecx
        mov bx, word ptr [2]
        sub bx, ax
        jb nomem
        shr bx, 10
        mov word ptr [{nchunk}], bx
        cmp bx, 25
        jb nomem
; output sent to a file or to MORE? Then the report goes there at the end, and only questions go to the screen
        mov ax, 0x4400
        mov bx, 1
        int 0x21
        jc toscr
        and dl, 0x82
        cmp dl, 0x82
        je toscr
        mov byte ptr [{redir}], 1
        mov byte ptr [{quiet}], 1
toscr:
        mov si, {S_TITLE}
        call puts
        call note
        call bios
        call cpu
        call memsize
        mov si, {S_WAIT}
        call scronly
        call xopen
        call ladder
        call memtests
        call dirtychk
        call xclose
        call regs
        call save
        cmp byte ptr [{redir}], 0
        je done
        mov bx, 1
        call wrrpt
done:
        mov ax, 0x4C00
        int 0x21
no386:
        mov si, {S_NO386}
        jmp die
inv86:
        mov si, {S_V86}
        jmp die
inwin:
        mov si, {S_WIN}
        jmp die
nomem:
        mov si, {S_NOMEM}
die:
        call puts
        mov ax, 0x4C01
        int 0x21

; ---------------------------------------------------------------- note typed after the program name
note:
        mov si, 0x81
        mov cl, byte ptr [0x80]
        mov ch, 0
        jcxz ntret
ntsk:
        cmp byte ptr [si], 0x20
        jne ntgo
        inc si
        dec cx
        jnz ntsk
ntret:
        ret
ntgo:
        push si
        mov si, {S_NOTE}
        call puts
        pop si
        cmp cx, 60
        jbe ntlp
        mov cx, 60
ntlp:
        mov al, byte ptr [si]
        inc si
        cmp al, 0x20
        jb ntend
        cmp al, 0x7E
        ja ntnx
        call putc
ntnx:
        loop ntlp
ntend:
        jmp nl

; ---------------------------------------------------------------- BIOS date and ID text
bios:
        mov si, {S_BDATE}
        call puts
        mov ax, 0xF000
        mov es, ax
        mov di, 0xFFF5
        mov cx, 8
        call putes
        call nl
; AMI ID: nn-xxxx-xxxxxx-xxxxxxxx-xxxxxx-name
        xor di, di
bscan:
        cmp byte ptr es:[di+2], 0x2D
        jne bsnx
        cmp byte ptr es:[di+7], 0x2D
        jne bsnx
        cmp byte ptr es:[di+14], 0x2D
        jne bsnx
        cmp byte ptr es:[di+23], 0x2D
        jne bsnx
        cmp byte ptr es:[di+30], 0x2D
        jne bsnx
        mov al, byte ptr es:[di]
        sub al, 0x30
        cmp al, 9
        ja bsnx
        mov si, {S_BID}
        call puts
        mov cx, 60
        call putes
        call nl
        jmp bkey
bsnx:
        inc di
        cmp di, 0xFFC0
        jb bscan
bkey:
        mov si, {K_AWARD}
        call bfind
        jc bk2
        mov di, 0xEC71
        mov si, {S_BID}
        call puts
        mov cx, 60
        call putes
        call nl
bk2:
        mov si, {K_PHX}
        call bfind
        mov si, {K_MR}
        call bfind
        jc bkret
        mov si, {K_VER}
        call bfind
bkret:
        push cs
        pop es
        ret
; SI = text to find in the F000 segment. Prints up to 60 characters from there. CF if not found
bfind:
        mov dx, si
        xor di, di
bf1:
        mov si, dx
        push di
bf2:
        lodsb
        or al, al
        jz bfhit
        cmp al, byte ptr es:[di]
        jne bfno
        inc di
        jmp bf2
bfno:
        pop di
        inc di
        cmp di, 0xFFF0
        jb bf1
        stc
        ret
bfhit:
        pop di
        mov si, {S_BTXT}
        call puts
        mov cx, 60
        call putes
        call nl
        clc
        ret
; print up to CX printable characters from ES:DI
putes:
        mov al, byte ptr es:[di]
        cmp al, 0x20
        jb peret
        cmp al, 0x7E
        ja peret
        call putc
        inc di
        loop putes
peret:
        ret

; ---------------------------------------------------------------- CPU
cpu:
        mov si, {S_CPU}
        call puts
        mov byte ptr [{class}], 3
        pushfd
        pop eax
        mov ecx, eax
        xor eax, 0x40000
        push eax
        popfd
        pushfd
        pop eax
        push ecx
        popfd
        xor eax, ecx
        test eax, 0x40000
        jz cpc
        mov byte ptr [{class}], 4
cpc:
; Cyrix parts leave the flags alone after a division
        xor ax, ax
        sahf
        mov ax, 5
        mov bx, 2
        div bl
        lahf
        cmp ah, 2
        jne cpid
        mov byte ptr [{cyrix}], 1
cpid:
; CPUID, if the ID flag can be changed
        pushfd
        pop eax
        mov ecx, eax
        xor eax, 0x200000
        push eax
        popfd
        pushfd
        pop eax
        push ecx
        popfd
        xor eax, ecx
        test eax, 0x200000
        jz cpname
        mov byte ptr [{cyrix}], 0     ; the vendor name below is more reliable
        mov byte ptr [{idok}], 1
        xor eax, eax
        .byte 0x0F, 0xA2
        mov dword ptr [{vend}], ebx
        mov dword ptr [{vend}+4], edx
        mov dword ptr [{vend}+8], ecx
        mov eax, 1
        .byte 0x0F, 0xA2
        mov dword ptr [{sig}], eax
        mov dword ptr [{feat}], edx
        and ah, 15
        mov byte ptr [{fam}], ah
cpname:
; "386 class" to "586 class", then "686 class or newer"
        mov al, byte ptr [{class}]
        cmp byte ptr [{fam}], 5
        jb cpdig
        mov al, 5
        je cpdig
        mov al, 6
cpdig:
        add al, 0x30
        call putc
        mov si, {S_CLASS}
        call puts
        cmp byte ptr [{fam}], 6
        jb cpold
        mov si, {S_NEWER}
        call puts
cpold:
        cmp byte ptr [{idok}], 0
        je cpnoid
        mov si, {S_VEND}
        call puts
        mov si, {vend}
        call puts
        mov si, {S_SIG}
        call puts
        mov eax, dword ptr [{sig}]
        call puthex32
        cmp byte ptr [{fam}], 4
        ja cptsc
cpnoid:
        cmp byte ptr [{cyrix}], 1
        jne cpnc
        mov si, {S_CYRIX}
        call puts
cpnc:
; Clock: 128 rounds of 60 divisions. 23 clocks each as measured on a real AMD 386DX-40 (the book says 22), 24 on a 486
        cmp byte ptr [{cyrix}], 1
        je cpend
        call divrun
        cli
        call tstart
        call divrun
        call tstop
        sti
        or eax, eax
        jz cpend
        mov ecx, eax
        mov eax, 2127491
        cmp byte ptr [{class}], 3
        je cpmhz
        mov eax, 2209964
cpmhz:
        xor edx, edx
        div ecx
cpshow:
        push eax
        mov si, {S_ABOUT}
        call puts
        pop eax
        xor edx, edx
        mov ecx, 10
        div ecx
        call putdec
        mov al, 0x2E
        call putc
        mov al, dl
        add al, 0x30
        call putc
        mov si, {S_MHZ}
        call puts
        jmp cpend
; Pentium and later: count clock cycles with the time stamp counter during about 1 to 30 ms of divisions
cptsc:
        test byte ptr [{feat}], 0x10
        jz cpend
        call divrun
        cli
        call tstart
        .byte 0x0F, 0x31
        push eax
        mov cx, 8
cpt1:
        push cx
        call divrun
        pop cx
        loop cpt1
        .byte 0x0F, 0x31
        pop ecx
        sub eax, ecx
        push eax
        call tstop
        sti
        mov ecx, eax
        pop eax
        or ecx, ecx
        jz cpend
        imul ecx, ecx, 10000          ; MHz * 10 = cycles * 119318 / (ticks * 10000)
        mov ebx, 119318
        mul ebx
        cmp edx, ecx
        jae cpend
        div ecx
        jmp cpshow
cpend:
        call nl
        cmp byte ptr [{class}], 3
        je cpfpu
        mov si, {S_ICACHE}
        call puts
        mov eax, cr0
        test eax, 0x40000000
        mov si, {S_ON}
        jz cpic
        mov si, {S_OFF}
cpic:
        call puts
cpfpu:
; a 486 class CPU has its FPU inside. Cyrix-type parts may be a 486DLC, which uses a 387
        mov si, {S_FPU}
        cmp byte ptr [{class}], 3
        je cpfl
        cmp byte ptr [{cyrix}], 1
        je cpfl
        mov byte ptr [{fpin}], 1
        mov si, {S_FPU4}
cpfl:
        call puts
        mov si, {S_NONE}
        smsw ax
        test al, 4
        jnz cpfp
        mov word ptr [{fpw}], 0x5A5A
        fninit
        fnstsw word ptr [{fpw}]
        mov cx, 100
fpwait:
        loop fpwait
        cmp byte ptr [{fpw}], 0
        jne cpfp
        mov si, {S_YES}
        cmp byte ptr [{fpin}], 0
        je cpfp
        mov si, {S_BUILTIN}
cpfp:
        jmp puts
divrun:
        mov cx, 128
        xor ax, ax
        xor dx, dx
        mov bx, 1
dvlp:
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        div bx
        loop dvlp
        ret

; ---------------------------------------------------------------- memory size
memsize:
        mov si, {S_CONV}
        call puts
        int 0x12
        movzx eax, ax
        call putdec
        mov si, {S_EXT}
        call puts
        pushf
        cli
        mov al, 0x31
        call rdcmos
        mov ah, al
        mov al, 0x30
        call rdcmos
        push ax
        mov al, 0x0D
        out 0x70, al
        out 0x80, al
        in al, 0x71
        pop ax
        popf
        movzx eax, ax
        call putdec
        mov si, {S_KBNL}
        jmp puts
rdcmos:
        out 0x70, al
        out 0x80, al
        in al, 0x71
        out 0x80, al
        ret

; ---------------------------------------------------------------- speed against block size
ladder:
        mov si, {S_LADDER}
        call puts
        mov word ptr [{lsize}], 4
ldlp:
        mov ax, word ptr [{lsize}]
        shr ax, 4
        cmp ax, word ptr [{nchunk}]
        mov eax, dword ptr [{bufseg}]
        jbe ldgo
        mov ax, word ptr [{lsize}]
        cmp ax, word ptr [{xkb}]
        ja ldret
        mov eax, dword ptr [{xpara}]
ldgo:
        mov dword ptr [{lbase}], eax
        movzx eax, word ptr [{lsize}]
        call putdecw
        mov byte ptr [{op}], 0
        call ldone
        mov byte ptr [{op}], 1
        call ldone
        call nl
        shl word ptr [{lsize}], 1
        cmp word ptr [{lsize}], 4096
        jbe ldlp
        ret
ldret:
        cmp word ptr [{lsize}], 1024
        ja ldret2
        mov si, {S_NOEXT}
        jmp puts
ldret2:
        ret
; time the current operation on a block of lsize KB that has just been read
ldone:
        mov byte ptr [{slow}], 0
        mov dword ptr [{sum}], 0
        cmp word ptr [{lsize}], 64
        ja ldbig
        mov dx, word ptr [{lsize}]
        shl dx, 8
        push word ptr [{op}]
        mov byte ptr [{op}], 0
        mov eax, dword ptr [{lbase}]
        call opblk
        pop word ptr [{op}]
        push dx
        xor dx, dx
        mov ax, 64
        div word ptr [{lsize}]
        mov bp, ax
        pop dx
        cli
        call tstart
ldrep:
        mov eax, dword ptr [{lbase}]
        call opblk
        dec bp
        jnz ldrep
        call addtime
        mov eax, 64
        jmp ldshow
ldbig:
        mov dx, 0x4000
        mov bp, word ptr [{lsize}]
        shr bp, 6
        push bp
        push word ptr [{op}]
        mov byte ptr [{op}], 0
        mov eax, dword ptr [{lbase}]
ldprime:
        push eax
        call opblk
        pop eax
        add eax, 0x1000
        dec bp
        jnz ldprime
        pop word ptr [{op}]
        pop bp
        mov edi, dword ptr [{lbase}]
ldseg:
        push edi
        cli
        call tstart
        mov eax, edi
        call opblk
        call addtime
        pop edi
        add edi, 0x1000
        dec bp
        jnz ldseg
        movzx eax, word ptr [{lsize}]
ldshow:
        jmp putspeed
; EAX = address / 16, DX = dwords, op = 0 read, 1 write. From 1 MB up it uses 32-bit addresses
opblk:
        cmp eax, 0x10000
        jae opflat
        mov cx, dx
        cmp byte ptr [{op}], 0
        jne opwr
        push ds
        mov ds, ax
        xor si, si
        rep lodsd
        pop ds
        ret
opwr:
        push es
        push di
        mov es, ax
        xor di, di
        xor eax, eax
        rep stosd
        pop di
        pop es
        ret
opflat:
        push ds
        push es
        pushad
        shl eax, 4
        mov esi, eax
        mov edi, eax
        movzx ecx, dx
        mov bl, byte ptr [{op}]
        call flat
        cmp bl, 0
        jne ofwr
        .byte 0xF3, 0x67, 0x66, 0xAD
        jmp ofend
ofwr:
        xor eax, eax
        .byte 0xF3, 0x67, 0x66, 0xAB
ofend:
        popad
        pop es
        pop ds
        ret
; DS and ES = segment 0 with a 4 GB limit ("unreal" mode), so 32-bit addresses work. Changes AX
flat:
        mov ax, 8
setlim:
        pushf
        cli
        push ebx
        push cx
        mov cx, ax
        .byte 0x66
        lgdt [{gdtr}]
        mov eax, cr0
        mov ebx, eax
        or al, 1
        mov cr0, eax
        .byte 0xEB, 0x00
        mov ds, cx
        mov es, cx
        mov cr0, ebx
        .byte 0xEB, 0x00
        xor ax, ax
        mov ds, ax
        mov es, ax
        pop cx
        pop ebx
        popf
        ret

; stop the timer, allow interrupts, add to sum
addtime:
        call tstop
        sti
        or eax, eax
        jnz adok
        mov byte ptr [{slow}], 1
adok:
        add dword ptr [{sum}], eax
        ret
; EAX = KB moved, sum = ticks. Prints KB/s in 9 columns
putspeed:
        cmp byte ptr [{slow}], 0
        jne psslow
        mov ecx, dword ptr [{sum}]
        or ecx, ecx
        jz psslow
        mov edx, 1193182
        mul edx
        div ecx
        jmp putdecw
psslow:
        mov si, {S_SLOW}
        jmp puts

; ---------------------------------------------------------------- memory past the cache
; Blocks A and B are 64K each. They are 256K apart in conventional memory, or 512K to 2048K apart
; in extended memory, so they evict each other from a cache of up to that size.
memtests:
        mov word ptr [{pdist}], 256
        mov ax, 2048
mtd:
        mov cx, ax
        add cx, 136
        cmp cx, word ptr [{xkb}]
        jbe mtx
        shr ax, 1
        cmp ax, 512
        jae mtd
        jmp mtgo
mtx:
        mov word ptr [{pdist}], ax
        mov eax, dword ptr [{xpara}]
        mov dword ptr [{pbase}], eax
mtgo:
        mov si, {S_MHEAD}
        call puts
        movzx eax, word ptr [{pdist}]
        call putdec
        mov si, {S_MREAD}
        call puts
        mov byte ptr [{op}], 0
        call pairrun
        mov si, {S_MWRITE}
        call puts
        mov byte ptr [{op}], 1
        call pairrun
        mov si, {S_MCOPY}
        call puts
        mov byte ptr [{slow}], 0
        mov dword ptr [{sum}], 0
; push the source, then the target, out of the cache
        mov byte ptr [{op}], 0
        mov dx, 0x4000
        call opb
        mov eax, dword ptr [{pbase}]
        add eax, 0x1200
        call opblk
        cli
        call tstart
        call copyab
        call addtime
        mov eax, 64
        call putspeed
        jmp nl
; Time op on A, then on B. Each is first pushed out of the cache by reading the other: many chipsets
; do not load a line on a write miss, so writing the other one would leave this one in the cache.
pairrun:
        mov byte ptr [{slow}], 0
        mov dword ptr [{sum}], 0
        mov dx, 0x4000
        push word ptr [{op}]
        mov byte ptr [{op}], 0
        call opa
        call opb
        pop word ptr [{op}]
        cli
        call tstart
        call opa
        call addtime
        push word ptr [{op}]
        mov byte ptr [{op}], 0
        call opa
        pop word ptr [{op}]
        cli
        call tstart
        call opb
        call addtime
        mov eax, 128
        call putspeed
        jmp nl
opa:
        mov eax, dword ptr [{pbase}]
        jmp opblk
opb:
        call bpara
        jmp opblk
; EAX = address of block B / 16
bpara:
        movzx eax, word ptr [{pdist}]
        shl eax, 6
        add eax, dword ptr [{pbase}]
        ret
; 64K copied to 72K past block B: every line is a cache miss, but source and target never share one
; (in a 64K cache the target is 8K further on than the source)
copyab:
        push ds
        push es
        call bpara
        add eax, 0x1200
        cmp eax, 0x10000
        jae cpflat
        mov es, ax
        mov ax, word ptr [{pbase}]
        mov ds, ax
        xor si, si
        xor di, di
        mov cx, 0x4000
        .byte 0xF3, 0x66, 0xA5
        jmp cpdone
cpflat:
        shl eax, 4
        mov edi, eax
        mov esi, dword ptr [{pbase}]
        shl esi, 4
        mov ecx, 0x4000
        call flat
        .byte 0xF3, 0x67, 0x66, 0xA5
cpdone:
        pop es
        pop ds
        ret

; ---------------------------------------------------------------- extended memory for the large blocks
; With HIMEM: borrow a block. Without: use what the BIOS says is free, above the first 64K.
; Sets xkb (0 = none) and xpara (address / 16).
xopen:
        mov ax, 0x4300
        int 0x2F
        cmp al, 0x80
        jne xobios
        push es
        mov ax, 0x4310
        int 0x2F
        mov word ptr [{xms}], bx
        mov word ptr [{xms}+2], es
        pop es
        mov ah, 8
        mov bl, 0
        call xcall
        call xcap
        jb xoret
        mov word ptr [{xwant}], ax
        mov dx, ax
        mov ah, 9
        call xcall
        cmp ax, 1
        jne xoret
        mov word ptr [{xhand}], dx
        mov byte ptr [{xstate}], 1
        mov ah, 0x0C
        call xcall
        cmp ax, 1
        jne xoret
        mov byte ptr [{xstate}], 2
        mov word ptr [{xpara}], bx
        mov word ptr [{xpara}+2], dx
        mov ah, 5
        call xcall
        cmp ax, 1
        jne xoret
        mov byte ptr [{xstate}], 3
        call a20tst
        jz xoret
        mov eax, dword ptr [{xpara}]
        test al, 15
        jnz xoret
        shr eax, 4
        mov dword ptr [{xpara}], eax
        mov ax, word ptr [{xwant}]
        mov word ptr [{xkb}], ax
xoret:
        ret
xobios:
; some BIOSes leave carry as the caller had it, so clear it first
        mov ah, 0x88
        clc
        int 0x15
        jc xoret
        cmp ax, 64
        jbe xoret
        sub ax, 64
        call xcap
        jb xoret
        mov word ptr [{xwant}], ax
; an old RAM disk (VDISK type) marks the INT 19h handler and the start of extended memory
        push es
        xor ax, ax
        mov es, ax
        mov ax, word ptr es:[0x66]
        mov es, ax
        mov eax, dword ptr es:[0x12]
        pop es
        cmp eax, 0x53494456
        je xoret
        call a20tst
        jnz xoa20
        mov byte ptr [{a20our}], 1
        mov al, 0xDF
        call a20kbc
        mov cx, 2000
xow:
        push cx
        call a20tst
        pop cx
        jnz xoa20
        out 0x80, al
        loop xow
        ret
xoa20:
        push es
        mov ax, 0xFFFF
        mov es, ax
        mov eax, dword ptr es:[0x13]
        pop es
        cmp eax, 0x53494456
        je xoret
        mov dword ptr [{xpara}], 0x11000
        mov ax, word ptr [{xwant}]
        mov word ptr [{xkb}], ax
        ret
; AX = KB, limited to 4096. CF if under 512
xcap:
        cmp ax, 4096
        jbe xcp1
        mov ax, 4096
xcp1:
        cmp ax, 512
        ret
; give everything back
xclose:
        cmp word ptr [{xkb}], 0
        je xc0
        push ds
        push es
        mov ax, 16
        call setlim
        pop es
        pop ds
xc0:
        cmp byte ptr [{a20our}], 0
        je xc1
        mov al, 0xDD
        call a20kbc
xc1:
        cmp byte ptr [{xstate}], 3
        jb xc2
        mov ah, 6
        call xcall
xc2:
        cmp byte ptr [{xstate}], 2
        jb xc3
        mov dx, word ptr [{xhand}]
        mov ah, 0x0D
        call xcall
xc3:
        cmp byte ptr [{xstate}], 1
        jb xc4
        mov dx, word ptr [{xhand}]
        mov ah, 0x0A
        call xcall
xc4:
        ret
xcall:
        .byte 0xFF, 0x1E
        .short {xms}
        ret
; ZF if A20 is off (memory at 1 MB is the same as at 0). Puts the tested word back
a20tst:
        pushf
        cli
        push ds
        push es
        push bx
        xor ax, ax
        mov ds, ax
        dec ax
        mov es, ax
        mov bx, word ptr es:[0x510]
        mov ax, word ptr [0x500]
        not ax
        mov word ptr es:[0x510], ax
        out 0x80, al
        cmp ax, word ptr [0x500]
        mov word ptr es:[0x510], bx
        mov al, 0
        jne a2on
        inc al
a2on:
        pop bx
        pop es
        pop ds
        popf
        cmp al, 1
        ret
; AL = keyboard controller output port value (DF = A20 on, DD = off)
a20kbc:
        pushf
        cli
        push ax
        call kbwait
        mov al, 0xD1
        out 0x64, al
        call kbwait
        pop ax
        out 0x60, al
        call kbwait
        mov al, 0xFF
        out 0x64, al
        call kbwait
        popf
        ret
kbwait:
        push cx
        xor cx, cx
kbw1:
        out 0x80, al
        push ax
        in al, 0x64
        test al, 2
        pop ax
        jz kbw2
        loop kbw1
kbw2:
        pop cx
        ret

; ---------------------------------------------------------------- cache write-back check
; Time reads of B when they replace lines of A that were only read, then lines that were written.
dirtychk:
        mov dword ptr [{dclean}], 0
        mov dword ptr [{ddirty}], 0
        mov dword ptr [{dhit}], 0
        mov byte ptr [{slow}], 0
        mov word ptr [{dcnt}], 4
        mov dx, 0x4000
dclp:
        mov byte ptr [{op}], 0
        call opb
        call opa
        call timeb
        add dword ptr [{dclean}], eax
        call timeb
        add dword ptr [{dhit}], eax
        call opa
        mov byte ptr [{op}], 1
        call opa
        mov byte ptr [{op}], 0
        call timeb
        add dword ptr [{ddirty}], eax
        dec word ptr [{dcnt}]
        jnz dclp
        mov si, {S_DCLEAN}
        call puts
        mov eax, dword ptr [{dclean}]
        call dshow
        mov si, {S_DDIRTY}
        call puts
        mov eax, dword ptr [{ddirty}]
        call dshow
        mov si, {S_DHIT}
        call puts
        mov eax, dword ptr [{dhit}]
        call dshow
        mov si, {S_DUNKN}
        cmp byte ptr [{slow}], 0
        jne dcout
; hits must be at least 20% quicker than misses
        mov eax, dword ptr [{dhit}]
        lea eax, [eax+eax*4]
        mov ecx, dword ptr [{dclean}]
        shl ecx, 2
        cmp eax, ecx
        jae dcout
        mov eax, dword ptr [{ddirty}]
        shl eax, 3
        mov ecx, dword ptr [{dclean}]
        lea ecx, [ecx+ecx*8]
        mov si, {S_DWORKS}
        cmp eax, ecx
        jae dcout
        mov eax, dword ptr [{ddirty}]
        shl eax, 4
        mov ecx, dword ptr [{dclean}]
        mov edx, ecx
        shl ecx, 4
        add ecx, edx
        mov si, {S_DSAME}
        cmp eax, ecx
        jbe dcout
        mov si, {S_DUNSURE}
dcout:
        jmp puts
dshow:
        mov dword ptr [{sum}], eax
        mov eax, 256
        call putspeed
        jmp nl
timeb:
        cli
        call tstart
        call opb
        call tstop
        sti
        or eax, eax
        jnz tbok
        mov byte ptr [{slow}], 1
tbok:
        ret

; ---------------------------------------------------------------- chipset registers, only if agreed
regs:
        mov si, {S_ASK}
        call scronly
        mov ah, 0
        int 0x16
        or al, 0x20
        cmp al, 0x79
        mov si, {S_NOREG}
        jne puts
        mov si, {S_OKNL}
        call scronly
        mov byte ptr [{quiet}], 1
        mov dx, 0x24
        mov si, {S_R24}
        call regset
        mov dx, 0x23
        mov si, {S_R23}
        call regset
        call pci
        mov al, byte ptr [{redir}]
        mov byte ptr [{quiet}], al
        ret
; DX = data port, SI = heading. 256 registers; rows that read all 00 or all FF are only counted
regset:
        call puts
        mov word ptr [{n00}], 0
        xor bx, bx
rsrow:
        mov di, {row}
        mov cx, 16
        mov ah, 0xFF
        mov bh, 0
rsrd:
        pushf
        cli
        mov al, bl
        out 0x22, al
        out 0x80, al
        in al, dx
        out 0x80, al
        popf
        mov byte ptr [di], al
        and ah, al
        or bh, al
        inc di
        inc bl
        loop rsrd
        cmp ah, 0xFF
        jne rsn0
        inc byte ptr [{nFF}]
        jmp rsnx
rsn0:
        cmp bh, 0
        jne rsprt
        inc byte ptr [{n00}]
        jmp rsnx
rsprt:
        mov al, bl
        sub al, 16
        call puthex8
        mov al, 0x3A
        call putc
        mov di, {row}
        mov cx, 16
rspr:
        mov al, 0x20
        call putc
        mov al, byte ptr [di]
        call puthex8
        inc di
        loop rspr
        call nl
rsnx:
        or bl, bl
        jnz rsrow
left:
        mov si, {S_LEFT}
        call puts
        movzx eax, byte ptr [{n00}]
        call putdec
        mov si, {S_LEFT0}
        call puts
        movzx eax, byte ptr [{nFF}]
        call putdec
        mov si, {S_LEFTF}
        jmp puts

; ---------------------------------------------------------------- PCI: read only, through the PCI BIOS (INT 1Ah)
; every device on bus 0 gets one line; bridges, old devices without a class and extra functions get all 256 registers
pci:
        cmp byte ptr [{class}], 3
        jbe pcix
        pushad
        mov ax, 0xB101
        xor edx, edx
        xor edi, edi
        clc
        int 0x1A
        cld
        jc pcino
        or ah, ah
        jnz pcino
        cmp edx, 0x20494350
        jne pcino
        mov byte ptr [{pciok}], 1
pcino:
        popad
        cmp byte ptr [{pciok}], 0
        je pcix
        mov si, {S_PCI}
        call puts
        mov word ptr [{pdev}], 0
pcidev:
        xor di, di
        call pcird
        jc pcinx
        cmp cx, 0xFFFF
        je pcinx
        or cx, cx
        jz pcinx
; all 256 registers into the buffer
        xor di, di
pciall:
        call pcird
        jnc pcist
        mov ecx, 0xFFFFFFFF
pcist:
        mov dword ptr [di+{pbuf}], ecx
        add di, 4
        cmp di, 256
        jb pciall
        mov si, {S_PDEV}
        call puts
        mov al, byte ptr [{pdev}]
        shr al, 3
        call puthex8
        mov al, 0x2E
        call putc
        mov al, byte ptr [{pdev}]
        and al, 7
        call hexd
        mov si, {S_PID}
        call puts
        mov ax, word ptr [{pbuf}]
        call puthex16
        mov al, 0x3A
        call putc
        mov ax, word ptr [{pbuf}+2]
        call puthex16
        mov si, {S_PCLASS}
        call puts
        mov al, byte ptr [{pbuf}+11]
        call puthex8
        mov ax, word ptr [{pbuf}+9]
        call puthex16
        mov si, {S_PREV}
        call puts
        mov al, byte ptr [{pbuf}+8]
        call puthex8
        call nl
        test byte ptr [{pdev}], 7
        jnz pcidmp
        mov al, byte ptr [{pbuf}+11]
        cmp al, 6
        je pcidmp
        or al, al
        jnz pcinx
pcidmp:
        call pcirows
pcinx:
; functions 1-7 only when function 0 says there are more
        mov al, byte ptr [{pdev}]
        test al, 7
        jnz pcimf
        mov byte ptr [{pmulti}], 0
        mov di, 12
        call pcird
        jc pcimf
        cmp ecx, 0xFFFFFFFF
        je pcimf
        shr ecx, 16
        and cl, 0x80
        mov byte ptr [{pmulti}], cl
pcimf:
        mov al, byte ptr [{pdev}]
        cmp byte ptr [{pmulti}], 0
        jne pciinc
        or al, 7
pciinc:
        inc al
        mov byte ptr [{pdev}], al
        jnz pcidev
pcix:
        ret
; ECX = dword at register DI of device pdev on bus 0. CF = 1 when refused. Keeps the rest
pcird:
        pushad
        mov ax, 0xB10A
        xor bx, bx
        mov bl, byte ptr [{pdev}]
        movzx edi, di
        xor ecx, ecx
        clc
        int 0x1A
        cld
        jc pcirx
        cmp ah, 1
        cmc
        mov dword ptr [{pval}], ecx
pcirx:
        popad
        mov ecx, dword ptr [{pval}]
        ret
pcirows:
        mov word ptr [{n00}], 0
        xor bx, bx
prrow:
        lea di, [bx+{pbuf}]
        mov cx, 16
        mov ah, 0xFF
        mov dl, 0
prchk:
        mov al, byte ptr [di]
        and ah, al
        or dl, al
        inc di
        loop prchk
        cmp ah, 0xFF
        jne prn0
        inc byte ptr [{nFF}]
        jmp prnx
prn0:
        or dl, dl
        jnz prprt
        inc byte ptr [{n00}]
        jmp prnx
prprt:
        mov al, bl
        call puthex8
        mov al, 0x3A
        call putc
        lea di, [bx+{pbuf}]
        mov cx, 16
prpr:
        mov al, 0x20
        call putc
        mov al, byte ptr [di]
        call puthex8
        inc di
        loop prpr
        call nl
prnx:
        add bx, 16
        cmp bx, 256
        jb prrow
        jmp left
puthex16:
        push ax
        mov al, ah
        call puthex8
        pop ax
        jmp puthex8

; ---------------------------------------------------------------- save. Never replaces a file
save:
        mov si, {S_END}
        call puts
        mov byte ptr [{fname}+5], 0x31
svtry:
        mov ah, 0x5B
        xor cx, cx
        mov dx, {fname}
        int 0x21
        jnc svopen
        cmp ax, 0x50
        jne svbad
        inc byte ptr [{fname}+5]
        cmp byte ptr [{fname}+5], 0x39
        jbe svtry
        mov si, {S_FULL}
        jmp scronly
svopen:
        mov bx, ax
        call wrrpt
        pushf
        push ax
        mov ah, 0x3E
        int 0x21
        pop ax
        popf
        jc svbad
        cmp ax, cx
        jne svbad
        mov si, {S_SAVED}
        call scronly
        mov si, {fname}
        call scronly
        mov si, {S_POST}
        jmp scronly
svbad:
        mov si, {S_SVBAD}
        jmp scronly
; write the report to file handle BX. Returns AX = bytes written, CX = bytes wanted, carry = error
wrrpt:
        mov dx, 0x4000
        mov cx, word ptr [{rptr}]
        sub cx, dx
        mov ah, 0x40
        int 0x21
        ret

; ---------------------------------------------------------------- timer: PIT channel 2, mode 0
tstart:
        in al, 0x61
        and al, 0xFC
        out 0x61, al
        mov al, 0xB0
        out 0x43, al
        out 0x80, al
        xor al, al
        out 0x42, al
        out 0x80, al
        out 0x42, al
        out 0x80, al
        in al, 0x61
        and al, 0xFC
        or al, 1
        out 0x61, al
        ret
; EAX = ticks, 0 = overflowed
tstop:
        in al, 0x61
        mov bl, al
        and al, 0xFC
        out 0x61, al
        mov al, 0x80
        out 0x43, al
        out 0x80, al
        in al, 0x42
        mov ah, al
        out 0x80, al
        in al, 0x42
        xchg al, ah
        neg ax
        movzx eax, ax
        test bl, 0x20
        jz tsok
        xor eax, eax
tsok:
        ret

; ---------------------------------------------------------------- output: report buffer and screen
scronly:
        push word ptr [{rptr}]
        push word ptr [{quiet}]
        mov byte ptr [{quiet}], 0
        call puts
        pop word ptr [{quiet}]
        pop word ptr [{rptr}]
        ret
nl:
        mov si, {S_NL}
puts:
        push ax
putslp:
        mov al, byte ptr [si]
        inc si
        or al, al
        jz putsx
        call putc
        jmp putslp
putsx:
        pop ax
        ret
putc:
        pushad
        mov di, word ptr [{rptr}]
        cmp di, 0x9000
        jae pcscr
        mov byte ptr [di], al
        inc word ptr [{rptr}]
pcscr:
        cmp byte ptr [{quiet}], 0
        jne pcret
        mov ah, 0x0E
        mov bx, 7
        int 0x10
pcret:
        popad
        ret
puthex8:
        push ax
        push ax
        shr al, 4
        call hexd
        pop ax
        and al, 15
        call hexd
        pop ax
        ret
hexd:
        add al, 0x30
        cmp al, 0x3A
        jb hexd1
        add al, 7
hexd1:
        jmp putc
puthex32:
        mov cx, 4
ph32:
        rol eax, 8
        call puthex8
        loop ph32
        ret
; EAX in 9 columns
putdecw:
        pushad
        mov ebx, 10
        mov cx, 8
pw1:
        cmp eax, ebx
        jb pw2
        lea ebx, [ebx+ebx*4]
        add ebx, ebx
        dec cx
        jnz pw1
        jmp pw3
pw2:
        push ax
        mov al, 0x20
        call putc
        pop ax
        loop pw2
pw3:
        popad
putdec:
        pushad
        mov ebx, 10
        xor cx, cx
pd1:
        xor edx, edx
        div ebx
        push dx
        inc cx
        or eax, eax
        jnz pd1
pd2:
        pop ax
        add al, 0x30
        call putc
        loop pd2
        popad
        ret
=====DATA
S_TITLE str "BOARDRPT 1.6 - 386/486 board report (read-only)\r\n\r\n"
S_NOTE str "Note:        "
S_BDATE str "BIOS date:   "
S_BID str "BIOS ID:     "
S_BTXT str "BIOS text:   "
K_AWARD str "Award"
K_PHX str "Phoenix"
K_MR str "MR BIOS"
K_VER str "Ver: "
S_CPU str "CPU:         "
S_CLASS str "86 class"
S_NEWER str " or newer"
S_CYRIX str ", Cyrix type"
S_VEND str ", "
S_SIG str " "
S_ABOUT str ", about "
S_MHZ str " MHz"
S_ICACHE str "CPU cache:   "
S_ON str "on\r\n"
S_OFF str "off\r\n"
S_FPU str "Coprocessor: "
S_FPU4 str "FPU:         "
S_BUILTIN str "built in\r\n"
S_YES str "yes\r\n"
S_NONE str "none found\r\n"
S_CONV str "Memory:      "
S_EXT str " KB conventional + "
S_KBNL str " KB extended\r\n"
S_WAIT str "\r\nMeasuring...\r\n"
S_LADDER str "\r\nSpeed by block size, KB/s\r\n Block KB     Read    Write\r\n"
S_SLOW str " too slow"
S_NOEXT str " Larger blocks not tested: not enough usable extended memory.\r\n"
S_MHEAD str "\r\nMemory past a cache of up to "
S_MREAD str " KB, KB/s\r\n  Read                     "
S_MWRITE str "  Write                    "
S_MCOPY str "  Copy                     "
S_DCLEAN str "\r\nCache write-back check, KB/s\r\n  Read, replacing unchanged"
S_DDIRTY str "  Read, replacing changed  "
S_DHIT str "  Read again, from cache   "
S_DWORKS str "  Result: WORKS. Unchanged lines are not written back.\r\n"
S_DSAME str "  Result: NO DIFFERENCE. No working dirty bit, or a write-through cache.\r\n"
S_DUNSURE str "  Result: UNCLEAR, small difference.\r\n"
S_DUNKN str "  Result: CANNOT TELL. Cache off, missing, or too large for this test.\r\n"
S_ASK str "\r\nAlso list the chipset registers? No settings are changed, but the chipset must\r\nbe asked for each one. Normally harmless; a rare board might hang. (Y/N) "
S_OKNL str "Y\r\n"
S_NOREG str "\r\nChipset registers: skipped\r\n"
S_R24 str "\r\nRegisters, index port 22h, data port 24h\r\n"
S_R23 str "\r\nRegisters, index port 22h, data port 23h\r\n"
S_PCI str "\r\nPCI devices on bus 0, read through the PCI BIOS\r\n"
S_PDEV str "Device "
S_PID str "  ID "
S_PCLASS str "  class "
S_PREV str "  rev "
S_LEFT str "Rows left out: "
S_LEFT0 str " all 00, "
S_LEFTF str " all FF\r\n"
S_END str "\r\nEnd of report\r\n"
S_SAVED str "\r\nSaved as "
S_POST str ". Paste its text into the thread, with your board model, chip\r\nmarkings, memory speed and BIOS timing settings.\r\n"
S_FULL str "\r\nNOT SAVED: BOARD1.TXT to BOARD9.TXT already exist here.\r\n"
S_SVBAD str "\r\nNOT SAVED: could not write the file. Is the disk full or write-protected?\r\n"
S_NL str "\r\n"
S_NO386 str "Needs a 386 or better.\r\n"
S_V86 str "The CPU is in protected/V86 mode. Boot without EMM386, QEMM or Windows.\r\n"
S_WIN str "Windows is running. Boot to plain DOS.\r\n"
S_NOMEM str "Not enough free conventional memory (needs about 470 KB).\r\n"
fname str "BOARD1.TXT"
rptr dw 0
nchunk dw 0
lsize dw 0
op dw 0
dcnt dw 0
fpw dw 0
class db 0
cyrix db 0
slow db 0
quiet db 0
redir db 0
sum zero 4
dclean zero 4
ddirty zero 4
dhit zero 4
sig zero 4
feat zero 4
fam db 0
idok db 0
vend zero 13
row zero 16
bufseg zero 4
pbase zero 4
lbase zero 4
xpara zero 4
xms zero 4
pdist dw 0
xkb dw 0
xwant dw 0
xhand dw 0
xstate db 0
a20our db 0
fpin db 0
n00 db 0
nFF db 0
pciok db 0
pdev dw 0
pmulti db 0
pval zero 4
pbuf zero 256
gdtr dw 23
gdtb zero 4
gdt db 0,0,0,0,0,0,0,0,0xFF,0xFF,0,0,0,0x92,0xCF,0,0xFF,0xFF,0,0,0,0x92,0,0
