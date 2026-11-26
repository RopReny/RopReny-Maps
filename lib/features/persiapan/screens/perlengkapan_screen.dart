import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/cards.dart';
import '../../../core/widgets/chips.dart';
import '../../../core/widgets/tab_app_bar.dart';
import '../../../data/providers.dart';
import '../../cuaca/cuaca_service.dart';
import '../../jalur/rencana_state.dart';
import '../../navigasi/navigasi_provider.dart';
import '../perlengkapan.dart';

/// Tab Perlengkapan: daftar barang bawaan milik pengguna, lengkap dengan jumlahnya.
class PerlengkapanScreen extends ConsumerWidget {
  const PerlengkapanScreen({super.key});

  Future<void> _menu(BuildContext context, WidgetRef ref, String aksi) async {
    final n = ref.read(perlengkapanProvider.notifier);
    switch (aksi) {
      case 'templat':
        final jumlah = n.isiTemplat();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              jumlah == 0 ? 'Semua barang templat sudah ada di daftar.' : '$jumlah barang templat ditambahkan.',
            ),
          ),
        );
      case 'centang':
        n.kosongkanCentang();
      case 'hapus':
        final ya = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Hapus semua barang?'),
            content: const Text('Daftar perlengkapan akan dikosongkan.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.red),
                onPressed: () => Navigator.pop(c, true),
                child: const Text('Hapus'),
              ),
            ],
          ),
        );
        if (ya == true) n.hapusSemua();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(perlengkapanProvider);
    final gunungId = ref.watch(rencanaProvider)?.gunungId ?? gunungAktifDefault;
    final gunung = ref.watch(gunungProvider(gunungId));
    final cuaca = ref.watch(cuacaProvider(gunungId)).value?.puncak;

    final dingin = cuaca != null && cuaca.suhuMin24 < 12;
    final hujan = cuaca != null && cuaca.hujanMaks24 >= 40;
    String? alasanPenting(BarangBawaan b) {
      if (b.kondisi == KondisiBarang.dingin && dingin) return 'Puncak ${cuaca.suhuMin24.round()}°C';
      if (b.kondisi == KondisiBarang.hujan && hujan) return 'Hujan ${cuaca.hujanMaks24}%';
      if (b.wajib) return 'Wajib';
      return null;
    }

    final dikemas = daftar.where((b) => b.dikemas).length;
    final penting = daftar.where((b) => alasanPenting(b) != null).toList();
    final pentingBelum = penting.where((b) => !b.dikemas).length;

    return Scaffold(
      appBar: TabAppBar(
        title: 'Perlengkapan',
        status: PopupMenuButton<String>(
          tooltip: 'Menu perlengkapan',
          icon: const Icon(Symbols.more_vert),
          onSelected: (a) => _menu(context, ref, a),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'templat', child: Text('Tambah dari templat')),
            PopupMenuItem(value: 'centang', child: Text('Kosongkan centang')),
            PopupMenuItem(value: 'hapus', child: Text('Hapus semua barang')),
          ],
        ),
      ),
      floatingActionButton: daftar.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: () => showFormBarang(context, ref),
              backgroundColor: AppColors.navy,
              foregroundColor: AppColors.white,
              icon: const Icon(Symbols.add),
              label: const Text('Tambah Barang'),
            ),
      body: daftar.isEmpty
          ? _Kosong(
              onTemplat: () => ref.read(perlengkapanProvider.notifier).isiTemplat(),
              onTambah: () => showFormBarang(context, ref),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md, AppSpacing.page, 96),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              dikemas == daftar.length
                                  ? 'Ransel siap!'
                                  : '$dikemas dari ${daftar.length} sudah dikemas',
                              style: AppTypography.headlineSm,
                            ),
                          ),
                          if (pentingBelum > 0)
                            StatusChip(label: '$pentingBelum penting belum', tone: ChipTone.danger)
                          else
                            const StatusChip(label: 'Penting lengkap', tone: ChipTone.success),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: AppRadius.pill,
                        child: LinearProgressIndicator(
                          value: dikemas / daftar.length,
                          minHeight: 8,
                          color: dikemas == daftar.length ? AppColors.green : AppColors.orange,
                          backgroundColor: AppColors.surfaceHigh,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        cuaca == null
                            ? 'Buka tab Cuaca saat ada sinyal agar barang penting menyesuaikan suhu & hujan di puncak.'
                            : 'Prakiraan 24 jam puncak ${gunung?.nama ?? ''}: min ${cuaca.suhuMin24.round()}°C, '
                                  'peluang hujan ${cuaca.hujanMaks24}%.',
                        style: AppTypography.bodySm,
                      ),
                    ],
                  ),
                ),
                for (final k in KategoriBarang.values)
                  if (daftar.any((b) => b.kategori == k)) ...[
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Icon(k.ikon, color: AppColors.navy, size: 22),
                        const SizedBox(width: 8),
                        Expanded(child: Text(k.label, style: AppTypography.headlineSm)),
                        Text(
                          '${daftar.where((b) => b.kategori == k && b.dikemas).length}/'
                          '${daftar.where((b) => b.kategori == k).length}',
                          style: AppTypography.labelMd,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final b in daftar.where((b) => b.kategori == k))
                      _BarisBarang(key: ValueKey(b.id), barang: b, alasan: alasanPenting(b)),
                  ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Ketuk barang untuk menandai sudah dikemas. Tekan lama untuk mengubah, geser ke kiri untuk menghapus.',
                  style: AppTypography.bodySm,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
    );
  }
}

class _Kosong extends StatelessWidget {
  const _Kosong({required this.onTemplat, required this.onTambah});

  final VoidCallback onTemplat;
  final VoidCallback onTambah;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Symbols.backpack, size: 56, color: AppColors.navy),
            const SizedBox(height: 12),
            Text('Belum ada daftar bawaan', style: AppTypography.headlineSm, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              'Catat barang yang kamu bawa beserta jumlahnya, lalu centang satu per satu saat mengemas ransel.',
              style: AppTypography.bodyMd,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Mulai dari Templat Pendakian',
              leadingIcon: Symbols.auto_awesome,
              onPressed: onTemplat,
            ),
            const SizedBox(height: 10),
            SoftButton(label: 'Tambah Barang Sendiri', icon: Symbols.add, expand: true, onPressed: onTambah),
          ],
        ),
      ),
    );
  }
}

class _BarisBarang extends ConsumerWidget {
  const _BarisBarang({super.key, required this.barang, required this.alasan});

  final BarangBawaan barang;

  /// Alasan barang ini penting (wajib / cuaca), null bila tidak.
  final String? alasan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.read(perlengkapanProvider.notifier);
    final b = barang;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Dismissible(
        key: ValueKey('hapus-${b.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(AppRadius.md)),
          child: const Icon(Symbols.delete, color: AppColors.white),
        ),
        onDismissed: (_) {
          final indeks = ref.read(perlengkapanProvider).indexWhere((x) => x.id == b.id);
          n.hapus(b.id);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('${b.nama} dihapus'),
                action: SnackBarAction(label: 'Urungkan', onPressed: () => n.kembalikan(b, indeks)),
              ),
            );
        },
        child: Material(
          color: b.dikemas ? AppColors.greenSoft : AppColors.card,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.md),
            onTap: () {
              HapticFeedback.selectionClick();
              n.toggleDikemas(b.id);
            },
            onLongPress: () => showFormBarang(context, ref, barang: b),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
              child: Row(
                children: [
                  Icon(
                    b.dikemas ? Symbols.check_box : Symbols.check_box_outline_blank,
                    color: b.dikemas ? AppColors.green : AppColors.outline,
                    fill: b.dikemas ? 1 : 0,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.nama,
                          style: AppTypography.labelMd.copyWith(
                            fontSize: 15,
                            letterSpacing: 0,
                            color: AppColors.ink,
                            decoration: b.dikemas ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        if (alasan != null && !b.dikemas)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: StatusChip(
                              label: alasan!,
                              tone: alasan == 'Wajib' ? ChipTone.danger : ChipTone.warning,
                            ),
                          ),
                      ],
                    ),
                  ),
                  _Stepper(jumlah: b.jumlah, satuan: b.satuan, onUbah: (j) => n.aturJumlah(b.id, j)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pengatur jumlah: − n satuan +.
class _Stepper extends StatelessWidget {
  const _Stepper({required this.jumlah, required this.satuan, required this.onUbah});

  final int jumlah;
  final String satuan;
  final ValueChanged<int> onUbah;

  @override
  Widget build(BuildContext context) {
    Widget tombol(IconData ikon, String label, VoidCallback? aksi) => IconButton(
      tooltip: label,
      onPressed: aksi,
      icon: Icon(ikon, size: 20),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.white,
        minimumSize: const Size(40, 40),
        fixedSize: const Size(40, 40),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        tombol(Symbols.remove, 'Kurangi', jumlah > 1 ? () => onUbah(jumlah - 1) : null),
        SizedBox(
          width: 52,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$jumlah',
                style: AppTypography.titleMd.copyWith(
                  color: AppColors.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(satuan, style: AppTypography.bodySm.copyWith(fontSize: 12), maxLines: 1),
            ],
          ),
        ),
        tombol(Symbols.add, 'Tambah', () => onUbah(jumlah + 1)),
      ],
    );
  }
}

/// Formulir tambah / ubah barang.
Future<void> showFormBarang(BuildContext context, WidgetRef ref, {BarangBawaan? barang}) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: _FormBarang(barang: barang),
    ),
  );
}

class _FormBarang extends ConsumerStatefulWidget {
  const _FormBarang({this.barang});

  final BarangBawaan? barang;

  @override
  ConsumerState<_FormBarang> createState() => _FormBarangState();
}

class _FormBarangState extends ConsumerState<_FormBarang> {
  late final _nama = TextEditingController(text: widget.barang?.nama);
  late var _jumlah = widget.barang?.jumlah ?? 1;
  late var _satuan = widget.barang?.satuan ?? 'buah';
  late var _kategori = widget.barang?.kategori ?? KategoriBarang.lainnya;

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  void _simpan() {
    final nama = _nama.text.trim();
    if (nama.isEmpty) return;
    final n = ref.read(perlengkapanProvider.notifier);
    final b = widget.barang;
    if (b == null) {
      n.tambah(nama: nama, kategori: _kategori, jumlah: _jumlah, satuan: _satuan);
    } else {
      n.ubah(b.copyWith(nama: nama, kategori: _kategori, jumlah: _jumlah, satuan: _satuan));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final ubah = widget.barang != null;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.page, 0, AppSpacing.page, AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(ubah ? 'Ubah Barang' : 'Tambah Barang', style: AppTypography.headlineSm),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _nama,
              autofocus: !ubah,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nama barang', hintText: 'mis. Trekking pole'),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _simpan(),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Jumlah', style: AppTypography.labelMd),
            const SizedBox(height: 6),
            Row(
              children: [
                _Stepper(jumlah: _jumlah, satuan: '', onUbah: (j) => setState(() => _jumlah = j)),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: satuanUmum.contains(_satuan) ? _satuan : 'buah',
                    decoration: const InputDecoration(labelText: 'Satuan'),
                    items: [for (final s in satuanUmum) DropdownMenuItem(value: s, child: Text(s))],
                    onChanged: (v) => setState(() => _satuan = v ?? 'buah'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Kategori', style: AppTypography.labelMd),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in KategoriBarang.values)
                  ChoiceChip(
                    avatar: Icon(k.ikon, size: 18),
                    label: Text(k.label),
                    selected: _kategori == k,
                    onSelected: (_) => setState(() => _kategori = k),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: ubah ? 'Simpan Perubahan' : 'Tambahkan',
              leadingIcon: Symbols.check,
              onPressed: _nama.text.trim().isEmpty ? null : _simpan,
            ),
          ],
        ),
      ),
    );
  }
}
