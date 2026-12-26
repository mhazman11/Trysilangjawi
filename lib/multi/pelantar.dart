// Mode Multiplayer – lapisan nipis di atas pangkalan data langsung.
//
// [PelantarRtdb]   : Firebase Realtime Database (permainan sebenar).
// [PelantarIngatan]: dalam ingatan sahaja (ujian automatik & demo).

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../papan_dalam_talian.dart';

/// Digantikan dengan jam server ketika ditulis.
const masaServer = _MasaServer();

class _MasaServer {
  const _MasaServer();
}

abstract class Pelantar {
  /// Id pemain, atau null jika tidak dapat disambung.
  Future<String?> masuk();

  Future<Object?> baca(String laluan);

  Stream<Object?> pantau(String laluan);

  Future<void> tulis(String laluan, Object? nilai);

  Future<void> kemas(String laluan, Map<String, Object?> nilai);

  /// Tulis hanya jika [laluan] masih kosong. Pulangkan false jika sudah ada.
  Future<bool> tulisJikaKosong(String laluan, Object nilai);

  /// Server menulis [nilai] sendiri bila sambungan peranti ini terputus.
  Future<void> bilaPutus(String laluan, Map<String, Object?> nilai);

  Future<void> batalBilaPutus(String laluan);

  /// Beza jam server dengan jam peranti (milisaat).
  Stream<int> get bezaJam;

  Stream<bool> get bersambung;
}

class PelantarRtdb implements Pelantar {
  FirebaseDatabase get _db => FirebaseDatabase.instanceFor(
      app: Firebase.app(), databaseURL: Firebase.app().options.databaseURL);

  static Object? _tukar(Object? v) => switch (v) {
        _MasaServer() => ServerValue.timestamp,
        Map() => {for (final e in v.entries) '${e.key}': _tukar(e.value)},
        _ => v,
      };

  static Map<String, Object?> _peta(Map<String, Object?> v) => {for (final e in v.entries) e.key: _tukar(e.value)};

  @override
  Future<String?> masuk() async {
    await PapanDalamTalian.mula();
    return PapanDalamTalian.aktif ? FirebaseAuth.instance.currentUser?.uid : null;
  }

  @override
  Future<Object?> baca(String laluan) async => (await _db.ref(laluan).get()).value;

  @override
  Stream<Object?> pantau(String laluan) => _db.ref(laluan).onValue.map((e) => e.snapshot.value);

  @override
  Future<void> tulis(String laluan, Object? nilai) => _db.ref(laluan).set(_tukar(nilai));

  @override
  Future<void> kemas(String laluan, Map<String, Object?> nilai) => _db.ref(laluan).update(_peta(nilai));

  @override
  Future<bool> tulisJikaKosong(String laluan, Object nilai) async {
    final h = await _db.ref(laluan).runTransaction(
        (ada) => ada == null ? Transaction.success(_tukar(nilai)) : Transaction.abort(),
        applyLocally: false);
    return h.committed;
  }

  @override
  Future<void> bilaPutus(String laluan, Map<String, Object?> nilai) =>
      _db.ref(laluan).onDisconnect().update(_peta(nilai));

  @override
  Future<void> batalBilaPutus(String laluan) => _db.ref(laluan).onDisconnect().cancel();

  @override
  Stream<int> get bezaJam => pantau('.info/serverTimeOffset').map((v) => (v as num?)?.toInt() ?? 0);

  @override
  Stream<bool> get bersambung => pantau('.info/connected').map((v) => v == true);
}

/// Pangkalan data kongsi dalam ingatan; setiap pemain ada [PelantarIngatan] sendiri.
class ServerIngatan {
  final Map<String, Object?> akar = {};
  final _ubah = StreamController<void>.broadcast(sync: true);

  /// Jam server (boleh dimajukan dalam ujian).
  int Function() jam = () => DateTime.now().millisecondsSinceEpoch;

  Object? _tukar(Object? v) => switch (v) {
        _MasaServer() => jam(),
        Map() => {
            for (final e in v.entries)
              if (e.value != null) '${e.key}': _tukar(e.value)
          },
        _ => v,
      };

  Object? baca(String laluan) {
    Object? n = akar;
    for (final k in laluan.split('/')) {
      if (n is! Map) return null;
      n = n[k];
    }
    return _salin(n);
  }

  static Object? _salin(Object? v) => v is Map ? {for (final e in v.entries) e.key: _salin(e.value)} : v;

  void tulis(String laluan, Object? nilai) {
    final k = laluan.split('/');
    var n = akar;
    for (final x in k.take(k.length - 1)) {
      n = (n[x] ??= <String, Object?>{}) as Map<String, Object?>;
    }
    final v = _tukar(nilai);
    if (v == null || (v is Map && v.isEmpty)) {
      n.remove(k.last);
    } else {
      n[k.last] = v is Map ? Map<String, Object?>.from(v) : v;
    }
    _ubah.add(null);
  }
}

class PelantarIngatan implements Pelantar {
  PelantarIngatan(this.server, this.id);

  final ServerIngatan server;
  final String? id;
  final _bilaPutus = <String, Map<String, Object?>>{};
  final _sambung = StreamController<bool>.broadcast(sync: true);
  bool _hidup = true;

  /// Tiru internet terputus / bersambung semula.
  void setSambungan(bool ya) {
    if (ya == _hidup) return;
    _hidup = ya;
    if (!ya) {
      _bilaPutus.forEach((l, v) => v.forEach((k, x) => server.tulis('$l/$k', x)));
      _bilaPutus.clear();
    }
    _sambung.add(ya);
  }

  @override
  Future<String?> masuk() async => id;

  @override
  Future<Object?> baca(String laluan) async => server.baca(laluan);

  @override
  Stream<Object?> pantau(String laluan) {
    late final StreamController<Object?> c;
    StreamSubscription<void>? s;
    String? lalu;
    void hantar() {
      final v = server.baca(laluan);
      if ('$v' == lalu) return;
      lalu = '$v';
      c.add(v);
    }

    c = StreamController<Object?>(
      onListen: () {
        hantar();
        s = server._ubah.stream.listen((_) => hantar());
      },
      onCancel: () => s?.cancel(),
    );
    return c.stream;
  }

  @override
  Future<void> tulis(String laluan, Object? nilai) async => server.tulis(laluan, nilai);

  @override
  Future<void> kemas(String laluan, Map<String, Object?> nilai) async =>
      nilai.forEach((k, v) => server.tulis('$laluan/$k', v));

  @override
  Future<bool> tulisJikaKosong(String laluan, Object nilai) async {
    if (server.baca(laluan) != null) return false;
    server.tulis(laluan, nilai);
    return true;
  }

  @override
  Future<void> bilaPutus(String laluan, Map<String, Object?> nilai) async => _bilaPutus[laluan] = nilai;

  @override
  Future<void> batalBilaPutus(String laluan) async => _bilaPutus.remove(laluan);

  @override
  Stream<int> get bezaJam => Stream.value(0);

  @override
  Stream<bool> get bersambung async* {
    yield _hidup;
    yield* _sambung.stream;
  }
}
