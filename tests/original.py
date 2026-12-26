import json, runpy, subprocess, tempfile
from pathlib import Path
root=Path(__file__).resolve().parents[1]
ref=json.loads((root/'recovered/original-353.json').read_text())
binary=next((root/'layout').rglob('fanqiefn.dylib'))
assert runpy.run_path(str(root/'tools/recover-objc.py'))['parse'](binary.read_bytes())==ref
classes={c['name']:c for c in ref['classes']}
assert len(classes)==17 and all(c['superclass'] for c in classes.values())
assert sum(len(c['methods']) for c in classes.values())==201
for c in classes.values():
    for m in c['methods']:
        assert m['types'] and m['selector'].isascii()
assert classes['FNGlassSettingsCard']['superclass']=='UIView'
assert classes['FNNativeHomeTabBar']['superclass']=='UITabBar'
owner=classes['FNWeakPlaybackOwner']
with tempfile.TemporaryDirectory() as tmp:
    f=Path(tmp)/'Foundation/Foundation.h';f.parent.mkdir();f.write_text('@interface NSObject\n@end\n')
    cmd=['clang','-target','arm64-apple-ios15.0','-fobjc-arc','-fblocks','-Werror','-I',tmp,str(root/'Original/FNWeakPlaybackOwner.m')]
    ir=subprocess.check_output(cmd+['-S','-emit-llvm','-o','-'],text=True)
    for m in owner['methods']:
        assert '[FNWeakPlaybackOwner '+m['selector']+']' in ir and m['types'] in ir
    assert owner['properties'][0]['attributes'] in ir
    for op in ('loadWeakRetained','storeWeak','destroyWeak'):
        assert 'llvm.objc.'+op in ir
    subprocess.run(cmd+['-c','-o',tmp+'/owner.o'],check=True)
print('Original metadata, property, selectors, ARC and arm64 object OK')
with tempfile.TemporaryDirectory() as tmp:
    cmd=['clang','-target','arm64-apple-ios15.0','-fobjc-arc','-fblocks','-Werror','-I',str(root/'tests/stubs'),str(root/'Original/FNGlassSettingsCard.m')]
    ir=subprocess.check_output(cmd+['-S','-emit-llvm','-o','-'],text=True)
    for m in classes['FNGlassSettingsCard']['methods']:
        assert '[FNGlassSettingsCard '+m['selector']+']' in ir and m['types'] in ir, m
    subprocess.run(cmd+['-c','-o',tmp+'/card.o'],check=True)
print('Settings card: four selectors, encodings and arm64 object OK')
with tempfile.TemporaryDirectory() as tmp:
    cmd=['clang','-target','arm64-apple-ios15.0','-fobjc-arc','-fblocks','-Werror','-I',str(root/'tests/stubs'),str(root/'Original/FNGlassPreviewView.m')]
    ir=subprocess.check_output(cmd+['-S','-emit-llvm','-o','-'],text=True)
    for m in classes['FNGlassPreviewView']['methods']:
        assert '[FNGlassPreviewView '+m['selector']+']' in ir and m['types'] in ir, m
    for v in classes['FNGlassPreviewView']['ivars']:
        assert 'FNGlassPreviewView.'+v['name'] in ir
    subprocess.run(cmd+['-c','-o',tmp+'/preview.o'],check=True)
print('Preview: selectors, encodings, ivar names and arm64 object OK')
for name in ['FNBackdropActionDelegate','FNLegacyGlassView','FNNativeHomeTabBar','FNNativeTabBarBridge','FNLegacyLensGestureHandler']:
    with tempfile.TemporaryDirectory() as tmp:
        cmd=['clang','-target','arm64-apple-ios15.0','-fobjc-arc','-fblocks','-Werror','-I',str(root/'tests/stubs'),str(root/'Original'/(name+'.m'))]
        ir=subprocess.check_output(cmd+['-S','-emit-llvm','-o','-'],text=True)
        for m in classes[name]['methods']:
            assert '['+name+' '+m['selector']+']' in ir and m['types'] in ir, m
        for v in classes[name]['ivars']:
            assert name+'.'+v['name'] in ir
        subprocess.run(cmd+['-c','-o',tmp+'/class.o'],check=True)
        print(name,'metadata and arm64 object OK')
