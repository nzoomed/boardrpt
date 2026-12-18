; UMCBITS - looks for unknown UM82C481 register bits that change the cache (UMC 480 chipset only).
; Usage: UMCBITS 92   or   UMCBITS 92 5  (start at bit 5)
; For each unknown bit: empty the cache, flip the bit, time reads past the cache, check data,
; empty the cache, put the bit back. Run from a floppy with the hard disks unplugged.
        cld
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
        jnz inv86
        mov si, {S_TITLE}
        call puts
; UMC 480: register 90h must read as a chip version, 92h must not read FF
        mov al, 0x90
        call rdreg
        mov byte ptr [{ver}], al
        cmp al, 0xFF
        je notumc
        cmp al, 0x0F
        ja notumc
        mov al, 0x92
        call rdreg
        cmp al, 0xFF
        je notumc
        mov ax, cs
        add ax, 0x1000
        mov word ptr [{bufseg}], ax
        mov bx, word ptr [2]
        sub bx, ax
        jb nomem
        cmp bx, 0x5000
        jb nomem
; command line: register in hex, optional first bit
        mov si, 0x81
        call skipsp
        call gethex
        jc usage
        mov byte ptr [{reg}], al
        mov di, {MASKS}
fmask:
        mov ax, word ptr [di]
        or ax, ax
        jz usage
        add di, 2
        cmp al, byte ptr [{reg}]
        jne fmask
        mov byte ptr [{mask}], ah
        call skipsp
        mov byte ptr [{first}], 0
        lodsb
        sub al, 0x30
        cmp al, 7
        ja nofirst
        mov byte ptr [{first}], al
nofirst:
        mov si, {S_WARN}
        call puts
        mov ah, 0
        int 0x16
        or al, 0x20
        cmp al, 0x79
        jne quit
; checksum of the program itself, to spot stray writes
        call codesum
        mov dword ptr [{csum}], eax
        call fillab
        mov si, {S_REG}
        call puts
        mov al, byte ptr [{reg}]
        call puthex8
        mov si, {S_NOW}
        call puts
        mov al, byte ptr [{reg}]
        call rdreg
        mov byte ptr [{orig}], al
        call puthex8
        mov si, {S_VER}
        call puts
        mov al, byte ptr [{ver}]
        call puthex8
        mov si, {S_HEAD}
        call puts
; two baseline runs with nothing changed
        mov byte ptr [{bit}], 0xFF
        call trial
        call trial
        mov cl, byte ptr [{first}]
bitlp:
        mov byte ptr [{bit}], cl
        mov al, 1
        shl al, cl
        test al, byte ptr [{mask}]
        jz bitnx
        push cx
        call trial
        pop cx
bitnx:
        inc cl
        cmp cl, 8
        jb bitlp
        mov si, {S_DONE}
        call puts
quit:
        mov ax, 0x4C00
        int 0x21
usage:
        mov si, {S_USAGE}
        jmp die
notumc:
        mov si, {S_NOTUMC}
        jmp die
no386:
        mov si, {S_NO386}
        jmp die
inv86:
        mov si, {S_V86}
        jmp die
nomem:
        mov si, {S_NOMEM}
die:
        call puts
        mov ax, 0x4C01
        int 0x21

; ---------------------------------------------------------------- one trial: bit = FF for no change
trial:
        mov al, byte ptr [{orig}]
        mov cl, byte ptr [{bit}]
        cmp cl, 0xFF
        je trnew
        mov ah, 1
        shl ah, cl
        xor al, ah
trnew:
        mov byte ptr [{newv}], al
; show the line start before anything can hang
        mov al, 0x20
        call putc
        mov al, byte ptr [{bit}]
        cmp al, 0xFF
        jne trbit
        mov al, 0x2D
        call putc
        jmp trb2
trbit:
        add al, 0x30
        call putc
trb2:
        mov si, {S_SP4}
        call puts
        mov al, byte ptr [{newv}]
        call puthex8
        mov si, {S_SP4}
        call puts
; the register and value stay in BP: between emptying the cache and the switch, nothing is
; written to memory, so a bit that turns the cache off cannot leave stale copies behind
        mov al, byte ptr [{reg}]
        mov ah, byte ptr [{newv}]
        mov bp, ax
        cli
        call flush
        mov ax, bp
        out 0x22, al
        out 0x80, al
        mov al, ah
        out 0x24, al
        out 0x80, al
        mov al, byte ptr [{reg}]
        call rdreg
        mov byte ptr [{back}], al
; reads of B that replace unchanged lines of A
        mov byte ptr [{op}], 0
        call opb
        call opa
        call timeb
        mov dword ptr [{tclean}], eax
; B again, from the cache
        call timeb
        mov dword ptr [{thit}], eax
; read A into the cache, write it with the same values, then read B.
; The cache only takes in lines on reads, so A must be read before the writes can reach it.
        call opa
        mov ax, word ptr [{bufseg}]
        call fillseg
        call timeb
        mov dword ptr [{tdirty}], eax
        call checkab
        mov dword ptr [{err1}], eax
; put the register back, with the cache emptied on both sides
        mov al, byte ptr [{reg}]
        mov ah, byte ptr [{orig}]
        mov bp, ax
        call flush
        mov ax, bp
        out 0x22, al
        out 0x80, al
        mov al, ah
        out 0x24, al
        out 0x80, al
        call flush
        call checkab
        mov dword ptr [{err2}], eax
        call codesum
        sub eax, dword ptr [{csum}]
        mov dword ptr [{cbad}], eax
        mov al, byte ptr [{reg}]
        call rdreg
        mov byte ptr [{rest}], al
        sti
        mov al, byte ptr [{back}]
        call puthex8
        mov eax, dword ptr [{tclean}]
        call speed
        mov eax, dword ptr [{tdirty}]
        call speed
        mov eax, dword ptr [{thit}]
        call speed
        mov si, {S_SP2}
        call puts
; result
        mov al, byte ptr [{back}]
        cmp al, byte ptr [{newv}]
        je trstuck
        mov si, {S_FIXED}
        jmp trsay
trstuck:
        mov eax, dword ptr [{err1}]
        or eax, dword ptr [{err2}]
        or eax, dword ptr [{cbad}]
        jz trok
        mov si, {S_BAD}
        call puts
        mov eax, dword ptr [{err1}]
        add eax, dword ptr [{err2}]
        call putdec
        mov si, {S_BAD2}
        call puts
        mov si, {S_STOP}
        call puts
        mov ax, 0x4C02
        int 0x21
trok:
        mov si, {S_OK}
trsay:
        call puts
        mov al, byte ptr [{rest}]
        cmp al, byte ptr [{orig}]
        je trret
        mov si, {S_NOREST}
        call puts
        mov ax, 0x4C03
        int 0x21
trret:
        jmp nl

; ---------------------------------------------------------------- memory
; read 256K from block A on: every cache line is replaced, so changed lines go back to memory
flush:
        mov byte ptr [{op}], 0
        mov ax, word ptr [{bufseg}]
        mov bx, 4
fllp:
        push ax
        push bx
        mov dx, 0x4000
        call opblk
        pop bx
        pop ax
        add ax, 0x1000
        dec bx
        jnz fllp
        ret
opa:
        mov ax, word ptr [{bufseg}]
        jmp opblk
opb:
        mov ax, word ptr [{bufseg}]
        add ax, 0x4000
; AX = segment, DX = dwords, reads
opblk:
        mov dx, 0x4000
        mov cx, dx
        push ds
        mov ds, ax
        xor si, si
        rep lodsd
        pop ds
        ret
; EAX = ticks for reading B
timeb:
        call tstart
        call opb
        call tstop
        ret
; AX = segment: each dword holds its own address mixed with a constant
fillseg:
        push es
        mov es, ax
        movzx ebx, ax
        shl ebx, 4
        xor di, di
        mov cx, 0x4000
fslp:
        mov eax, ebx
        xor eax, 0xA5C3F00F
        stosd
        add ebx, 4
        loop fslp
        pop es
        ret
fillab:
        mov ax, word ptr [{bufseg}]
        call fillseg
        mov ax, word ptr [{bufseg}]
        add ax, 0x4000
        jmp fillseg
; EAX = wrong dwords in A and B
checkab:
        xor edx, edx
        mov ax, word ptr [{bufseg}]
        call chkseg
        mov ax, word ptr [{bufseg}]
        add ax, 0x4000
        call chkseg
        mov eax, edx
        ret
chkseg:
        push ds
        mov ds, ax
        movzx ebx, ax
        shl ebx, 4
        xor si, si
        mov cx, 0x4000
cklp:
        lodsd
        xor eax, 0xA5C3F00F
        cmp eax, ebx
        je ckok
        inc edx
ckok:
        add ebx, 4
        loop cklp
        pop ds
        ret
; EAX = sum of the program's code and fixed text
codesum:
        xor eax, eax
        xor ebx, ebx
        mov si, 0x100
cslp:
        mov bl, byte ptr [si]
        add eax, ebx
        rol eax, 1
        inc si
        cmp si, {S_TITLE}
        jb cslp
        ret

; ---------------------------------------------------------------- chipset
rdreg:
        pushf
        cli
        out 0x22, al
        out 0x80, al
        in al, 0x24
        out 0x80, al
        popf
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
; EAX = ticks for 64 KB -> KB/s in 9 columns
speed:
        or eax, eax
        jz spslow
        mov ecx, eax
        mov eax, 64
        mov edx, 1193182
        mul edx
        div ecx
        jmp putdecw
spslow:
        mov si, {S_SLOW}
        jmp puts

; ---------------------------------------------------------------- command line
skipsp:
        cmp byte ptr [si], 0x20
        jne sksx
        inc si
        jmp skipsp
sksx:
        ret
; two hex digits at SI -> AL, carry if not
gethex:
        call hexdig
        jc ghx
        mov ah, al
        call hexdig
        jc ghx
        shl ah, 4
        or al, ah
        clc
ghx:
        ret
hexdig:
        lodsb
        or al, 0x20
        sub al, 0x30
        cmp al, 9
        jbe hdok
        sub al, 0x31
        cmp al, 5
        ja hdbad
        add al, 10
hdok:
        clc
        ret
hdbad:
        stc
        ret

; ---------------------------------------------------------------- output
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
        mov ah, 0x0E
        mov bx, 7
        int 0x10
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
S_TITLE str "UMCBITS 1.1 - looks for unknown cache bits on the UMC 480 chipset\r\n\r\n"
S_USAGE str "Type UMCBITS and a register: 92 93 94 95 96 97 98 99 9C 9E\r\nOnly bits with no known use are tried. Add a bit number to start part-way, e.g. UMCBITS 92 5\r\n"
S_NOTUMC str "No UMC 480 chipset found. Nothing was changed.\r\n"
S_NO386 str "Needs a 386 or better.\r\n"
S_V86 str "Will not run under EMM386, QEMM or Windows. Start from a plain DOS floppy.\r\n"
S_NOMEM str "Needs about 400 KB of free memory. Start from a plain DOS floppy.\r\n"
S_WARN str "This changes chipset settings that nobody has documented. The PC may hang:\r\nif it does, switch off, wait, and start again. Use a floppy and UNPLUG THE\r\nHARD DISKS first, as a bad bit could damage files. Nothing is saved.\r\nRestart the PC when it finishes. Go ahead? (Y/N) "
S_REG str "\r\n\r\nRegister "
S_NOW str "h now "
S_VER str "h, chip version (90h) "
S_HEAD str "h\r\n\r\nPast the cache, KB/s:  after reads / after writes / from cache\r\n bit value  back     reads    writes     cache\r\n"
S_SP4 str "    "
S_SP2 str "  "
S_SLOW str "     slow"
S_FIXED str "fixed"
S_OK str "ok"
S_BAD str "DATA WRONG ("
S_BAD2 str ")\r\n"
S_STOP str "\r\nStopped. Take a photo, then switch off before using the PC.\r\n"
S_NOREST str "\r\nCOULD NOT PUT THE REGISTER BACK. Switch off before using the PC.\r\n"
S_DONE str "\r\nFinished. Take a photo, then restart the PC.\r\n"
S_NL str "\r\n"
MASKS db 0x92,0xF8,0x93,0xA0,0x94,0xFF,0x95,0xFF,0x96,0xFF,0x97,0x03,0x98,0xFF,0x99,0xFF,0x9C,0xFF,0x9E,0xFF,0,0
reg db 0
mask db 0
first db 0
ver db 0
orig db 0
newv db 0
back db 0
rest db 0
bit db 0
op db 0
bufseg dw 0
csum dw 0,0
tclean dw 0,0
thit dw 0,0
tdirty dw 0,0
err1 dw 0,0
err2 dw 0,0
cbad dw 0,0
