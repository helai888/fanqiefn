"""Compare Clang's parsed selectors with saved metadata, without an iOS SDK."""
import json
import subprocess
import sys
import tempfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root / 'tools'))
from generate_headers import declaration, headers

for path, text in headers():
    assert path.read_text() == text, f'Regenerate {path}'
for bad in ('v16@0:8', 'v24@0:8x16'):
    try:
        declaration({'selector': 'test:', 'types': bad})
    except ValueError:
        continue
    raise AssertionError(bad)

with tempfile.TemporaryDirectory() as tmp:
    ui = Path(tmp) / 'UIKit'
    ui.mkdir()
    (ui / 'UIKit.h').write_text('''
@interface NSObject @end
typedef _Bool BOOL;
typedef long NSInteger;
typedef unsigned long NSUInteger;
typedef struct { double x, y, w, h; } CGRect;
''')
    ast = json.loads(subprocess.check_output([
        'clang', '-target', 'arm64-apple-ios15.0', '-x', 'objective-c', '-fobjc-arc',
        '-fsyntax-only', '-Werror', '-I', tmp, '-I', str(root / 'recovered'),
        '-Xclang', '-ast-dump=json', '-'], input=b'''
#import "FanqiefnGlassCore.h"
#import "FanqiefnRecovered.h"
CGRect check(FNLegacyLensGestureHandler *handler, id bar) {
    return [handler slotFrameAtIndex:0 count:[handler visibleButtonCount] plate:bar];
}
'''))
classes = json.loads((root / 'recovered/fanqiefn-objc.json').read_text())['classes']
expected = {c['name']: [m['selector'] for m in c['methods'] if m['selector'] != '.cxx_destruct'] for c in classes}
actual = {c['name']: [m['name'] for m in c.get('inner', []) if m['kind'] == 'ObjCMethodDecl' and m['instance']]
          for c in ast['inner'] if c['kind'] == 'ObjCInterfaceDecl' and c['name'].startswith('FN')}
assert actual == expected, actual
print('Clang:', len(actual), 'classes,', sum(map(len, actual.values())), 'selectors OK')
