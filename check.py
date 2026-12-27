from pathlib import Path
import re,sys
root=Path(__file__).resolve().parent
names=re.findall(r'^\| `(FN\w+)`',(root/'Baseline.md').read_text(),re.M)
mk=(root/'Makefile').read_text()
def check(ok,reason):
    if not ok:sys.exit(str(reason))
check(len(set(names))==len(names)==17,'baseline')
check(re.findall(r'^TWEAK_NAME := (.*)$',mk,re.M)==['fanqiefn'],'target')
files=['Original/'+n+'.m' for n in names]
check(re.findall(r'^fanqiefn_FILES := (.*)$',mk,re.M)==[' '.join(files)],'sources')
seen=set()
def visit(p):
    p=p.resolve()
    if p in seen:return
    check(root in p.parents and p.is_file(),p)
    seen.add(p)
    code=p.read_text()
    check(not re.search(r'FNIcon|FNRenderIcons|fnPublishIcon|IconState|FQGI|ConfirmRules|FNHomeHost|Icons\.m',code+p.name),p)
    check(re.findall(r'@implementation\s+(\w+)',code)==([p.stem] if p.suffix=='.m' else []),p)
    # UIBarButtonItem's Objective-C selector includes BarButton; the shorter
    # spelling is not an SDK API. This is a targeted guard, not SDK compilation.
    check(not re.search(r'\binitWithSystemItem\s*:',code),
          f'{p}: use initWithBarButtonSystemItem:primaryAction:')
    for dep in re.findall(r'^\s*#\s*(?:import|include)\s*"([^"]+)"',code,re.M):visit(p.parent/dep)
for f in files:visit(root/f)
extra={p for p in root.rglob('*') if p.suffix in ('.m','.h','.mm','.dylib') and '.theos' not in p.parts}-seen
check(not extra,extra)
print('17 classes, %d headers, single target OK' % (len(seen)-17))
