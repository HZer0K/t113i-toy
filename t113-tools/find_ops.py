import struct
path=r"D:/APP/LYNX/app-0.1.0-rc.17-639332700788616839/bin/openixcli.exe"
d=open(path,'rb').read()
e=struct.unpack_from('<I', d, 0x3c)[0]; coff=e+4
machine, nsec, ts, ptrsym, nsym, optsz, chars = struct.unpack_from('<HHIIIHH', d, coff)
opt=coff+20; imagebase=struct.unpack_from('<Q',d,opt+24)[0]
dd_off=opt+112
dirs=[struct.unpack_from('<II', d, dd_off+8*i) for i in range(16)]
sec_off=opt+optsz; secs=[]
for i in range(nsec):
    name=d[sec_off+40*i:sec_off+40*i+8].rstrip(b'\0').decode()
    vsize, va, rawsz, rawptr, p1,p2,nrel,nln,ch = struct.unpack_from('<IIIIIIHHI', d, sec_off+40*i+8)
    secs.append((name, va, vsize, rawptr, rawsz, ch))
def va2off(va):
    if va>=imagebase: va-=imagebase
    for name,sva,vsize,rawptr,rawsz,ch in secs:
        if sva<=va<sva+max(vsize,rawsz): return rawptr+(va-sva)
def off2va(off):
    for name,sva,vsize,rawptr,rawsz,ch in secs:
        if rawptr<=off<rawptr+rawsz: return imagebase+sva+(off-rawptr)
imp_rva,_=dirs[1]; off=va2off(imagebase+imp_rva); imports={}
while True:
    ilt,ts2,fwd,name_rva,iat=struct.unpack_from('<IIIII',d,off)
    if ilt==0 and name_rva==0: break
    dll=d[va2off(imagebase+name_rva):].split(b'\0')[0].decode()
    t_off=va2off(imagebase+(ilt if ilt else iat)); k=0
    while True:
        v=struct.unpack_from('<Q',d,t_off+8*k)[0]
        if v==0: break
        nm = f'ord_{v&0xffff}' if v&(1<<63) else d[va2off(imagebase+(v-0)) - 0 + 0:].split(b'\0')[0].decode() if False else (f'ord_{v&0xffff}' if v&(1<<63) else d[va2off(v)+2:].split(b'\0')[0].decode())
        imports[imagebase+iat+8*k]=(dll,nm); k+=1
    off+=20
text=[s for s in secs if s[0]=='.text'][0]
tlo,thi=imagebase+text[1], imagebase+text[1]+text[2]
def classify(func_va, n=0x500):
    o=va2off(func_va)
    if o is None: return None
    hits={'libusb':0,'setupapi':0,'k32':0}
    seg=d[o:o+n]
    for p in range(0,len(seg)-4):
        disp=struct.unpack_from('<i',seg,p)[0]
        tgt=func_va+p+4+disp
        info=imports.get(tgt)
        if info:
            dll,nm=info
            if 'libusb' in dll: hits['libusb']+=1
            elif 'setupapi' in dll: hits['setupapi']+=1
            elif nm in ('DeviceIoControl','CreateFileA','CreateFileW','ReadFile','WriteFile'): hits['k32']+=1
    return hits
# candidate tables in .rdata
rd=[s for s in secs if s[0]=='.rdata'][0]
rva, vsz = rd[1], rd[2]
start=va2off(imagebase+rva); region=d[start:start+vsz]
cands=[]
for i in range(0, len(region)-64, 8):
    vals=struct.unpack_from('<8Q', region, i)
    if all(tlo<=v<thi for v in vals):
        # ensure surrounding entries are not text ptrs (table boundary approx)
        prev=struct.unpack_from('<Q',region,i-8)[0] if i>=8 else 0
        nxt=struct.unpack_from('<Q',region,i+64)[0] if i+72<=len(region) else 0
        cands.append((imagebase+rva+i, vals, (tlo<=prev<thi), (tlo<=nxt<thi)))
print('candidates:', len(cands))
for va, vals, prevtxt, nexttxt in cands:
    if prevtxt or nexttxt: continue
    classes=[classify(v) for v in vals]
    tot={'libusb':0,'setupapi':0,'k32':0}
    for c in classes:
        if c:
            for k in tot: tot[k]+=c[k]
    if tot['libusb'] or tot['setupapi'] or tot['k32']:
        print(f'table @ {va:#x} off={va-imagebase:#x} totals={tot}')
        for v,c in zip(vals,classes):
            print(f'   fn {v:#x} {c}')
