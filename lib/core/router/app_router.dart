import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/cuaca/screens/cuaca_screen.dart';
import '../../features/darurat/screens/darurat_screen.dart';
import '../../features/gunung/widgets/akses_gunung.dart';
import '../../features/gunung/screens/detail_gunung_screen.dart';
import '../../features/gunung/screens/pilih_gunung_screen.dart';
import '../../features/jalur/screens/gambar_jalur_screen.dart';
import '../../features/jalur/screens/kelola_titik_screen.dart';
import '../../features/jalur/screens/bandingkan_jalur_screen.dart';
import '../../features/jalur/screens/detail_jalur_screen.dart';
import '../../features/jalur/screens/jalur_screen.dart';
import '../../features/jalur/screens/rencana_pendakian_screen.dart';
import '../../features/kompas/screens/kompas_screen.dart';
import '../../features/onboarding/onboarding_state.dart';
import '../../features/onboarding/screens/izin_lokasi_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/pendakian/screens/ringkasan_screen.dart';
import '../../features/persiapan/screens/perlengkapan_screen.dart';
import '../../features/peta/screens/peta_layar_penuh_screen.dart';
import '../../features/peta/screens/peta_navigasi_screen.dart';
import '../../features/peta/screens/peta_peringatan_screen.dart';
import '../../features/profil/screens/pengaturan_screen.dart';
import '../../features/profil/screens/saya_screen.dart';
import '../widgets/main_shell.dart';
import 'routes.dart';
import '../../features/peta/peta_state.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: Routes.pilihGunung,
    redirect: (context, state) {
      final selesai = ref.read(onboardingSelesaiProvider);
      final diOnboarding = state.matchedLocation.startsWith('/onboarding');
      if (!selesai && !diOnboarding) return Routes.onboarding1;
      return null;
    },
    routes: [
      // ── Alur 1: onboarding ─────────────────────────────────────────
      GoRoute(path: Routes.onboarding1, builder: (_, _) => const OnboardingScreen(langkah: 1)),
      GoRoute(path: Routes.onboarding2, builder: (_, _) => const OnboardingScreen(langkah: 2)),
      GoRoute(path: Routes.izinLokasi, builder: (_, _) => const IzinLokasiScreen()),

      // ── Alur 2: persiapan ──────────────────────────────────────────
      GoRoute(
        path: Routes.pilihGunung,
        builder: (_, _) => const PilihGunungScreen(),
        routes: [
          GoRoute(
            path: ':gunungId',
            builder: (_, s) => AksesGunung(
              gunungId: s.pathParameters['gunungId']!,
              child: DetailGunungScreen(gunungId: s.pathParameters['gunungId']!),
            ),
            routes: [
              GoRoute(
                path: 'jalur/:jalurId',
                builder: (_, s) => AksesGunung(
                  gunungId: s.pathParameters['gunungId']!,
                  child: DetailJalurScreen(
                    gunungId: s.pathParameters['gunungId']!,
                    jalurId: s.pathParameters['jalurId']!,
                  ),
                ),
              ),
              GoRoute(
                path: 'bandingkan',
                builder: (_, s) => AksesGunung(
                  gunungId: s.pathParameters['gunungId']!,
                  child: BandingkanJalurScreen(gunungId: s.pathParameters['gunungId']!),
                ),
              ),
              GoRoute(
                path: 'rencana',
                builder: (_, s) => AksesGunung(
                  gunungId: s.pathParameters['gunungId']!,
                  child: RencanaPendakianScreen(gunungId: s.pathParameters['gunungId']!),
                ),
              ),
            ],
          ),
        ],
      ),

      // ── Alur 3 & 4: bottom navigation ──────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.peta,
                // 09, atau 12 bila ada ?peringatan=percabangan|salah-jalur|keluar-jalur
                builder: (_, s) {
                  final p = s.uri.queryParameters['peringatan'];
                  return AksesGunung(
                    child: p == null
                        ? const PetaNavigasiScreen()
                        : PetaPeringatanScreen(key: ValueKey(p), jenis: JenisPeringatan.dari(p)),
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.jalur,
                builder: (_, _) => const AksesGunung(child: JalurScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.perlengkapan, builder: (_, _) => const PerlengkapanScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: Routes.cuaca, builder: (_, _) => const CuacaScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: Routes.saya,
                builder: (_, _) => const SayaScreen(),
                routes: [
                  GoRoute(
                    path: 'pengaturan',
                    parentNavigatorKey: _rootKey,
                    builder: (_, _) => const PengaturanScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),

      // ── Layar penuh di luar shell ──────────────────────────────────
      GoRoute(path: Routes.darurat, parentNavigatorKey: _rootKey, builder: (_, _) => const DaruratScreen()),
      GoRoute(path: Routes.kompas, parentNavigatorKey: _rootKey, builder: (_, _) => const KompasScreen()),
      GoRoute(
        path: '/gambar-jalur/:gunungId',
        parentNavigatorKey: _rootKey,
        builder: (_, s) => AksesGunung(
          gunungId: s.pathParameters['gunungId']!,
          child: GambarJalurScreen(gunungId: s.pathParameters['gunungId']!),
        ),
      ),
      GoRoute(
        path: '/gambar-jalur/:gunungId/titik/:jalurId',
        parentNavigatorKey: _rootKey,
        builder: (_, s) => AksesGunung(
          gunungId: s.pathParameters['gunungId']!,
          child: KelolaTitikScreen(gunungId: s.pathParameters['gunungId']!, jalurId: s.pathParameters['jalurId']!),
        ),
      ),
      GoRoute(
        path: Routes.petaLayarPenuh,
        parentNavigatorKey: _rootKey,
        builder: (_, _) => const AksesGunung(child: PetaLayarPenuhScreen()),
      ),
      GoRoute(
        path: '/ringkasan/:trackId',
        parentNavigatorKey: _rootKey,
        builder: (_, s) => RingkasanScreen(
          trackId: s.pathParameters['trackId']!,
          dariRiwayat: s.uri.queryParameters['riwayat'] == '1',
        ),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
