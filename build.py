"""Builds BOARDRPT.COM from boardrpt.asm. Needs: pip install keystone-engine. Branches are encoded here (fixed 16-bit forms); Keystone assembles everything else."""
import ast,re,struct,os
from keystone import *
here=os.path.dirname(os.path.abspath(__file__))
ks=Ks(KS_ARCH_X86,KS_MODE_16)
JCC=dict(jo=0,jno=1,jb=2,jc=2,jae=3,jnc=3,je=4,jz=4,jne=5,jnz=5,jbe=6,ja=7,js=8,jns=9,jl=12,jge=13,jle=14,jg=15)
DATA=0x1100
def build(src):
    text,_,data=src.partition('=====DATA')
    sym={};blob=bytearray()
    for ln in data.splitlines()[1:]:
        ln=ln.strip()
        if not ln or ln[0]==';':continue
        name,kind,val=ln.split(None,2)
        sym[name]=DATA+len(blob)
        if kind=='str': blob+=ast.literal_eval(val).encode('latin1')+b'\0'
        elif kind=='db': blob+=bytes(int(x,0) for x in val.split(','))
        elif kind=='dw': blob+=b''.join(struct.pack('<H',sym[x.strip()] if x.strip() in sym else int(x,0)) for x in val.split(','))
        elif kind=='zero': blob+=bytes(int(val,0))
        else: raise SystemExit('bad data '+ln)
    lines=[]
    for ln in text.splitlines():
        ln=ln.split(';')[0].strip()
        if ln: lines.append(ln)
    labels={}
    for p in (1,2):
        out=bytearray()
        for ln in lines:
            m=re.match(r'^(\w+):$',ln)
            here_=0x100+len(out)
            if m:
                if p==1 and m[1] in labels: raise SystemExit('dup label '+m[1])
                labels[m[1]]=here_;continue
            op,_,arg=ln.partition(' ');arg=arg.strip()
            if op in JCC or op in('call','jmp','loop','jcxz') and re.fullmatch(r'\w+',arg):
                t=labels.get(arg,here_) if p==1 else labels[arg]
                if op in('loop','jcxz'):
                    d=t-(here_+2)
                    if p==2 and not -128<=d<=127: raise SystemExit('range '+ln)
                    out+=bytes([0xE2 if op=='loop' else 0xE3,d&255])
                elif op in JCC: out+=bytes([0x0F,0x80+JCC[op]])+struct.pack('<H',(t-(here_+4))&65535)
                else: out+=bytes([0xE8 if op=='call' else 0xE9])+struct.pack('<H',(t-(here_+3))&65535)
                continue
            if op=='ret' and not arg: out+=b'\xc3';continue
            s=re.sub(r'\{(\w+)\}',lambda m:'0x%x'%(sym[m[1]] if m[1] in sym else labels.get(m[1],0x1234)),ln)
            try: out+=bytes(ks.asm(s,here_)[0])
            except Exception as e: raise SystemExit('ASM %r: %s'%(s,e))
    if 0x100+len(out)>DATA: raise SystemExit('code too big')
    return bytes(out)+bytes(DATA-0x100-len(out))+bytes(blob),labels,sym,len(out)
if __name__=='__main__':
    img,l,s,n=build(open(os.path.join(here,'boardrpt.asm')).read())
    open(os.path.join(here,'BOARDRPT.COM'),'wb').write(img);print('code',n,'total',len(img))
