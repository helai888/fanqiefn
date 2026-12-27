import json, re
from pathlib import Path
root=Path(__file__).resolve().parents[1]
text=(root/'Original/SettingsCatalog.h').read_text()
parts=re.split(r'@\[@"(隐藏类|优化类|增强类)", @\[',text)
assert parts[1::2]==['隐藏类','优化类','增强类']
flags=json.loads((root/'screenshot-settings.json').read_text())
assert flags['format']=='fanqiefn.replica/v2'
values=flags['values']
assert len(values)==43 and all(type(v)==bool for v in values.values())
assert values['enabled'] and values['master']
seen=set()
for body, count, pattern in zip(parts[2::2],[23,12,9],['--010111000001100111000','-11111111111','010110111']):
    rows=re.findall(r'^ +@\[@"([^"]*)",@"([^"]+)"',body,re.M)
    assert len(rows)==count
    actual=''.join(str(int(values[k])) if k else '-' for k,t in rows)
    assert actual==pattern,(pattern,actual)
    for k,t in rows:
        assert t not in seen
        seen.add(t)
assert len(seen)==44
print('44 rows, 3 links, 43 screenshot switches OK')
