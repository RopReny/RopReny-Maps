import '../katalog/katalog.dart';
import '../models/gunung.dart';
import '../models/jalur.dart';

/// Kontrak sumber data gunung & jalur. Implementasi sekarang membaca katalog bawaan;
/// bisa diganti sumber lain (server/aset JSON) tanpa mengubah layar.
abstract interface class GunungRepository {
  List<Gunung> semuaGunung();
  List<Jalur> jalurGunung(String gunungId);
  Jalur? jalur(String jalurId);
}

class KatalogGunungRepository implements GunungRepository {
  const KatalogGunungRepository();

  @override
  List<Gunung> semuaGunung() => Katalog.gunung;

  @override
  List<Jalur> jalurGunung(String gunungId) => Katalog.jalur.where((j) => j.gunungId == gunungId).toList();

  @override
  Jalur? jalur(String jalurId) {
    for (final j in Katalog.jalur) {
      if (j.id == jalurId) return j;
    }
    return null;
  }
}
