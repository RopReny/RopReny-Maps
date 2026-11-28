import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../../data/models/gunung.dart';
import '../../peta/map/satelit_offline.dart';

/// Mengunduh paket peta offline sebuah gunung dan memberi kabar lewat snackbar.
Future<void> unduhPaket(BuildContext context, WidgetRef ref, String gunungId) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(content: Text('Mengunduh paket peta… Biarkan aplikasi terbuka.')));
  final galat = await ref.read(daftarGunungProvider.notifier).unduh(gunungId);
  if (messenger.mounted) {
    messenger.showSnackBar(SnackBar(content: Text(galat ?? 'Paket peta tersimpan. Siap dipakai tanpa sinyal.')));
  }
}

Future<void> unduhSatelit(BuildContext context, WidgetRef ref, Gunung gunung) async {
  final messenger = ScaffoldMessenger.of(context);
  final galat = await ref.read(paketSatelitProvider.notifier).unduh(gunung);
  if (messenger.mounted) {
    messenger.showSnackBar(
      SnackBar(content: Text(galat ?? 'Peta satelit & 3D ${gunung.nama} tersimpan. Bisa dipakai tanpa sinyal.')),
    );
  }
}
