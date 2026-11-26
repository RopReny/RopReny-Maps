import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../data/providers.dart';

/// Kategori barang bawaan.
enum KategoriBarang {
  keselamatan('Navigasi & Keselamatan', Symbols.health_and_safety),
  pakaian('Pakaian', Symbols.apparel),
  logistik('Makanan & Minuman', Symbols.restaurant),
  bermalam('Bermalam', Symbols.camping),
  lainnya('Lainnya', Symbols.category);

  const KategoriBarang(this.label, this.ikon);

  final String label;
  final IconData ikon;
}

/// Kondisi cuaca yang membuat barang menjadi lebih penting.
enum KondisiBarang { selalu, dingin, hujan }

/// Satu barang di daftar bawaan pengguna.
class BarangBawaan {
  const BarangBawaan({
    required this.id,
    required this.nama,
    required this.kategori,
    this.jumlah = 1,
    this.satuan = 'buah',
    this.dikemas = false,
    this.wajib = false,
    this.kondisi = KondisiBarang.selalu,
  });

  final String id;
  final String nama;
  final KategoriBarang kategori;
  final int jumlah;
  final String satuan;

  /// Sudah dimasukkan ke ransel.
  final bool dikemas;

  /// Barang keselamatan dasar (dari templat).
  final bool wajib;
  final KondisiBarang kondisi;

  BarangBawaan copyWith({String? nama, KategoriBarang? kategori, int? jumlah, String? satuan, bool? dikemas}) =>
      BarangBawaan(
        id: id,
        nama: nama ?? this.nama,
        kategori: kategori ?? this.kategori,
        jumlah: jumlah ?? this.jumlah,
        satuan: satuan ?? this.satuan,
        dikemas: dikemas ?? this.dikemas,
        wajib: wajib,
        kondisi: kondisi,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'n': nama,
    'k': kategori.name,
    'j': jumlah,
    's': satuan,
    'd': dikemas,
    'w': wajib,
    'c': kondisi.name,
  };

  factory BarangBawaan.fromJson(Map<String, dynamic> j) => BarangBawaan(
    id: j['id'] as String,
    nama: j['n'] as String,
    kategori: KategoriBarang.values.asNameMap()[j['k']] ?? KategoriBarang.lainnya,
    jumlah: j['j'] as int? ?? 1,
    satuan: j['s'] as String? ?? 'buah',
    dikemas: j['d'] as bool? ?? false,
    wajib: j['w'] as bool? ?? false,
    kondisi: KondisiBarang.values.asNameMap()[j['c']] ?? KondisiBarang.selalu,
  );
}

/// Templat awal untuk pendakian gunung tropis 1–2 hari. Pengguna bebas mengubah/menghapus.
const templatPerlengkapan = <BarangBawaan>[
  BarangBawaan(id: 't-headlamp', nama: 'Headlamp', kategori: KategoriBarang.keselamatan, wajib: true),
  BarangBawaan(
    id: 't-baterai',
    nama: 'Baterai cadangan headlamp',
    kategori: KategoriBarang.keselamatan,
    jumlah: 2,
    satuan: 'pasang',
  ),
  BarangBawaan(id: 't-powerbank', nama: 'Power bank + kabel', kategori: KategoriBarang.keselamatan, wajib: true),
  BarangBawaan(id: 't-p3k', nama: 'Kotak P3K & obat pribadi', kategori: KategoriBarang.keselamatan, wajib: true),
  BarangBawaan(id: 't-peluit', nama: 'Peluit', kategori: KategoriBarang.keselamatan),
  BarangBawaan(id: 't-kompas', nama: 'Kompas manual', kategori: KategoriBarang.keselamatan),
  BarangBawaan(
    id: 't-jaket',
    nama: 'Jaket hangat / fleece',
    kategori: KategoriBarang.pakaian,
    wajib: true,
    kondisi: KondisiBarang.dingin,
  ),
  BarangBawaan(
    id: 't-jashujan',
    nama: 'Jas hujan / ponco',
    kategori: KategoriBarang.pakaian,
    wajib: true,
    kondisi: KondisiBarang.hujan,
  ),
  BarangBawaan(
    id: 't-kaos',
    nama: 'Kaus ganti (dalam plastik)',
    kategori: KategoriBarang.pakaian,
    jumlah: 2,
    kondisi: KondisiBarang.hujan,
  ),
  BarangBawaan(
    id: 't-kauskaki',
    nama: 'Kaus kaki cadangan',
    kategori: KategoriBarang.pakaian,
    jumlah: 2,
    satuan: 'pasang',
    kondisi: KondisiBarang.dingin,
  ),
  BarangBawaan(
    id: 't-sarungtangan',
    nama: 'Sarung tangan & kupluk',
    kategori: KategoriBarang.pakaian,
    kondisi: KondisiBarang.dingin,
  ),
  BarangBawaan(
    id: 't-air',
    nama: 'Air minum',
    kategori: KategoriBarang.logistik,
    jumlah: 2,
    satuan: 'liter',
    wajib: true,
  ),
  BarangBawaan(
    id: 't-makanan',
    nama: 'Makanan & camilan energi',
    kategori: KategoriBarang.logistik,
    jumlah: 4,
    satuan: 'porsi',
    wajib: true,
  ),
  BarangBawaan(id: 't-sampah', nama: 'Kantong sampah', kategori: KategoriBarang.logistik, jumlah: 2),
  BarangBawaan(id: 't-tenda', nama: 'Tenda + flysheet', kategori: KategoriBarang.bermalam),
  BarangBawaan(
    id: 't-sleepingbag',
    nama: 'Sleeping bag',
    kategori: KategoriBarang.bermalam,
    kondisi: KondisiBarang.dingin,
  ),
  BarangBawaan(id: 't-matras', nama: 'Matras', kategori: KategoriBarang.bermalam),
];

const satuanUmum = ['buah', 'pasang', 'liter', 'porsi', 'bungkus', 'set', 'botol'];

/// Daftar bawaan pengguna, disimpan di perangkat. Kosong sampai pengguna mengisi / memakai templat.
final perlengkapanProvider = NotifierProvider<PerlengkapanNotifier, List<BarangBawaan>>(PerlengkapanNotifier.new);

class PerlengkapanNotifier extends Notifier<List<BarangBawaan>> {
  static const _kunci = 'perlengkapan.daftar';

  @override
  List<BarangBawaan> build() {
    final s = ref.read(sharedPreferencesProvider).getString(_kunci);
    if (s == null) return const [];
    try {
      return [for (final j in jsonDecode(s) as List) BarangBawaan.fromJson(j as Map<String, dynamic>)];
    } catch (_) {
      return const [];
    }
  }

  void _simpan(List<BarangBawaan> d) {
    state = d;
    ref.read(sharedPreferencesProvider).setString(_kunci, jsonEncode([for (final b in d) b.toJson()]));
  }

  void tambah({required String nama, required KategoriBarang kategori, int jumlah = 1, String satuan = 'buah'}) {
    final id = 'u-${DateTime.now().microsecondsSinceEpoch}';
    _simpan([
      ...state,
      BarangBawaan(id: id, nama: nama.trim(), kategori: kategori, jumlah: jumlah.clamp(1, 999), satuan: satuan),
    ]);
  }

  void ubah(BarangBawaan b) => _simpan([for (final x in state) x.id == b.id ? b : x]);

  void hapus(String id) => _simpan([
    for (final x in state)
      if (x.id != id) x,
  ]);

  void kembalikan(BarangBawaan b, int indeks) {
    final d = [...state]..insert(indeks.clamp(0, state.length), b);
    _simpan(d);
  }

  void toggleDikemas(String id) => _simpan([for (final x in state) x.id == id ? x.copyWith(dikemas: !x.dikemas) : x]);

  void aturJumlah(String id, int jumlah) =>
      _simpan([for (final x in state) x.id == id ? x.copyWith(jumlah: jumlah.clamp(1, 999)) : x]);

  /// Menambahkan barang templat yang belum ada di daftar.
  int isiTemplat() {
    final ada = {for (final b in state) b.id};
    final baru = [
      for (final t in templatPerlengkapan)
        if (!ada.contains(t.id)) t,
    ];
    _simpan([...state, ...baru]);
    return baru.length;
  }

  void kosongkanCentang() => _simpan([for (final x in state) x.copyWith(dikemas: false)]);

  void hapusSemua() => _simpan(const []);
}
