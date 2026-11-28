import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/format.dart';
import '../../../core/widgets/daftar_grup.dart';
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
    Widget status(String judul, String isi, {Widget? akhir}) => GrupDaftar(
      children: [BarisDaftar(judul: judul, isi: isi, akhir: akhir)],
    );

    return hasil.when(
      loading: () => status(
        'Mencari jalur otomatis…',
        'Memeriksa jalan setapak di OpenStreetMap sekitar puncak.',
        akhir: const Padding(
          padding: EdgeInsets.only(right: AppSpacing.sm),
          child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
        ),
      ),
      error: (_, _) => status(
        'Jalur otomatis belum bisa dicari',
        'Perlu internet untuk mencari jalur di OpenStreetMap.',
        akhir: TextButton(
          onPressed: () => ref.invalidate(jalurOsmProvider(widget.gunung.id)),
          child: const Text('Coba lagi'),
        ),
      ),
      data: (daftar) => daftar.isEmpty
          ? status(
              'Tidak ada jalur di OpenStreetMap',
              'Belum ada yang memetakan jalan setapak ke puncak ini. Tambahkan jalurnya sendiri di bawah.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GrupDaftar(
                  children: [
                    BarisDaftar(
                      judul: 'Jalur ditemukan otomatis',
                      isi: '${daftar.length} jalur menuju puncak dari OpenStreetMap. Pilih satu untuk navigasi.',
                    ),
                    for (final j in daftar)
                      BarisDaftar(
                        judul: j.nama,
                        isi:
                            '${Fmt.km(j.panjangM / 1000)} · berakhir ${Fmt.ribuan(j.akhirKePuncakM.round())} m '
                            'dari puncak',
                        akhir: _memproses == j.nama
                            ? const Padding(
                                padding: EdgeInsets.only(right: AppSpacing.sm),
                                child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5)),
                              )
                            : OutlinedButton(
                                style: OutlinedButton.styleFrom(minimumSize: const Size(80, 44)),
                                onPressed: _memproses != null ? null : () => _pakai(j),
                                child: const Text('Pakai'),
                              ),
                      ),
                  ],
                ),
                const CatatanGrup(
                  'Data © kontributor OpenStreetMap. Periksa kembali sebelum mendaki — jalur di OSM bisa belum lengkap.',
                ),
              ],
            ),
    );
  }
}
