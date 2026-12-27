"""Static audit for the declaration subset used by this replica (not an SDK build)."""
from collections import Counter
from pathlib import Path
import json, re, sys
ROOT = Path(__file__).resolve().parent
TYPES = {'BOOL':'B','NSInteger':'q','NSUInteger':'Q','CGFloat':'d','double':'d',
         'void':'v','void *':'^v','NSError **':'^@','void (^)(void)':'@?',
         'CGSize':'{CGSize=dd}','CGRect':'{CGRect={CGPoint=dd}{CGSize=dd}}',
         'instancetype':'@','id':'@'}

def encode(t):
    t = t.strip()
    if t in TYPES:
        return TYPES[t]
    if re.fullmatch(r'(?:id<\w+>|\w+(?:<.*>)?\s*\*)',t):
        return '@'
    return '?'

def scan(code):
    found = {}
    props = set()
    for opts, body in re.findall(r'@property\s*\(([^)]*)\)\s*([^;]+);',code):
        names = body.split(',')
        typ = re.sub(r'\w+\s*$','',names[0])
        for part in names:
            name = re.search(r'(\w+)\s*$',part)[1]
            props.add(name)
            custom = re.search(r'getter\s*=\s*(\w+)',opts)
            found[custom[1] if custom else name] = ('属性推定',encode(typ)+'@:')
            if 'readonly' not in opts:
                found['set'+name[0].upper()+name[1:]+':'] = ('属性推定','v@:'+encode(typ))
    for ret, decl in re.findall(r'^\s*-\s*\(([^)]+)\)\s*([^;{}]+)\{',code,re.M):
        args = re.findall(r'(\w+)\s*:\s*\((void \(\^\)\(void\)|[^)]+)\)',decl)
        sel = ''.join(k+':' for k,t in args) or decl.strip()
        found[sel] = ('显式实现',encode(ret)+'@:'+''.join(encode(t) for k,t in args))
    return found, props

def report():
    counts = Counter()
    rows, details = [], []
    base = dict(re.findall(r'^\| `(FN\w+)` \| (\d+)',(ROOT/'Baseline.md').read_text(),re.M))
    classes = json.loads((ROOT/'arm64-353.json').read_text())
    if len(classes)!=17 or set(base)!={c['name'] for c in classes}:
        raise ValueError('class list')
    for c in classes:
        n = c['name']
        code = '\n'.join((ROOT/'Original'/(n+ext)).read_text() for ext in ['.h','.m'])
        parent = re.search(r'@interface\s+'+n+r'\s*:\s*(\w+)',code)[1]
        found, props = scan(code)
        expected = {m['selector']:m['types'] for m in c['methods']}
        lifecycle = {'.cxx_destruct','dealloc'}
        if len(expected.keys()-lifecycle)!=int(base[n]) or len(expected)!=len(c['methods']):
            raise ValueError(n)
        local = Counter()
        table = []
        for sel, raw in expected.items():
            if sel in lifecycle: continue
            kind, sig = found.get(sel,('缺失','—'))
            if sig!='—' and sig!=re.sub('[0-9]','',raw):kind='编码差异'
            local[kind]+=1
            table.append(f'| `{sel}` | `{raw}` | `{sig}` | {kind} |')
        counts.update(local)
        extras = sorted(found.keys()-expected.keys())
        cleanup = ('有' if 'dealloc' in found else '缺失') if 'dealloc' in expected else '—'
        rows.append(f"| [{n}](Original/{n}.m) | {parent if parent==c['superclass'] else '父类差异'} | {base[n]} | {local['显式实现']} | {local['属性推定']} | {local['缺失']} | {local['编码差异']} | {cleanup} |")
        stored = {p['name'] for p in c['properties'] if ',V' in p['attributes']}
        details += ['',f'## {n}', '', '额外选择器（含推定）：'+('、'.join(extras) or '无'), '',
                    '原版带存储属性中未找到同名声明：'+('、'.join(sorted(stored-props)) or '无'),'',
                    '| 实例方法 | 原始编码 | 源码推定编码 | 结果 |','|---|---|---|---|',*table]
    return '\n'.join(['# 3.5.3 arm64 接口对照','',
        '依据 `GlassIcons/recovered/original-353.json` 的本地快照（去除 imp）。183 项不含 4 个 dealloc 和 14 个 .cxx_destruct。原表未列出类方法。', '',
        '；'.join(f'{k} {counts[k]}' for k in ['显式实现','属性推定','缺失','编码差异']), '',
        '静态扫描当前源码格式，去掉栈偏移后比较类型。对象具体类型、Block 内部签名、成员布局、编译器实际合成及运行行为未验证。dealloc 单列，仅检查显式实现。','',
        '| 类 | 同名父类 | 基线 | 显式 | 属性推定 | 缺失 | 编码差异 | dealloc |','|---|---|---:|---:|---:|---:|---:|---|',*rows,*details,''])

if __name__=='__main__':
    text = report()
    if '--check' in sys.argv:
        if (ROOT/'Methods.md').read_text()!=text:
            sys.exit('接口清单发生变化，请复核后运行 python3 audit.py')
    else:
        (ROOT/'Methods.md').write_text(text)
    print(text.splitlines()[4])
