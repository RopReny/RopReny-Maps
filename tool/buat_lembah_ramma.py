"""KML Wikiloc Lembah Ramma → lib/data/katalog/katalog_lembah_ramma.dart (3 jalur)."""
import json
import math
import sys

d = json.load(open(sys.argv[1], encoding='utf-8'))
out = sys.argv[2]
cs = d['garis'][0]['c']  # (lon, lat, ele)
n = len(cs)


def jarak(a, b):
    R = 6371000
    p1, p2 = math.radians(a[1]), math.radians(b[1])
    dp, dl = p2 - p1, math.radians(b[0] - a[0])
    return 2 * R * math.asin(math.sqrt(math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2))


def idx_terdekat(lon, lat):
    return min(range(n), key=lambda k: jarak(cs[k], (lon, lat)))


# Ketinggian dihaluskan (rata-rata bergerak 9 titik) agar profil & elevasi naik tidak bergerigi oleh derau GPS.
ele = []
for i in range(n):
    w = cs[max(0, i - 4):i + 5]
    ele.append(sum(c[2] for c in w) / len(w))


def rdp(idx, tol):
    """Douglas–Peucker pada daftar indeks (meter lokal)."""
    if len(idx) < 3:
        return idx
    a, b = cs[idx[0]], cs[idx[-1]]
    kx = 111320 * math.cos(math.radians(a[1]))
    ax, ay, bx, by = a[0] * kx, a[1] * 110540, b[0] * kx, b[1] * 110540
    dx, dy = bx - ax, by - ay
    L2 = dx * dx + dy * dy or 1e-9
    best, bi = -1, 0
    for k in range(1, len(idx) - 1):
        p = cs[idx[k]]
        px, py = p[0] * kx, p[1] * 110540
        t = max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / L2))
        dd = math.hypot(px - (ax + t * dx), py - (ay + t * dy))
        if dd > best:
            best, bi = dd, k
    if best <= tol:
        return [idx[0], idx[-1]]
    return rdp(idx[:bi + 1], tol)[:-1] + rdp(idx[bi:], tol)


def potong(urut):
    """Daftar indeks berurutan → (geometri ringkas, kumulatif km per indeks asli, naik total, profil)."""
    kum = {urut[0]: 0.0}
    tot = 0.0
    naik = 0.0
    ref = ele[urut[0]]
    for a, b in zip(urut, urut[1:]):
        tot += jarak(cs[a], cs[b])
        kum[b] = tot
        if ele[b] - ref >= 3:
            naik += ele[b] - ref
            ref = ele[b]
        elif ref - ele[b] >= 3:
            ref = ele[b]
    ringkas = rdp(urut, 2.5)
    profil, langkah = [], 0.0
    for i in urut:
        if kum[i] >= langkah:
            profil.append((round(kum[i] / 1000, 2), round(ele[i])))
            langkah += 400
    if profil[-1][0] < round(tot / 1000, 2):
        profil.append((round(tot / 1000, 2), round(ele[urut[-1]])))
    return ringkas, kum, tot, naik, profil


# Titik kunci (indeks jalur asli).
BASECAMP = 0
SIMPANG = 28  # 160 m: rute utara & selatan berpisah
TALUNG = max(range(n), key=lambda k: cs[k][2])  # titik tertinggi
RAMMA = idx_terdekat(119.914786, -5.295779)
SLANK = idx_terdekat(119.909247, -5.302783)  # titik foto di tepi genangan air (OSM way 116507095)
wpt = {
    'utara': [('Pos 2', 119.89111, -5.293259), ('Pos 3', 119.898619, -5.294318),
              ('Pos 4', 119.903753, -5.293756)],
    'selatan': [('Pos 1', 119.883403, -5.294145), ('Pos 2', 119.891217, -5.296545),
                ('Pos 3', 119.895822, -5.300957), ('Pos 4', 119.904315, -5.302276)],
}

utara = list(range(0, RAMMA + 1))
selatan = [0] + list(range(n - 1, RAMMA - 1, -1))  # basecamp → kembali menyusuri ujung jalur (arah sebaliknya)
selatan = list(range(n - 1, RAMMA - 1, -1))
lingkar = list(range(0, n))


def fmt_ll(i):
    return f'LatLon({cs[i][1]:.6f}, {cs[i][0]:.6f})'


def pos_dart(nama, i, kum, jenis, deskripsi, subjudul=None, tags=''):
    if i not in kum:  # titik ada di bagian lain jalur: pakai titik terdekat pada rute ini
        i = min(kum, key=lambda k: jarak(cs[k], cs[i]))
    sj = f"\n          subjudul: '{subjudul}'," if subjudul else ''
    tg = f'\n          tags: [{tags}],' if tags else ''
    return f'''        PosPendakian(
          nama: '{nama}',
          lokasi: {fmt_ll(i)},
          elevasi: {round(ele[i])},
          jarakKm: {kum[i] / 1000:.2f},
          jenis: JenisPos.{jenis},{sj}
          deskripsi: '{deskripsi}',{tg}
        ),'''


def jalur_dart(id_, kode, nama, urut, pos, **m):
    geo, kum, tot, naik, profil = potong(urut)
    pos_s = '\n'.join(p(kum) for p in pos)
    geo_s = '\n'.join(f'        {fmt_ll(i)},' for i in geo)
    prof_s = '\n'.join(f'        (km: {k}, elevasi: {e}),' for k, e in profil)
    jam = tot / 1000 / 4 + naik / 600
    print(f'{id_}: {len(urut)} → {len(geo)} titik, {tot/1000:.2f} km, naik {naik:.0f} m, Naismith {jam:.1f} jam')
    return f'''  Jalur(
    id: '{id_}',
    gunungId: 'lembah-ramma',
    kode: '{kode}',
    nama: '{nama}',
    basecamp: _basecamp,
    deskripsi: '{m['deskripsi']}',
    label: '{m['label']}',
    jarakKm: {tot / 1000:.1f},
    elevasiNaik: {round(naik)},
    waktu: '{m['waktu']}',
    ritme: 'Ritme normal',
    mataAir: '{m['mataAir']}',
    jumlahSumberAir: {m['jumlahAir']},
    kemiringan: {m['kemiringan']},
    kemiringanLabel: '{m['kemiringanLabel']}',
    kesulitan: '{m['kesulitan']}',
    grade: '{m['grade']}',
    batasSinyal: 'Belum didata',
    rekomendasiProfil: '{m['profilRek']}',
    rekomendasiDeskripsi: '{m['rekDesk']}',
    terverifikasi: true,
    sumber: _sumber,
    geometri: const [
{geo_s}
    ],
    profil: const [
{prof_s}
    ],
    pos: const [
{pos_s}
    ],
  ),'''


bc = lambda kum: pos_dart('Basecamp Panaikang', BASECAMP, kum, 'basecamp', 'Titik start di Dusun Panaikang. Lapor & parkir di sini.')
sp = lambda kum: pos_dart('Simpang Talung – Danau Slank', SIMPANG, kum, 'persimpangan',
                          'Jalur bercabang: kiri-atas (utara) ke Puncak Talung, kanan (selatan) menyusuri sungai ke Danau Slank.',
                          tags="TagPos(Symbols.fork_right, 'Percabangan', NadaTag.hati)")
tl = lambda kum: pos_dart('Puncak Talung', TALUNG, kum, 'puncak', 'Titik tertinggi jalur, sekaligus Pos 5. Pemandangan Lembah Ramma & punggungan Bawakaraeng.')
rm = lambda kum: pos_dart('Lembah Ramma', RAMMA, kum, 'titikTemu',
                          'Lembah luas tempat jalur Talung & jalur Danau Slank bertemu. Area camp populer.',
                          tags="TagPos(Symbols.camping, 'Area camp')")
sl = lambda kum: pos_dart('Danau Slank', SLANK, kum, 'sumberAir',
                          'Danau kecil di jalur selatan. Lokasi dari titik foto GPS di tepi genangan air; pastikan di lapangan.',
                          subjudul='Perkiraan lokasi')


def wp(nama, lon, lat, jenis='pos', desk='Pos peristirahatan.'):
    i = idx_terdekat(lon, lat)
    return lambda kum: pos_dart(nama, i, kum, jenis, desk)


pos_utara = [wp(a, b, c) for a, b, c in wpt['utara']]
pos_selatan = [wp(a, b, c) for a, b, c in wpt['selatan']]

j_a = jalur_dart('ramma-talung', 'A', 'Via Puncak Talung', utara, [bc, sp, *pos_utara, tl, rm],
                 deskripsi='Naik punggungan Bonto Lerung lewat Pos 2–5 ke Puncak Talung, lalu turun ke Lembah Ramma.',
                 label='Rute Puncak', waktu='3–4', mataAir='Belum didata', jumlahAir=0, kemiringan=16,
                 kemiringanLabel='Sedang–terjal', kesulitan='Sedang–Sulit', grade='Grade 3',
                 profilRek='Pendaki berpengalaman',
                 rekDesk='Tanjakan panjang di punggungan terbuka sampai 1.760 mdpl. Bawa air cukup dari basecamp.')
j_b = jalur_dart('ramma-slank', 'B', 'Via Danau Slank', selatan, [bc, sp, *pos_selatan, sl, rm],
                 deskripsi='Menyusuri lembah sungai lewat Pos 1–4 dan Danau Slank sampai Lembah Ramma.',
                 label='Rute Sungai', waktu='3–4', mataAir='Sungai & Danau Slank', jumlahAir=2, kemiringan=8,
                 kemiringanLabel='Landai', kesulitan='Sedang', grade='Grade 2',
                 profilRek='Pendaki pemula & rombongan',
                 rekDesk='Tanjakan lebih landai dan dekat sumber air. Waspada sungai meluap saat hujan.')
j_c = jalur_dart('ramma-lingkar', 'C', 'Lingkar Talung – Danau Slank', lingkar,
                 [bc, sp, *pos_utara, tl, rm, sl, *reversed([wp(f'{a} (jalur selatan)', b, c) for a, b, c in wpt['selatan']]),
                  lambda kum: pos_dart('Basecamp Panaikang (finis)', n - 1, kum, 'basecamp', 'Kembali ke titik start.')],
                 deskripsi='Rute memutar penuh: naik lewat Puncak Talung, turun lewat Lembah Ramma & Danau Slank.',
                 label='Rute Lengkap', waktu='5–7', mataAir='Sungai & Danau Slank', jumlahAir=2, kemiringan=14,
                 kemiringanLabel='Sedang', kesulitan='Sulit', grade='Grade 3', profilRek='Pendaki berpengalaman',
                 rekDesk='Satu hari penuh, 11,7 km. Mulai pagi agar tidak kemalaman di jalur sungai.')

pusat_lat = (min(c[1] for c in cs) + max(c[1] for c in cs)) / 2
pusat_lon = (min(c[0] for c in cs) + max(c[0] for c in cs)) / 2
dart = f'''// GENERATED dari puncak-talung-lembah-ramma-danau-slank-via-panaikang.kml (Wikiloc).
// Jangan diedit manual; jalankan ulang generator bila jalur diperbarui.
import 'package:material_symbols_icons/symbols.dart';

import '../../core/geo/geo.dart';
import '../models/gunung.dart';
import '../models/jalur.dart';

const _sumber = 'GPS Wikiloc · Yusran Satriawan (1.979 titik)';

const _basecamp = Basecamp(
  nama: 'Panaikang',
  alamat: 'Dusun Panaikang, Parigi, Kab. Gowa',
  ketinggian: {round(ele[0])},
);

/// Lembah Ramma: basecamp Panaikang → simpang → Puncak Talung (utara) atau Danau Slank (selatan),
/// keduanya bertemu di Lembah Ramma.
const gunungLembahRamma = Gunung(
  id: 'lembah-ramma',
  pusat: LatLon({pusat_lat:.4f}, {pusat_lon:.4f}),
  nama: 'Lembah Ramma',
  provinsi: 'Sulawesi Selatan',
  wilayah: 'Gowa',
  pulau: 'Sulawesi',
  ketinggian: {round(cs[TALUNG][2])},
  ukuranPaketMb: 8,
  status: StatusPaket.tersedia,
  jumlahJalur: 3,
  kesulitan: 'Sedang–Sulit',
);

final jalurLembahRamma = <Jalur>[
{j_a}
{j_b}
{j_c}
];
'''
open(out, 'w', encoding='utf-8', newline='\n').write(dart)
print('tulis', out)
