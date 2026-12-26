#!/usr/bin/env python3
"""Recover Objective-C class and method metadata from the original Mach-O."""
from __future__ import annotations
import argparse, json, struct
from pathlib import Path

def u32(b,o): return struct.unpack_from('<I',b,o)[0]
def u64(b,o): return struct.unpack_from('<Q',b,o)[0]
def cstr(b,o):
    if not o or o>=len(b): return ''
    e=b.find(b'\0',o); return b[o:e if e>=0 else len(b)].decode('utf-8','replace')
def slice_arm64(blob):
    if blob[:4] != b'\xca\xfe\xba\xbe': return blob
    count=struct.unpack_from('>I',blob,4)[0]
    for i in range(count):
        cpu,sub,off,size,_=struct.unpack_from('>5I',blob,8+i*20)
        if cpu==0x100000c and sub==0:
            return blob[off:off+size]
    raise ValueError('arm64 slice missing')
def parse(blob):
    b=slice_arm64(blob)
    ncmds=u32(b,16); cmd=32; sections=[]; dylibs=[]; imports=[]; chained=False
    for _ in range(ncmds):
        typ,size=struct.unpack_from('<II',b,cmd)
        if typ==0x19:
            seg=b[cmd+8:cmd+24].split(b'\0')[0].decode()
            count=u32(b,cmd+64)
            for i in range(count):
                q=cmd+72+i*80
                name=b[q:q+16].split(b'\0')[0].decode()
                addr,sz,offv=struct.unpack_from('<QQI',b,q+32)
                sections.append(dict(name=name,addr=addr,size=sz,off=offv,segment=seg))
        elif typ==0x80000034:  # LC_DYLD_CHAINED_FIXUPS, arm64 3.5.3
            f=u32(b,cmd+8)
            version,starts,table,names,n,fmt,compressed=struct.unpack_from('<7I',b,f)
            a=f+starts
            offsets=struct.unpack_from('<%dI'%u32(b,a),b,a+4)
            formats={struct.unpack_from('<H',b,a+k+6)[0] for k in offsets if k}
            if formats!={6} or version or compressed or fmt!=1:
                raise ValueError('unsupported chained pointer or import format')
            chained=True
            imports=[cstr(b,f+names+(u32(b,f+table+4*i)>>9)) for i in range(n)]
        elif typ==12:  # LC_LOAD_DYLIB; LC_ID_DYLIB is the module itself
            off=u32(b,cmd+8)
            dylibs.append(b[cmd+off:cmd+size].split(b'\0')[0].decode())
        cmd+=size
    def file_offset(addr):
        if chained:
            if addr>>63:return None
            addr &= (1<<36)-1  # DYLD_CHAINED_PTR_64_OFFSET, image base zero
        for x in sections:
            if x['addr']<=addr<x['addr']+x['size']:return x['off']+addr-x['addr']
        return None
    def ptr(at):
        if at is None or at<0 or at+8>len(b):return None
        return file_offset(u64(b,at))
    def string_at(at):
        off=ptr(at)
        return cstr(b,off) if off is not None else ''
    def methods(list_off):
        out=[]
        if list_off is None or list_off+8>len(b):return out
        raw,count=u32(b,list_off),u32(b,list_off+4)
        rel=bool(raw&0x80000000); size=max(raw&0xfffc,12 if rel else 24)
        if count>10000:return out
        for j in range(count):
            q=list_off+8+j*size
            if q+size>len(b):break
            if rel:
                def r(at):
                    v=struct.unpack_from('<i',b,at)[0]
                    return file_offset(at+v)
                no,to=r(q),r(q+4)
                sel=cstr(b,file_offset(u64(b,no))) if no is not None else ''
                typ=cstr(b,to) if to is not None else ''
                imp=struct.unpack_from('<i',b,q+8)[0]
            else:
                sel=string_at(q);typ=string_at(q+8);imp=u64(b,q+16)
            if sel:out.append(dict(selector=sel,types=typ,imp=hex(imp)))
        return out
    def list_entries(at,default_size):
        if at is None or at+8>len(b):return 0,0,default_size
        raw,count=u32(b,at),u32(b,at+4)
        rel=bool(raw&0x80000000);size=raw&0x7fffffff
        return count,rel,max(size,8 if rel else default_size)
    def class_info(class_off):
        data=u64(b,class_off+32)&~0x7; ro=file_offset(data)
        if ro is None:return None
        name=cstr(b,file_offset(u64(b,ro+24)))
        superclass=ptr(class_off+8)
        parent=''
        binding=u64(b,class_off+8)
        if chained and binding>>63:
            symbol=imports[binding&0xffffff]
            if symbol.startswith('_OBJC_CLASS_$_'):parent=symbol.split('$_',1)[1]
        if superclass is not None and superclass+40<=len(b):
            pro=file_offset(u64(b,superclass+32)&~0x7)
            if pro is not None:parent=cstr(b,file_offset(u64(b,pro+24)))
        ml=ptr(ro+32); instance=methods(ml)
        # The class object's isa is its metaclass; its method list holds class methods.
        meta=ptr(class_off)
        class_data=file_offset(u64(b,meta+32)&~0x7) if meta is not None and meta+40<=len(b) else None
        class_methods=methods(ptr(class_data+32)) if class_data is not None else []
        ivars=[]; io=ptr(ro+48)
        count,rel,step=list_entries(io,32)
        if count<10000 and io is not None:
            for i in range(count):
                q=io+8+i*step
                if q+step>len(b):break
                if rel:
                    def rr(at):
                        v=struct.unpack_from('<i',b,at)[0]
                        return file_offset(at+v)
                    no,to=rr(q+4),rr(q+8)
                    nm=cstr(b,no) if no is not None else '';typ=cstr(b,to) if to is not None else ''
                else:
                    nm=string_at(q+8);typ=string_at(q+16)
                if nm:ivars.append(dict(name=nm,types=typ))
        props=[]; po=ptr(ro+64)
        count,rel,step=list_entries(po,16)
        if count<10000 and po is not None:
            for i in range(count):
                q=po+8+i*step
                if q+step>len(b):break
                if rel:
                    def rr(at):
                        v=struct.unpack_from('<i',b,at)[0]
                        return file_offset(at+v)
                    no,ao=rr(q),rr(q+4)
                else:no,ao=ptr(q),ptr(q+8)
                nm=cstr(b,no) if no is not None else '';attrs=cstr(b,ao) if ao is not None else ''
                if nm:props.append(dict(name=nm,attributes=attrs))
        return dict(name=name,superclass=parent,methods=instance,class_methods=class_methods,ivars=ivars,properties=props)
    cl=next(x for x in sections if x['name']=='__objc_classlist')
    classes=[]
    for i in range(0,cl['size'],8):
        co=file_offset(u64(b,cl['off']+i))
        if co is None:continue
        info=class_info(co)
        if info and info['name']:classes.append(info)
    return dict(architecture='arm64',classes=classes,dependencies=dylibs,sections=sections)
def main():
 p=argparse.ArgumentParser();p.add_argument('binary',type=Path);p.add_argument('-o','--output',type=Path,required=True);a=p.parse_args();r=parse(a.binary.read_bytes());a.output.write_text(json.dumps(r,ensure_ascii=False,indent=2)+'\n');print('classes',len(r['classes']),'methods',sum(len(x['methods']) for x in r['classes']),'dependencies',len(r['dependencies']))
if __name__=='__main__':main()
