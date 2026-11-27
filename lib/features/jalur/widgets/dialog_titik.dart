import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/geo/geo.dart';
import '../../../data/jalur_pengguna.dart';
import '../../../data/models/jalur.dart';
import '../tambah_jalur.dart' show ikonJenisPos;

/// Dialog menandai / mengubah titik penting jalur: jenis (pos, mata air, camp, ...) + nama.
/// [nomorPos]: nomor untuk nama bawaan "Pos N". [awal]: titik yang sedang diubah.
Future<PosBaru?> showDialogTitik(BuildContext context, {required LatLon titik, required int nomorPos, PosBaru? awal}) =>
    showDialog<PosBaru>(
      context: context,
      builder: (_) => _DialogTitik(titik: titik, nomorPos: nomorPos, awal: awal),
    );

class _DialogTitik extends StatefulWidget {
  const _DialogTitik({required this.titik, required this.nomorPos, this.awal});

  final LatLon titik;
  final int nomorPos;
  final PosBaru? awal;

  @override
  State<_DialogTitik> createState() => _DialogTitikState();
}

class _DialogTitikState extends State<_DialogTitik> {
  late var _jenis = widget.awal?.jenis ?? JenisPos.pos;
  late final _nama = TextEditingController(text: widget.awal?.nama ?? 'Pos ${widget.nomorPos}');

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  /// Nama bawaan suatu jenis; diganti otomatis hanya bila pengguna belum mengetik nama sendiri.
  String _namaBawaan(JenisPos j) => j == JenisPos.pos ? 'Pos ${widget.nomorPos}' : j.label;

  void _pilih(JenisPos j) => setState(() {
    final masihBawaan = _nama.text.trim().isEmpty || _nama.text == _namaBawaan(_jenis);
    _jenis = j;
    if (masihBawaan) _nama.text = _namaBawaan(j);
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.awal == null ? 'Tandai Titik Penting' : 'Ubah Titik Penting'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final j in JenisPos.pilihanPengguna)
                ChoiceChip(
                  avatar: Icon(ikonJenisPos(j), size: 16),
                  label: Text(j.label),
                  selected: _jenis == j,
                  showCheckmark: false,
                  onSelected: (_) => _pilih(j),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _nama,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Nama', hintText: 'mis. Pos 2 Lembah Ramma'),
          ),
          if (_jenis == JenisPos.bahaya) ...[
            const SizedBox(height: 8),
            const Row(
              children: [
                Icon(Symbols.info, size: 16),
                SizedBox(width: 6),
                Expanded(child: Text('Tulis bahayanya di nama, mis. "Rawan longsor" atau "Jurang kiri".')),
              ],
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
        TextButton(
          onPressed: () => Navigator.pop(
            context,
            PosBaru(
              nama: _nama.text.trim().isEmpty ? _namaBawaan(_jenis) : _nama.text.trim(),
              jenis: _jenis,
              titik: widget.awal?.titik ?? widget.titik,
              elevasi: widget.awal?.elevasi,
            ),
          ),
          child: const Text('Simpan Titik'),
        ),
      ],
    );
  }
}
