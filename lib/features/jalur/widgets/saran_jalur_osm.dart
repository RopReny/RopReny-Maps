import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/format.dart';
import '../../../data/jalur_pengguna.dart';
import '../../../data/models/gunung.dart';
import '../cari_jalur_osm.dart';
import '../tambah_jalur.dart';

/// Kartu di Detail Gunung (gunung tanpa jalur): jalur yang otomatis ditemukan di OpenStreetMap.
/// [onTersimpan] menerima id jalur baru setelah pengguna menyimpannya.
class SaranJalurOsm extends ConsumerStatefulWidget {
  const SaranJalurOsm({super.key, required this.gunung, required this.onTersimpan});

  final Gunung gunung;
  final ValueChanged<String> onTersimpan;

  @override
  ConsumerState<SaranJalurOsm> createState() => _SaranJalurOsmState();
}

class _SaranJalurOsmState extends ConsumerState<SaranJalurOsm> {
  String? _memproses;

  Future<void> _pakai(JalurOsm j) async {
    setState(() => _memproses = j.nama);
    final titik = await titikDenganElevasi(ref, j.garis);
    if (!mounted) return;
    setState(() => _memproses = null);
    final draf = DrafJalur.dari(titik: titik, gunung: widget.gunung);
    final nama = j.nama.replaceFirst(RegExp(r'^jalur (pendakian )?(gunung |gn\.? )?', caseSensitive: false), '').trim();
    final id = await showSimpanJalurSheet(
      context,
      gunung: widget.gunung,
      draf: draf,
      namaAwal: nama.isEmpty ? j.nama : nama,
      asal: 'OpenStreetMap (© kontributor OpenStreetMap)',
    );
    if (id != null) widget.onTersimpan(id);
  }

  @override
  Widget build(BuildContext context) {
    final hasil = ref.watch(jalurOsmProvider(widget.gunung.id));
    Widget kartu({
      required IconData ikon,
      required String judul,
      required String isi,
      Widget? aksi,
      List<Widget> isiBawah = const [],
    }) => Material(
      color: AppColors.card,
      borderRadius: AppRadius.card,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(ikon, color: AppColors.navy),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(judul, style: AppTypography.titleMd),
                      Text(isi, style: AppTypography.bodySm),
                    ],
                  ),
                ),
                ?aksi,
              ],
            ),
            ...isiBawah,
          ],
        ),
      ),
    );

    return hasil.when(
      loading: () => kartu(
        ikon: Symbols.travel_explore,
        judul: 'Mencari jalur otomatis…',
        isi: 'Memeriksa jalan setapak di OpenStreetMap sekitar puncak.',
        aksi: const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
      ),
      error: (_, _) => kartu(
        ikon: Symbols.cloud_off,
        judul: 'Jalur otomatis belum bisa dicari',
        isi: 'Perlu internet untuk mencari jalur di OpenStreetMap.',
        aksi: TextButton(
          onPressed: () => ref.invalidate(jalurOsmProvider(widget.gunung.id)),
          child: const Text('Coba lagi'),
        ),
      ),
      data: (daftar) => daftar.isEmpty
          ? kartu(
              ikon: Symbols.search_off,
              judul: 'Tidak ada jalur di OpenStreetMap',
              isi: 'Belum ada yang memetakan jalan setapak ke puncak ini. Tambahkan jalurnya sendiri di bawah.',
            )
          : kartu(
              ikon: Symbols.auto_awesome,
              judul: 'Jalur ditemukan otomatis',
              isi: '${daftar.length} jalur menuju puncak dari OpenStreetMap. Pilih satu untuk dipakai navigasi.',
              isiBawah: [
                for (final j in daftar) ...[
                  const SizedBox(height: 10),
                  Material(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
                      title: Text(j.nama, style: AppTypography.titleMd.copyWith(fontSize: 15)),
                      subtitle: Text(
                        '${Fmt.km(j.panjangM / 1000)} · berakhir ${Fmt.ribuan(j.akhirKePuncakM.round())} m dari puncak',
                        style: AppTypography.bodySm,
                      ),
                      trailing: _memproses == j.nama
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                          : FilledButton.tonal(
                              onPressed: _memproses != null ? null : () => _pakai(j),
                              child: const Text('Pakai'),
                            ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'Data © kontributor OpenStreetMap. Periksa kembali sebelum mendaki — jalur di OSM bisa belum lengkap.',
                  style: AppTypography.bodySm,
                ),
              ],
            ),
    );
  }
}
