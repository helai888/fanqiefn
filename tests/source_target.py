import plistlib,runpy,subprocess,tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
export=runpy.run_path(str(root/'tools/source_target.py'))['export']
with tempfile.TemporaryDirectory() as temp:
    tmp=Path(temp); out=tmp/'dev11.1'; sources=export(out)
    try:export(out)
    except FileExistsError:pass
    else:raise AssertionError('overwrote existing tree')
    assert list(out.rglob('*.plist'))==[out/'fanqiefn.plist']
    assert plistlib.loads((out/'fanqiefn.plist').read_bytes())['Filter']['Bundles']==['com.dragon.read']
    assert not (out/'layout').exists() and not list(out.rglob('*.dylib'))
    mk=(out/'Makefile').read_text()
    assert mk.count('TWEAK_NAME')==1 and 'TWEAK_NAME := fanqiefn\n' in mk
    assert 'fanqiefnIcons' not in mk and '-DFN_SOURCE_TARGET=1' in mk
    assert len(sources)==11 and set(sources)=={str(f.relative_to(out)) for f in out.rglob('*.m')}
    assert 'fanqiefn_FILES := '+' '.join(sources)+'\n' in mk
    (tmp/'Foundation').mkdir(); (tmp/'Foundation/Foundation.h').write_text('@interface NSObject\n@end\n')
    for source in sources[1:]:
        obj=tmp/(Path(source).stem+'.o')
        subprocess.run(['clang','-target','arm64-apple-ios15.0','-DFN_SOURCE_TARGET=1','-fobjc-arc','-fblocks','-Werror','-I',tmp,'-I',root/'tests/stubs','-c',out/source,'-o',obj],check=True)
        assert obj.read_bytes()[:8]==bytes.fromhex('cffaedfe0c000001')
    print('One target, one filter, 11 source units; 10 arm64 objects with stubs. Icons.m and linking require iOS SDK.')
