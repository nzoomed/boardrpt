"""Builds UMCBITS.COM from umcbits.asm with the assembler in ../build.py. Needs: pip install keystone-engine."""
import os,importlib.util
here=os.path.dirname(os.path.abspath(__file__))
sp=importlib.util.spec_from_file_location('b',os.path.join(here,'..','build.py'));b=importlib.util.module_from_spec(sp);sp.loader.exec_module(b)
b.DATA=0x800
img,l,s,n=b.build(open(os.path.join(here,'umcbits.asm')).read())
open(os.path.join(here,'UMCBITS.COM'),'wb').write(img);print('code',n,'total',len(img))
