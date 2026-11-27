import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/geo/geo.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/sensors/sensor_services.dart';
import '../../../data/db/database.dart';
import '../../../data/models/jalur.dart';
import '../../../data/providers.dart';
import '../../navigasi/navigasi_provider.dart';
import '../../navigasi/rekaman_notifier.dart';
import '../../navigasi/sensor_providers.dart';
import '../../navigasi/tujuan_provider.dart';
import '../peta_state.dart';
import '../widgets/peta_skematik.dart';
import 'mesin_peta.dart';
import 'penanda_pendaki.dart';
import 'penanda_peta.dart';
import 'peta_mapbox.dart';
import 'peta_offline_service.dart';

/// Perintah kamera dari tombol kontrol di luar peta (berlaku untuk mesin peta mana pun).
class PetaKontroler {
  MesinPeta? _mesin;
  LatLon? Function()? _posisi;
  VoidCallback? _ikutiLagi;

  Future<void> zoom(double delta) async => _mesin?.zoomRelatif(delta);

  /// Pusatkan ke posisi dan kembali mengikuti pendaki (setelah peta digeser manual).
  Future<void> pusatkan() async {
    _ikutiLagi?.call();
    final p = _posisi?.call();
    if (p != null) await _mesin?.animasiKamera(p, zoom: 15);
  }

  Future<void> ke(LatLon p, {double zoom = 14}) async => _mesin?.animasiKamera(p, zoom: zoom);
}

/// Pembangun widget peta; di-override di test dengan peta tiruan (platform view tidak tersedia di test).
final petaBuilderProvider = Provider<Widget Function(String gunungId, PetaKontroler kontroler)>(
  (ref) =>
      (gunungId, kontroler) =>
          // Web: peta native belum didukung; pakai pratinjau skematik.
          kIsWeb ? const PetaSkematik() : PetaOtomatis(gunungId: gunungId, kontroler: kontroler),
);

/// Memilih tampilan peta menurut jenis peta (Mapbox: Standar = Outdoors, Satelit & 3D = citra satelit).
/// Tanpa token Mapbox (build tanpa `--dart-define-from-file`) hanya pratinjau skematik yang tampil.
class PetaOtomatis extends ConsumerWidget {
  const PetaOtomatis({super.key, required this.gunungId, required this.kontroler});

  final String gunungId;
  final PetaKontroler kontroler;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jenis = ref.watch(lapisanPetaProvider.select((l) => l.jenis));
    if (!mapboxTersedia) return const PetaSkematik();
    return PetaMapbox(
      // Gunung ikut di kunci: ganti gunung → peta dibuat ulang (batas geser, kamera & titik ikut gunung baru).
      key: ValueKey('mapbox-${jenis.name}-$gunungId'),
      gunungId: gunungId,
      kontroler: kontroler,
      gaya: jenis.pakaiSatelit ? gayaSatelitMapbox : gayaStandarMapbox,
      tigaDimensi: jenis == JenisPeta.tigaDimensi,
    );
  }
}

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Logika peta jalur yang sama untuk semua mesin peta: lapisan jalur A/B/C, pos, jejak rekaman,
/// waypoint pribadi, tujuan, penanda pendaki 360° beranimasi, dan kamera yang mengikuti pendaki.
///
/// Kelas pemakai menyediakan [gunungId] & [kontroler], memanggil [pasangMesin] saat peta siap,
/// [gayaDimuat] saat gaya selesai dimuat, dan [dengarkanPerubahan] di `build`.
mixin PenggerakPeta<T extends ConsumerStatefulWidget> on ConsumerState<T>, TickerProvider {
  String get gunungId;
  PetaKontroler get kontroler;

  MesinPeta? _mesin;
  bool _gayaSiap = false;

  /// Kamera mengikuti posisi pendaki; berhenti saat peta digeser, kembali lewat tombol pusatkan.
  bool _ikuti = true;
  double _geserPx = 0;

  // Animasi halus penanda pendaki, digerakkan Ticker (sinkron dengan refresh layar):
  // posisi meluncur linear dari fix GPS sebelumnya ke fix terbaru selama satu interval GPS,
  // arah hadap berputar perlahan, dan siklus langkah 8 bingkai berjalan selama bergerak.
  late final Ticker _ticker = createTicker(_tick);
  Duration _waktuLalu = Duration.zero;
  LatLon? _tampil;
  LatLon? _dari;
  LatLon? _ke;
  DateTime _mulaiGeser = DateTime(0);
  Duration _lamaGeser = const Duration(seconds: 1);
  DateTime? _fixLalu;
  double? _arahTampil;
  double? _arahTerakhir;
  double _faseLangkah = 0;
  bool _berjalan = false;
  DateTime _bergerakSampai = DateTime(0);

  // Gambar pendaki per arah (24 arah × 9 bingkai) dimuat ke gaya peta secara bertahap.
  int _arahPendaki = 12; // awal: menghadap penonton
  final _arahDimuat = <int>{};
  final _arahSedangDimuat = <int>{};
  double _rasio = 3;

  // Kiriman ke peta (kanal platform) tidak ditumpuk: bila masih mengirim, kiriman berikutnya ditandai.
  bool _sedangKirim = false;
  bool _perluKirim = false;
  LatLon? _kameraLalu;
  double? _arahKameraLalu;

  @override
  void initState() {
    super.initState();
    kontroler._posisi = () => ref.read(posisiProvider).value?.titik;
    kontroler._ikutiLagi = () => _ikuti = true;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// Mesin peta siap dipakai (dari `onMapCreated`).
  void pasangMesin(MesinPeta m) {
    _mesin = m;
    _gayaSiap = false;
    kontroler._mesin = m;
  }

  /// Arah hadap (derajat): kompas bila ada, selain itu arah gerak GPS.
  double? get _arah => ref.read(arahProvider).value ?? ref.read(posisiProvider).value?.arahGerak;

  /// Gaya peta selesai dimuat: tambahkan sumber, gambar & lapisan, lalu isi datanya.
  Future<void> gayaDimuat() async {
    final m = _mesin;
    if (m == null) return;
    _gayaSiap = false;
    for (final s in sumberPetaJalur) {
      await m.tambahSumber(s);
    }
    final rasio = mounted ? MediaQuery.devicePixelRatioOf(context) : 3.0;
    _rasio = rasio;
    for (final g in semuaGayaPenanda()) {
      await m.tambahGambar(g.id, await pngPenanda(g, rasio: rasio), rasio);
    }
    await m.tambahGambar(idArahSaya, await pngArahSaya(rasio: rasio), rasio);
    // Gambar pendaki: arah yang sedang dipakai dimuat dulu, sisanya bertahap di latar.
    _arahDimuat.clear();
    _arahSedangDimuat.clear();
    await _muatArah(_arahPendaki, m);
    for (final l in lapisanPetaJalur(m.fontLabel)) {
      await m.tambahLapisan(l);
    }
    if (!identical(m, _mesin)) return;
    _gayaSiap = true;
    await _perbaruiSemua();
    unawaited(_muatSemuaArah(m));
  }

  Map<String, dynamic> _fc(List<Map<String, dynamic>> fitur) => {'type': 'FeatureCollection', 'features': fitur};

  List<List<double>> _koord(List<LatLon> g) => [
    for (final p in g) [p.lon, p.lat],
  ];

  Future<void> _perbaruiTujuan(NavTujuan? n) async {
    final m = _mesin;
    if (m == null || !_gayaSiap) return;
    await m.aturData(
      'tujuan',
      _fc([
        if (n != null)
          {
            'type': 'Feature',
            'properties': <String, dynamic>{},
            'geometry': {
              'type': 'LineString',
              // Mengikuti kelokan jalur/jejak sampai tujuan (garis lurus hanya untuk tujuan titik).
              'coordinates': _koord(n.garisPandu),
            },
          },
        if (n != null)
          {
            'type': 'Feature',
            'properties': <String, dynamic>{},
            'geometry': {
              'type': 'Point',
              'coordinates': [n.akhir.lon, n.akhir.lat],
            },
          },
      ]),
    );
  }

  Future<void> _perbaruiSemua() async {
    await _perbaruiTujuan(ref.read(navTujuanProvider));
    await _perbaruiJalur();
    await _perbaruiJejak(ref.read(rekamanProvider).jejak);
    await _perbaruiWaypoint(ref.read(titikGunungProvider(gunungId)));
    final p = ref.read(posisiProvider).value;
    if (p != null) _posisiBaru(p);
    await kirimSaya();
    _ikutiKamera(animasi: false);
  }

  Future<void> _muatArah(int arah, MesinPeta m) async {
    if (_arahDimuat.contains(arah) || !_arahSedangDimuat.add(arah)) return;
    try {
      for (var i = bingkaiBerdiri; i < jumlahBingkaiPendaki; i++) {
        await m.tambahGambar(idPendaki(arah, i), await pngPendaki(arah, i, rasio: _rasio), _rasio);
      }
      if (!identical(m, _mesin)) return; // peta sudah diganti
      _arahDimuat.add(arah);
      _mulaiAnimasi(); // segarkan agar langsung memakai arah ini
    } finally {
      _arahSedangDimuat.remove(arah);
    }
  }

  /// Muat semua arah di latar, mulai dari yang terdekat dengan arah sekarang, tanpa membebani bingkai.
  Future<void> _muatSemuaArah(MesinPeta m) async {
    final urutan = [
      for (var d = 0; d <= jumlahArahPendaki ~/ 2; d++) ...{_arahPendaki + d, _arahPendaki - d},
    ];
    for (final a in urutan) {
      if (!mounted || !identical(m, _mesin) || !_gayaSiap) return;
      await _muatArah((a % jumlahArahPendaki + jumlahArahPendaki) % jumlahArahPendaki, m);
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }
  }

  void _mulaiAnimasi() {
    if (_ticker.isActive) return;
    _waktuLalu = Duration.zero;
    _ticker.start();
  }

  /// Dipanggil tiap fix GPS: luncurkan penanda dari posisi tampil sekarang ke fix baru,
  /// selama kira-kira satu interval GPS, agar geraknya bersambung tanpa lompatan.
  void _posisiBaru(PosisiGps p) {
    final kini = DateTime.now();
    final interval = _fixLalu == null ? const Duration(seconds: 1) : kini.difference(_fixLalu!);
    _fixLalu = kini;
    final tampil = _tampil;
    if (tampil == null || Geo.jarak(tampil, p.titik) > 80) {
      // Pertama kali / lompatan jauh: langsung pindah.
      _tampil = _dari = _ke = p.titik;
      _lamaGeser = Duration.zero;
    } else {
      _dari = tampil;
      _ke = p.titik;
      _mulaiGeser = kini;
      _lamaGeser = Duration(milliseconds: interval.inMilliseconds.clamp(400, 3000));
    }
    final pindah = tampil == null ? 0.0 : Geo.jarak(tampil, p.titik);
    if (p.kecepatan > 0.3 || (pindah > 0.8 && pindah <= 80)) {
      _bergerakSampai = kini.add(_lamaGeser + const Duration(milliseconds: 600));
    }
    _mulaiAnimasi();
  }

  void _tick(Duration elapsed) {
    if (!mounted) return;
    final dt = ((elapsed - _waktuLalu).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _waktuLalu = elapsed;
    final kini = DateTime.now();
    var lanjut = false;

    // Posisi: linear agar kecepatan meluncur tetap (tidak tersendat di tiap fix).
    final dari = _dari, ke = _ke;
    if (dari != null && ke != null) {
      final t = _lamaGeser == Duration.zero
          ? 1.0
          : (kini.difference(_mulaiGeser).inMicroseconds / _lamaGeser.inMicroseconds).clamp(0.0, 1.0);
      _tampil = LatLon(dari.lat + (ke.lat - dari.lat) * t, dari.lon + (ke.lon - dari.lon) * t);
      if (t < 1) lanjut = true;
    }

    // Arah hadap: berputar mendekati target (redaman eksponensial), lewat sisi terpendek.
    final target = _arah;
    if (target != null) {
      final a = _arahTampil ?? target;
      final beda = (target - a + 540) % 360 - 180;
      _arahTampil = (a + beda * math.min(1, dt * 7) + 360) % 360;
      if (beda.abs() > 0.3) lanjut = true;
    }

    // Siklus langkah ±1,6 kali per detik selama bergerak.
    _berjalan = kini.isBefore(_bergerakSampai);
    if (_berjalan) {
      _faseLangkah = (_faseLangkah + dt * 1.6) % 1;
      lanjut = true;
    }

    unawaited(kirimSaya());
    if (!lanjut) _ticker.stop();
  }

  /// Kirim penanda pendaki (+ ekor jejak) ke peta, tanpa menumpuk kiriman.
  Future<void> kirimSaya() async {
    final m = _mesin;
    if (m == null || !_gayaSiap) return;
    if (_sedangKirim) {
      _perluKirim = true;
      return;
    }
    _sedangKirim = true;
    try {
      do {
        _perluKirim = false;
        await _kirimSayaSekali(m);
      } while (_perluKirim && mounted);
    } finally {
      _sedangKirim = false;
    }
  }

  Future<void> _kirimSayaSekali(MesinPeta m) async {
    final p = _tampil ?? ref.read(posisiProvider).value?.titik;
    if (p == null) {
      await m.aturData('saya', _fc([]));
      return;
    }
    final arah = _arahTampil ?? _arah;
    // Pendaki menghadap arah hadap relatif terhadap putaran peta (24 arah); bila gambar arah itu
    // belum dimuat, pakai arah termuat terdekat sambil memuatnya.
    if (arah != null) {
      final mau = indeksArahPendaki(arah - m.bearing);
      if (_arahDimuat.contains(mau)) {
        _arahPendaki = mau;
      } else {
        unawaited(_muatArah(mau, m));
        if (_arahDimuat.isNotEmpty) {
          int jarak(int a) => math.min((a - mau).abs(), jumlahArahPendaki - (a - mau).abs());
          _arahPendaki = _arahDimuat.reduce((a, b) => jarak(a) <= jarak(b) ? a : b);
        }
      }
    }
    final bingkai = _berjalan ? (_faseLangkah * jumlahBingkaiPendaki).floor() % jumlahBingkaiPendaki : bingkaiBerdiri;
    final r = ref.read(rekamanProvider);
    final ekor = r.jejak.isEmpty
        ? const <LatLon>[]
        : garisJejakLangsung([r.jejak.last], p, merekam: r.status == StatusRekam.merekam);
    await m.aturData(
      'saya',
      _fc([
        if (ekor.length > 1)
          {
            'type': 'Feature',
            'properties': <String, dynamic>{},
            'geometry': {'type': 'LineString', 'coordinates': _koord(ekor)},
          },
        {
          'type': 'Feature',
          'properties': {'ikon': idPendaki(_arahPendaki, bingkai), 'arah': arah ?? 0, 'adaArah': arah != null},
          'geometry': {
            'type': 'Point',
            'coordinates': [p.lon, p.lat],
          },
        },
      ]),
    );
    _kameraIkut(m, p);
  }

  /// Kamera ikut meluncur bersama pendaki (bila sedang mengikuti), tanpa animasi sendiri agar sinkron.
  void _kameraIkut(MesinPeta m, LatLon p) {
    if (!_ikuti) return;
    final arah = ref.read(ikutiArahProvider) ? _arahTampil : null;
    final lalu = _kameraLalu;
    final sama =
        lalu != null &&
        Geo.jarak(lalu, p) < 0.05 &&
        (arah == null || _arahKameraLalu == null || ((arah - _arahKameraLalu! + 540) % 360 - 180).abs() < 0.2);
    if (sama) return;
    _kameraLalu = p;
    _arahKameraLalu = arah;
    unawaited(m.pindahKamera(p, bearing: arah));
  }

  /// Kembali mengikuti pendaki (awal, ganti mode rotasi): kamera dianimasikan ke posisinya.
  void _ikutiKamera({bool animasi = true, bool paksaArah = false}) {
    final m = _mesin;
    final p = _tampil ?? ref.read(posisiProvider).value?.titik;
    if (m == null || p == null || !_ikuti) return;
    final ikutiArah = ref.read(ikutiArahProvider);
    final double? bearing = ikutiArah ? (_arahTampil ?? _arah ?? m.bearing) : (paksaArah ? 0.0 : null);
    _kameraLalu = p;
    _arahKameraLalu = ikutiArah ? _arahTampil : null;
    unawaited(animasi ? m.animasiKamera(p, bearing: bearing) : m.pindahKamera(p, bearing: bearing));
  }

  Future<void> _perbaruiJalur() async {
    final m = _mesin;
    if (m == null || !_gayaSiap) return;
    final aktif = ref.read(jalurAktifProvider);
    final lapisan = ref.read(lapisanPetaProvider);
    final semua = [for (final j in ref.read(jalurGunungProvider(gunungId))) ref.read(jalurLengkapProvider(j.id)) ?? j];
    final garis = <Map<String, dynamic>>[];
    final pos = <String, Map<String, dynamic>>{};
    for (final j in semua) {
      final isAktif = aktif?.jalur.id == j.id;
      if (!isAktif && !lapisan.jalurAlternatif) continue;
      if (j.geometri.length > 1) {
        garis.add({
          'type': 'Feature',
          'properties': {'aktif': isAktif, 'warna': _hex(AppColors.trail(j.kode)), 'kode': j.kode},
          'geometry': {'type': 'LineString', 'coordinates': _koord(j.geometri)},
        });
      }
      for (final p in j.pos) {
        if (p.lokasi == null) continue;
        if (!lapisan.mataAir && p.jenis == JenisPos.sumberAir) continue;
        pos.putIfAbsent(p.nama, () {
          return {
            'type': 'Feature',
            'properties': {'nama': p.nama, 'ikon': gayaPos(p.jenis, j.kode).id},
            'geometry': {
              'type': 'Point',
              'coordinates': [p.lokasi!.lon, p.lokasi!.lat],
            },
          };
        });
      }
    }
    await m.aturData('jalur', _fc(garis));
    await m.aturData('pos', _fc(pos.values.toList()));
  }

  Future<void> _perbaruiJejak(List<LatLon> jejak) async {
    final m = _mesin;
    if (m == null || !_gayaSiap) return;
    await m.aturData(
      'jejak',
      _fc([
        if (jejak.length > 1)
          {
            'type': 'Feature',
            'properties': <String, dynamic>{},
            'geometry': {'type': 'LineString', 'coordinates': _koord(jejak)},
          },
      ]),
    );
  }

  Future<void> _perbaruiWaypoint(List<Waypoint> daftar) async {
    final m = _mesin;
    if (m == null || !_gayaSiap) return;
    await m.aturData(
      'waypoint',
      _fc([
        for (final w in daftar)
          {
            'type': 'Feature',
            'properties': {'nama': w.nama, 'ikon': gayaWaypoint(w.kategori).id},
            'geometry': {
              'type': 'Point',
              'coordinates': [w.lon, w.lat],
            },
          },
      ]),
    );
  }

  /// Batas geser kamera (lat/lon selatan, barat, utara, timur): area paket peta gunung + margin,
  /// diperluas agar posisi pendaki (mis. masih di kota) tetap bisa dilihat.
  ({double s, double w, double n, double e}) batasGeser() {
    final gunung = ref.read(gunungProvider(gunungId));
    final pusat = gunung?.pusat ?? ref.read(posisiProvider).value?.titik ?? const LatLon(-5.3173, 119.944);
    const m = radiusPaketDerajat + 0.1; // ≈ 18 km dari puncak
    var s = pusat.lat - m, n = pusat.lat + m, w = pusat.lon - m, e = pusat.lon + m;
    final posisi = ref.read(posisiProvider).value?.titik;
    if (posisi != null) {
      s = math.min(s, posisi.lat - 0.05);
      n = math.max(n, posisi.lat + 0.05);
      w = math.min(w, posisi.lon - 0.05);
      e = math.max(e, posisi.lon + 0.05);
    }
    return (s: s, w: w, n: n, e: e);
  }

  /// Titik awal kamera: posisi pendaki, atau pusat gunung.
  LatLon get pusatAwal =>
      ref.read(posisiProvider).value?.titik ??
      ref.read(gunungProvider(gunungId))?.pusat ??
      const LatLon(-5.3173, 119.944);

  /// Dengarkan perubahan data & sensor; dipanggil di awal `build`.
  void dengarkanPerubahan() {
    ref.listen(jalurAktifProvider, (_, _) => _perbaruiJalur());
    ref.listen(lapisanPetaProvider, (_, _) => _perbaruiJalur());
    ref.listen(jalurImporProvider, (_, _) => _perbaruiJalur());
    ref.listen(rekamanProvider.select((r) => (r.jejak, r.status)), (_, j) {
      _perbaruiJejak(j.$1);
      unawaited(kirimSaya()); // ekor jejak ikut berubah (muncul/hilang saat mulai/selesai rekam)
    });
    // Tiap fix GPS: pindahkan penanda pendaki, ekor garis jejak (saat merekam) & kamera.
    ref.listen(posisiProvider, (_, p) {
      final v = p.value;
      if (v != null) _posisiBaru(v);
    });
    ref.listen(arahProvider, (_, a) {
      final v = a.value;
      if (v == null) return;
      final lalu = _arahTerakhir;
      if (lalu != null && ((v - lalu + 540) % 360 - 180).abs() < 2) return; // abaikan getaran kompas
      _arahTerakhir = v;
      _mulaiAnimasi();
    });
    ref.listen(titikGunungProvider(gunungId), (_, w) => _perbaruiWaypoint(w));
    ref.listen(navTujuanProvider, (_, n) => _perbaruiTujuan(n));
    ref.listen(ikutiArahProvider, (_, _) {
      _ikuti = true;
      _ikutiKamera(paksaArah: true); // ikuti arah hadap, atau kembali utara di atas
    });
  }

  /// Menggeser peta dengan jari menghentikan kamera mengikuti pendaki.
  Widget pendeteksiGeser(Widget peta) => Listener(
    onPointerDown: (_) => _geserPx = 0,
    onPointerMove: (e) {
      _geserPx += e.delta.distance;
      if (_geserPx > 12) _ikuti = false;
    },
    child: peta,
  );
}
