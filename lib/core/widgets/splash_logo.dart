import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Tampilkan animasi pembuka saat aplikasi dibuka. Di-override `false` di test.
final tampilkanSplashProvider = Provider<bool>((ref) => true);

/// Latar layar pembuka; sama dengan latar splash bawaan Android/iOS agar menyambung mulus.
const warnaLatarSplash = Color(0xFF0A0A0B);

/// Warna logo RopReny Maps.
const warnaLogo = AppColors.brand;

/// Ukuran gambar `assets/images/logo_mark.png` dan tiga ruas garis logo dalam koordinat gambar itu.
/// Tiap ruas: poligon bentuknya + titik awal & akhir arah "menggambar".
const _ukuranMark = Size(772, 493);
const _ruas = <(List<Offset>, Offset, Offset)>[
  // Ruas bawah (tebal): dari ujung kiri bawah ke kanan.
  ([Offset(6, 486), Offset(104, 326), Offset(748, 208), Offset(764, 276)], Offset(6, 486), Offset(760, 242)),
  // Ruas tengah: berbalik dari kanan ke kiri.
  (
    [Offset(253, 191), Offset(281, 133), Offset(346, 154), Offset(748, 208), Offset(516, 242)],
    Offset(751, 231),
    Offset(256, 161),
  ),
  // Ruas atas: dari kiri naik ke ujung bendera kanan atas.
  (
    [Offset(281, 133), Offset(634, 39), Offset(634, 8), Offset(713, 25), Offset(694, 49), Offset(346, 154)],
    Offset(286, 141),
    Offset(713, 21),
  ),
];

/// Layar pembuka: garis logo tergambar ruas demi ruas, lalu "RopReny Maps" muncul huruf per huruf.
/// Memanggil [onSelesai] setelah animasi (dan memudar) selesai.
class SplashLogo extends StatefulWidget {
  const SplashLogo({super.key, required this.onSelesai});

  final VoidCallback onSelesai;

  @override
  State<SplashLogo> createState() => _SplashLogoState();
}

class _SplashLogoState extends State<SplashLogo> with TickerProviderStateMixin {
  static const _nama = 'RopReny Maps';

  late final _utama = AnimationController(vsync: this, duration: const Duration(milliseconds: 2900));
  late final _pudar = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));

  @override
  void initState() {
    super.initState();
    _jalankan();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/images/logo_mark.png'), context).ignore();
  }

  Future<void> _jalankan() async {
    // Jeda hitam sejenak setelah splash sistem, baru garis logo mulai tergambar.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;
    // Hormati pengaturan "kurangi animasi": langsung tampil lalu lanjut.
    if (MediaQuery.of(context).disableAnimations) {
      _utama.value = 1;
      await Future<void>.delayed(const Duration(milliseconds: 600));
    } else {
      await _utama.forward().orCancel.catchError((_) {});
    }
    if (!mounted) return;
    await _pudar.forward().orCancel.catchError((_) {});
    if (mounted) widget.onSelesai();
  }

  @override
  void dispose() {
    _utama.dispose();
    _pudar.dispose();
    super.dispose();
  }

  /// Nilai 0–1 dari [_utama] di dalam rentang [mulai, akhir], dengan kurva.
  double _rentang(double mulai, double akhir, [Curve kurva = Curves.easeInOutCubic]) =>
      kurva.transform(((_utama.value - mulai) / (akhir - mulai)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final lebar = math.min(MediaQuery.sizeOf(context).width * 0.62, 320.0);
    return FadeTransition(
      opacity: ReverseAnimation(_pudar),
      // Material: splash berada di atas Navigator, jadi butuh gaya teks dasar sendiri.
      child: Material(
        color: warnaLatarSplash,
        child: Semantics(
          label: 'RopReny Maps',
          child: AnimatedBuilder(
            animation: _utama,
            builder: (context, _) {
              final ruas = [_rentang(0.0, 0.24), _rentang(0.2, 0.36), _rentang(0.32, 0.5)];
              final gambar = _rentang(0.48, 0.56, Curves.easeOut);
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: lebar,
                      height: lebar * _ukuranMark.height / _ukuranMark.width,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Garis vektor yang "tergambar" tetap penuh di bawah; gambar logo asli memudar masuk
                          // di atasnya (bukan saling-pudar) agar tidak ada momen logo meredup.
                          if (gambar < 1) CustomPaint(painter: _PelukisGaris(ruas)),
                          if (gambar > 0)
                            Opacity(
                              opacity: gambar,
                              child: Image.asset('assets/images/logo_mark.png', fit: BoxFit.contain),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),
                    _Nama(teks: _nama, nilai: (i) => _rentang(0.5 + i * 0.03, 0.5 + i * 0.03 + 0.1, Curves.easeOut)),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Nama aplikasi yang muncul huruf per huruf (pudar masuk + naik sedikit).
class _Nama extends StatelessWidget {
  const _Nama({required this.teks, required this.nilai});

  final String teks;
  final double Function(int indeks) nilai;

  @override
  Widget build(BuildContext context) {
    final gaya = AppTypography.headlineMd.copyWith(
      color: const Color(0xFFF4F1EA),
      fontWeight: FontWeight.w600,
      letterSpacing: 1.2,
    );
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, huruf) in teks.split('').indexed)
            Opacity(
              opacity: nilai(i),
              child: Transform.translate(
                offset: Offset(0, 10 * (1 - nilai(i))),
                child: Text(huruf == ' ' ? ' ' : huruf, style: gaya),
              ),
            ),
        ],
      ),
    );
  }
}

/// Melukis tiap ruas garis logo sejauh [progres]-nya, menyapu searah ruas.
class _PelukisGaris extends CustomPainter {
  _PelukisGaris(this.progres);

  final List<double> progres;

  @override
  void paint(Canvas canvas, Size size) {
    final skala = size.width / _ukuranMark.width;
    canvas.scale(skala);
    final cat = Paint()..color = warnaLogo;
    for (final (i, (titik, awal, akhir)) in _ruas.indexed) {
      final t = progres[i];
      if (t <= 0) continue;
      final bentuk = Path()..addPolygon(titik, true);
      if (t >= 1) {
        canvas.drawPath(bentuk, cat);
        continue;
      }
      // Setengah bidang di belakang garis sapuan (tegak lurus arah ruas).
      final arah = akhir - awal;
      final d = arah / arah.distance;
      final n = Offset(-d.dy, d.dx);
      final batas = awal + arah * t;
      const jauh = 2000.0;
      final sapuan = Path()
        ..addPolygon([
          batas + n * jauh,
          batas - n * jauh,
          batas - n * jauh - d * jauh,
          batas + n * jauh - d * jauh,
        ], true);
      canvas.drawPath(Path.combine(PathOperation.intersect, bentuk, sapuan), cat);
    }
  }

  @override
  bool shouldRepaint(_PelukisGaris old) => true;
}

/// Membungkus aplikasi dengan layar pembuka sampai animasinya selesai.
class SplashGerbang extends ConsumerStatefulWidget {
  const SplashGerbang({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SplashGerbang> createState() => _SplashGerbangState();
}

class _SplashGerbangState extends ConsumerState<SplashGerbang> {
  late bool _tampil = ref.read(tampilkanSplashProvider);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_tampil) Positioned.fill(child: SplashLogo(onSelesai: () => setState(() => _tampil = false))),
      ],
    );
  }
}
