import json
import math
import re
import sys
import xml.etree.ElementTree as ET

p = sys.argv[1]
root = ET.fromstring(open(p, encoding='utf-8').read())


def tag(e):
    return e.tag.split('}')[-1]


def anak(e, nama):
    for x in e:
        if tag(x) == nama:
            return x
    return None


def jarak(a, b):
    R = 6371000
    p1, p2 = math.radians(a[1]), math.radians(b[1])
    dp, dl = p2 - p1, math.radians(b[0] - a[0])
    return 2 * R * math.asin(math.sqrt(math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2))


hasil = {'garis': [], 'titik': []}
for pm in root.iter():
    if tag(pm) != 'Placemark':
        continue
    nama = (anak(pm, 'name').text if anak(pm, 'name') is not None else '') or ''
    d = anak(pm, 'description')
    desk = re.sub(r'\s+', ' ', re.sub('<[^>]+>', ' ', (d.text or '') if d is not None else '')).strip()
    for e in pm.iter():
        t = tag(e)
        if t in ('Point', 'LineString'):
            c = anak(e, 'coordinates').text
            cs = [tuple(map(float, x.split(','))) for x in c.split()]
            if t == 'Point':
                hasil['titik'].append({'nama': nama, 'c': cs[0], 'desk': desk[:200]})
                print('TITIK', repr(nama), cs[0], '|', desk[:110])
            else:
                L = sum(jarak(cs[i], cs[i + 1]) for i in range(len(cs) - 1))
                hasil['garis'].append({'nama': nama, 'c': cs})
                ele = [x[2] for x in cs]
                print('GARIS', repr(nama), len(cs), 'titik', f'{L/1000:.2f} km', 'awal', cs[0], 'akhir', cs[-1],
                      'ele', min(ele), max(ele), 'maks@', ele.index(max(ele)))
json.dump(hasil, open(sys.argv[2], 'w', encoding='utf-8'))
