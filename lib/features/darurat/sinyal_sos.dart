import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:torch_light/torch_light.dart';

/// Perangkat keras sinyal darurat: lampu kilat (senter) & speaker.
abstract interface class AlatSinyal {
  Future<bool> adaSenter();
  Future<void> senter(bool nyala);
  Future<void> peluit(bool bunyi);
}

class AlatSinyalPerangkat implements AlatSinyal {
  AlatSinyalPerangkat();

  AudioPlayer? _pemutar;

  @override
  Future<bool> adaSenter() async {
    try {
      return await TorchLight.isTorchAvailable();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> senter(bool nyala) async {
    try {
      nyala ? await TorchLight.enableTorch() : await TorchLight.disableTorch();
    } catch (_) {
      // Kamera sedang dipakai aplikasi lain / tidak ada lampu kilat: abaikan satu kedipan.
    }
  }

  @override
  Future<void> peluit(bool bunyi) async {
    if (!bunyi) {
      await _pemutar?.stop();
      return;
    }
    final p = _pemutar ??= AudioPlayer();
    await p.setReleaseMode(ReleaseMode.loop);
    await p.setVolume(1);
    // Pola SOS peluit (··· ––– ···) berulang, 3,1 kHz — nada yang paling jauh terdengar di hutan.
    await p.play(AssetSource('audio/peluit_sos.wav'));
  }
}

final alatSinyalProvider = Provider<AlatSinyal>((ref) => AlatSinyalPerangkat());

/// Keadaan sinyal SOS yang sedang aktif.
typedef KeadaanSinyal = ({bool senter, bool peluit});

final sinyalSosProvider = NotifierProvider<SinyalSosNotifier, KeadaanSinyal>(SinyalSosNotifier.new);

/// Pola kedip SOS kode Morse: titik 0,25 s, garis 0,75 s, jeda antarhuruf 0,75 s, antarulang 1,75 s.
const polaSosMs = <(bool, int)>[
  (true, 250), (false, 250), (true, 250), (false, 250), (true, 250), (false, 750), // S
  (true, 750), (false, 250), (true, 750), (false, 250), (true, 750), (false, 750), // O
  (true, 250), (false, 250), (true, 250), (false, 250), (true, 250), (false, 1750), // S
];

class SinyalSosNotifier extends Notifier<KeadaanSinyal> {
  Timer? _timer;
  int _langkah = 0;

  @override
  KeadaanSinyal build() {
    final alat = ref.read(alatSinyalProvider);
    ref.onDispose(() {
      _timer?.cancel();
      alat.senter(false);
      alat.peluit(false);
    });
    return (senter: false, peluit: false);
  }

  Future<bool> senter(bool nyala) async {
    final alat = ref.read(alatSinyalProvider);
    _timer?.cancel();
    if (!nyala) {
      await alat.senter(false);
      state = (senter: false, peluit: state.peluit);
      return true;
    }
    if (!await alat.adaSenter()) return false;
    state = (senter: true, peluit: state.peluit);
    _langkah = 0;
    _kedip();
    return true;
  }

  void _kedip() {
    if (!state.senter) return;
    final (nyala, ms) = polaSosMs[_langkah % polaSosMs.length];
    ref.read(alatSinyalProvider).senter(nyala);
    _langkah++;
    _timer = Timer(Duration(milliseconds: ms), _kedip);
  }

  Future<void> peluit(bool bunyi) async {
    state = (senter: state.senter, peluit: bunyi);
    await ref.read(alatSinyalProvider).peluit(bunyi);
  }

  Future<void> matikanSemua() async {
    await senter(false);
    await peluit(false);
  }
}
