"""Inventory named implementations in the current flat Theos source list."""
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
make = (root / 'Makefile').read_text()
target = re.search(r'^TWEAK_NAME\s*:=\s*(\w+)$', make, re.M)[1]
files = re.search(rf'^{target}_FILES\s*:=\s*(.+)$', make, re.M)[1].split()
classes = json.loads((root/'recovered/fanqiefn-objc.json').read_text())['classes']
original = {c['name'] for c in classes}
found = {name: file for file in files for name in re.findall(
    r'^\s*@implementation\s+(\w+)\b(?![ \t]*\()', (root/file).read_text(), re.M)}
print('# 原插件源码清单\n')
print(f'构建目标 `{target}`，源文件：{", ".join(files)}。')
print(f'原类同名实现：{len(original & found.keys())}/{len(original)}。仅扫描源码中的 @implementation，'
      '不代表功能完成度。0 条表示未提取到实例方法。\n')
print('| 原类 | 实例声明（排除编译器析构） | 同名实现文件 |\n|---|---:|---|')
for c in classes:
    name = c['name']
    n = sum(m['selector'] != '.cxx_destruct' for m in c['methods'])
    print(f'| {name} | {n} | {found.get(name, "未找到")} |')
print('\n## 新增类（另计）\n')
for name in sorted(found.keys() - original):
    print(f'- `{name}` — {found[name]}')
