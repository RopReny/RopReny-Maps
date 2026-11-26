import 'package:share_plus/share_plus.dart';

import '../../core/utils/format.dart';
import '../../data/models/gunung.dart';
import '../../data/models/jalur.dart';

/// Teks berbagi (WhatsApp, SMS, dll.) untuk gunung, jalur, dan rencana pendakian.
/// Rencana sengaja lengkap: dibagikan ke keluarga/teman sebagai bekal bila terjadi keadaan darurat.

String _koord(PosPendakian p) =>
    p.lokasi == null ? '' : ' — ${p.lokasi!.lat.toStringAsFixed(5)}, ${p.lokasi!.lon.toStringAsFixed(5)}';

String teksGunung(Gunung g, List<Jalur> jalur) {
  final b = StringBuffer()
    ..writeln('${g.nama} (${Fmt.mdpl(g.ketinggian)})')
    ..writeln('${g.wilayah}, ${g.provinsi}')
    ..writeln('Puncak: ${g.pusat.lat.toStringAsFixed(5)}, ${g.pusat.lon.toStringAsFixed(5)}');
  if (jalur.isEmpty) {
    b.writeln('Jalur belum dipetakan di RopReny Maps.');
  } else {
    b.writeln('\nJalur:');
    for (final j in jalur) {
      b.writeln('• ${j.namaLengkap}: ${Fmt.km(j.jarakKm)}, naik +${j.elevasiNaik} m, ${j.waktu} jam');
    }
  }
  b.write('\nDibagikan dari RopReny Maps');
  return b.toString();
}

String teksJalur(Gunung g, Jalur j) {
  final b = StringBuffer()
    ..writeln('${j.namaLengkap} — ${g.nama}')
    ..writeln('${Fmt.km(j.jarakKm)} · naik +${j.elevasiNaik} m · ${j.waktu} jam')
    ..writeln('Basecamp: ${j.basecamp.nama} (${Fmt.mdpl(j.basecamp.ketinggian)})')
    ..writeln('Mata air: ${j.mataAir}')
    ..writeln('\nPos:');
  for (final p in j.pos) {
    b.writeln('• ${p.nama} (${Fmt.mdpl(p.elevasi)})${_koord(p)}');
  }
  b.write('\nDibagikan dari RopReny Maps');
  return b.toString();
}

String teksRencana(Gunung g, Jalur naik, Jalur turun, {required String estimasi}) {
  final b = StringBuffer()
    ..writeln('RENCANA PENDAKIAN — ${g.nama}')
    ..writeln('Naik via ${naik.namaLengkap} (basecamp ${naik.basecamp.nama})')
    ..writeln('Turun via ${turun.namaLengkap} (basecamp ${turun.basecamp.nama})')
    ..writeln('Estimasi total: $estimasi')
    ..writeln('\nPos jalur naik:');
  for (final p in naik.pos) {
    b.writeln('• ${p.nama} (${Fmt.mdpl(p.elevasi)})${_koord(p)}');
  }
  if (turun.id != naik.id) {
    b.writeln('\nPos jalur turun:');
    for (final p in turun.pos.reversed) {
      b.writeln('• ${p.nama} (${Fmt.mdpl(p.elevasi)})${_koord(p)}');
    }
  }
  b
    ..writeln('\nBila saya tidak memberi kabar sesuai jadwal, hubungi 112 / SAR setempat dan sebutkan rencana ini.')
    ..write('Dibagikan dari RopReny Maps');
  return b.toString();
}

Future<void> bagikanTeks(String teks, {String? judul}) =>
    SharePlus.instance.share(ShareParams(text: teks, subject: judul));
