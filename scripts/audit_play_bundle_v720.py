#!/usr/bin/env python3
"""Check every packaged 64-bit ELF PT_LOAD segment; not a runtime test."""
import struct,sys,zipfile,re

def alignments(raw):
    if len(raw)<64 or raw[:4]!=b'\x7fELF' or raw[4]!=2 or raw[5] not in (1,2):
        raise ValueError('Invalid ELF64')
    endian='<' if raw[5]==1 else '>'
    phoff=struct.unpack_from(endian+'Q',raw,32)[0]
    entsize,count=struct.unpack_from(endian+'HH',raw,54)
    if entsize<56 or count==0 or phoff+entsize*count>len(raw):
        raise ValueError('Invalid ELF program headers')
    result=[]
    for i in range(count):
        start=phoff+entsize*i
        typ,_,offset,vaddr,_,_,_,alignment=struct.unpack_from(endian+'IIQQQQQQ',raw,start)
        if typ==1:
            if (offset-vaddr)%16384: raise ValueError('PT_LOAD offset not congruent to virtual address at 16 KiB')
            result.append(alignment)
    if not result:raise ValueError('No loadable segment')
    return result

def audit(path):
    errors=[];n=0;abis=set()
    with zipfile.ZipFile(path) as z:
        for name in z.namelist():
            m=re.fullmatch(r'[^/]+/lib/(arm64-v8a|x86_64)/[^/]+\.so',name)
            if not m:continue
            abis.add(m[1]);n+=1
            try:
                with z.open(name) as f:
                    header=f.read(64)
                    if len(header)<64 or header[5] not in (1,2):raise ValueError('Invalid ELF header')
                    end='<' if header[5]==1 else '>'
                    phoff=struct.unpack_from(end+'Q',header,32)[0];size,count=struct.unpack_from(end+'HH',header,54)
                    endoff=phoff+size*count
                    if endoff>1024*1024:raise ValueError('Program headers exceed audit limit')
                    raw=header+f.read(max(0,endoff-64))
                values=alignments(raw)
                if min(values)<16384 or any(a&(a-1) for a in values):raise ValueError(f'PT_LOAD alignment {min(values)} bytes')
            except (ValueError,struct.error) as exc:errors.append(f'{name}: {exc}')
    if 'arm64-v8a' not in abis:errors.append('No arm64-v8a libraries found')
    return n,errors

if __name__=='__main__':
    n,errors=audit(sys.argv[1])
    print(f'V720 AAB ELF audit: {n} 64-bit libraries; {len(errors)} failures')
    for error in errors:print(error)
    if errors:sys.exit(1)
