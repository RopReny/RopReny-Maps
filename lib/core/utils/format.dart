/// Format angka gaya Indonesia: ribuan dengan titik, desimal dengan koma.
abstract final class Fmt {
  static String ribuan(int n) {
    final s = n.abs().toString();
    final buf = StringBuffer(n < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write('.');
      buf.write(s[i]);
    }
    return buf.toString();
  }

  static String desimal(double n, [int digit = 1]) => n.toStringAsFixed(digit).replaceAll('.', ',');

  static String mdpl(int n) => '${ribuan(n)} mdpl';

  static String km(double n) => '${desimal(n)} km';

  static String naik(int m) => '+${ribuan(m)} m';
}

/// Durasi jam:menit:detik, mis. 06:42:00.
String formatDurasi(Duration d) {
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(d.inHours)}:${dua(d.inMinutes % 60)}:${dua(d.inSeconds % 60)}';
}

/// Estimasi tiba ringkas, mis. ±1j 20m.
String formatEta(Duration d) {
  if (d.inMinutes < 1) return '< 1m';
  final j = d.inHours, m = d.inMinutes % 60;
  return j == 0 ? '±${m}m' : '±${j}j ${m}m';
}
