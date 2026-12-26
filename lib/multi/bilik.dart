// Mode Multiplayer – satu bilik permainan (paling ramai 20 pemain).
//
// bilik/<kod>/info        : ketua, status (lobi | main), benih, masa mula
// bilik/<kod>/pemain/<uid>: nama, watak, sedia, putus
// bilik/<kod>/gerak/<uid> : kedudukan di padang (hanya dihantar ketika berjalan)
// bilik/<kod>/sapa/<uid>  : sapaan terakhir (nombor dalam [sapaan])
// bilik/<kod>/markah/<uid>: markah perlawanan semasa
//
// Peraturan keselamatan: database.rules.json

import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'pelantar.dart';

const hadPemain = 20;
const minPemain = 2;
const hadNama = 12;

/// Kiraan detik sebelum mula, tempoh mengeja dan pusingan bos (saat).
const saatSedia = 5, saatMain = 180, saatBos = 30;

/// Markah satu perkataan: 100 + bonus laju sehingga 50.
const markahKata = 100, bonusLaju = 50;

/// Sapaan siap sahaja (tiada taip bebas, selamat untuk murid).
const sapaan = [
  '👋', '😄', '👍', '🎉', //
  'Assalamualaikum!', 'Waalaikumussalam!', 'Hai semua!', 'Jom main!', 'Semoga berjaya!', 'Saya dah sedia!',
];

class RalatBilik implements Exception {
  const RalatBilik(this.mesej);
  final String mesej;
  @override
  String toString() => mesej;
}

int _n(Object? v) => (v as num?)?.toInt() ?? 0;
Map<Object?, Object?> _m(Object? v) => v is Map ? v : const {};

class PemainBilik {
  PemainBilik(this.uid, Object? v)
      : nama = '${_m(v)['nama'] ?? '?'}',
        watak = _n(_m(v)['watak']),
        sedia = _m(v)['sedia'] == true,
        putus = _m(v)['putus'] == true,
        masuk = _n(_m(v)['masuk']);

  final String uid, nama;
  final int watak, masuk;
  final bool sedia, putus;
}

class InfoBilik {
  InfoBilik(Object? v)
      : ketua = '${_m(v)['ketua'] ?? ''}',
        main = _m(v)['status'] == 'main',
        benih = _n(_m(v)['benih']),
        mula = _n(_m(v)['mula']),
        dicipta = _n(_m(v)['dicipta']);

  final String ketua;
  final bool main;
  final int benih, mula, dicipta;

  /// Masa server (ms) pemain boleh mula mengeja dan masa tamat.
  int get mulaEja => mula + saatSedia * 1000;
  int get tamat => mulaEja + saatMain * 1000;
}

/// Satu baris papan markah.
class BarisMarkah {
  const BarisMarkah(this.pemain, this.markah, this.perkataan, this.serangan);
  final PemainBilik pemain;
  final int markah, perkataan, serangan;
}

class Bilik extends ChangeNotifier {
  Bilik._(this._p, this.uid, this.kod);

  final Pelantar _p;
  final String uid, kod;

  InfoBilik info = InfoBilik(null);
  Map<String, PemainBilik> pemain = {};

  /// Kedudukan terakhir setiap pemain; dibaca terus oleh padang setiap
  /// bingkai, jadi tidak memanggil notifyListeners.
  final Map<String, (double, double)> gerak = {};

  /// Sapaan yang baru diterima: (uid, nombor sapaan).
  final _sapaMasuk = StreamController<(String, int)>.broadcast();
  Stream<(String, int)> get sapaMasuk => _sapaMasuk.stream;

  bool bersambung = true;
  Map<Object?, Object?> _markah = const {};
  final _sapaLama = <String, int>{};
  bool _sapaSedia = false;
  int _beza = 0;
  bool _keluar = false;
  int _dimulakan = 0;
  final _langganan = <StreamSubscription<Object?>>[];

  static const _tempohBasi = 3 * 60 * 60 * 1000;
  static final _rawak = Random();

  String get _akar => 'bilik/$kod';
  String get _saya => '$_akar/pemain/$uid';

  /// Masa server sekarang (ms).
  int get kini => (jamUjian?.call() ?? DateTime.now().millisecondsSinceEpoch) + _beza;

  @visibleForTesting
  static int Function()? jamUjian;

  PemainBilik? get saya => pemain[uid];
  bool get sayaKetua => info.ketua == uid;

  List<PemainBilik> get aktif => [
        for (final p in pemain.values)
          if (!p.putus) p
      ]..sort(_ikutMasuk);

  static int _ikutMasuk(PemainBilik a, PemainBilik b) =>
      a.masuk != b.masuk ? a.masuk.compareTo(b.masuk) : a.uid.compareTo(b.uid);

  /// Kedudukan perlawanan semasa: markah tertinggi, kemudian perkataan terbanyak.
  List<BarisMarkah> get kedudukan {
    final senarai = [
      for (final p in pemain.values)
        if (!p.putus || _m(_markah[p.uid])['g'] == info.benih)
          () {
            final m = _m(_markah[p.uid]);
            final sah = _n(m['g']) == info.benih;
            return BarisMarkah(p, sah ? _n(m['m']) : 0, sah ? _n(m['p']) : 0, sah ? _n(m['b']) : 0);
          }(),
    ];
    return senarai
      ..sort((a, b) => a.markah != b.markah
          ? b.markah.compareTo(a.markah)
          : a.perkataan != b.perkataan
              ? b.perkataan.compareTo(a.perkataan)
              : _ikutMasuk(a.pemain, b.pemain));
  }

  /// Jumlah serangan semua pemain kepada bos.
  int get seranganBos => kedudukan.fold(0, (j, b) => j + b.serangan);

  // ---------------------------------------------------------------- Masuk

  static Future<String> _log(Pelantar p) async {
    final uid = await p.masuk().timeout(const Duration(seconds: 12), onTimeout: () => null);
    if (uid == null) throw const RalatBilik('Tidak dapat disambung. Semak internet dan cuba lagi.');
    return uid;
  }

  static Future<T> _jaga<T>(Future<T> Function() kerja) async {
    try {
      return await kerja().timeout(const Duration(seconds: 12));
    } on RalatBilik {
      rethrow;
    } on TimeoutException {
      throw const RalatBilik('Internet terlalu perlahan. Cuba lagi.');
    } catch (e) {
      debugPrint('Ralat bilik: $e');
      throw const RalatBilik('Bilik tidak dapat dibuka. Cuba lagi sebentar.');
    }
  }

  static Future<Bilik> buat(Pelantar p, {required String nama, required int watak}) async {
    final uid = await _log(p);
    return _jaga(() async {
      for (var cuba = 0; cuba < 12; cuba++) {
        final kod = '${1000 + _rawak.nextInt(9000)}';
        final b = Bilik._(p, uid, kod);
        final lama = await p.baca('bilik/$kod/info');
        b._beza = await p.bezaJam.first; // jam telefon mungkin salah
        if (lama != null) {
          // Kod boleh diguna semula selepas bilik lama ditinggalkan 3 jam.
          if (b.kini - InfoBilik(lama).dicipta < _tempohBasi) continue;
          await p.tulis('bilik/$kod', null);
        }
        final jadi = await p.tulisJikaKosong('bilik/$kod/info',
            {'ketua': uid, 'status': 'lobi', 'benih': 0, 'mula': 0, 'dicipta': masaServer});
        if (!jadi) continue;
        await b._sertai(nama, watak);
        return b;
      }
      throw const RalatBilik('Semua bilik penuh. Cuba lagi sebentar.');
    });
  }

  static Future<Bilik> sertai(Pelantar p, String kod, {required String nama, required int watak}) async {
    final uid = await _log(p);
    return _jaga(() async {
      final b = Bilik._(p, uid, kod);
      final v = await p.baca('bilik/$kod/info');
      b._beza = await p.bezaJam.first; // jam telefon mungkin salah
      final info = InfoBilik(v);
      if (v == null || b.kini - info.dicipta > _tempohBasi) {
        throw const RalatBilik('Bilik tidak dijumpai. Semak semula kod itu.');
      }
      if (info.main) {
        if (b.kini < info.tamat + 5000) {
          throw const RalatBilik('Bilik ini sedang bermain. Cuba lagi selepas tamat.');
        }
        await p.tulis('bilik/$kod/info/status', 'lobi');
      }
      await b._sertai(nama, watak);
      // Peraturan server tidak boleh mengira pemain, jadi yang ke-21 mengundur diri.
      final semua = _m(await p.baca('bilik/$kod/pemain'));
      final aktif = [
        for (final e in semua.entries) PemainBilik('${e.key}', e.value),
      ]..removeWhere((x) => x.putus);
      aktif.sort(_ikutMasuk);
      if (aktif.indexWhere((x) => x.uid == uid) >= hadPemain) {
        await b.keluar();
        throw const RalatBilik('Bilik ini sudah penuh ($hadPemain orang).');
      }
      return b;
    });
  }

  Future<void> _sertai(String nama, int watak) async {
    await _p.tulis(_saya, {'nama': nama, 'watak': watak, 'sedia': false, 'putus': false, 'masuk': masaServer});
    await _p.bilaPutus(_saya, {'putus': true, 'sedia': false});
    void dengar<T>(Stream<T> s, void Function(T) f) =>
        _langganan.add(s.listen(f, onError: (Object e) => debugPrint('Bilik $kod: $e')));
    dengar(_p.bezaJam, (int v) => _beza = v);
    dengar(_p.pantau('$_akar/info'), (v) {
      final lama = info;
      info = InfoBilik(v);
      // Permainan bermula: semua perlu tekan Sedia semula untuk pusingan akan datang.
      if (info.main && !lama.main && saya?.sedia == true) setSedia(false);
      _semak();
    });
    dengar(_p.pantau('$_akar/pemain'), (v) {
      pemain = {for (final e in _m(v).entries) '${e.key}': PemainBilik('${e.key}', e.value)};
      _semak();
    });
    dengar(_p.pantau('$_akar/gerak'), (v) {
      gerak
        ..clear()
        ..addEntries([
          for (final e in _m(v).entries)
            MapEntry('${e.key}', (_n(_m(e.value)['x']).toDouble(), _n(_m(e.value)['y']).toDouble())),
        ]);
    });
    dengar(_p.pantau('$_akar/sapa'), (v) {
      for (final e in _m(v).entries) {
        final t = _n(_m(e.value)['t']);
        final u = '${e.key}';
        // Sapaan lama (sebelum kita masuk) tidak diulang.
        if (_sapaSedia && _sapaLama[u] != t) _sapaMasuk.add((u, _n(_m(e.value)['k'])));
        _sapaLama[u] = t;
      }
      _sapaSedia = true;
    });
    dengar(_p.pantau('$_akar/markah'), (v) {
      _markah = _m(v);
      notifyListeners();
    });
    var pertama = true;
    dengar(_p.bersambung, (bool ya) {
      bersambung = ya;
      if (ya && !pertama) _sambungSemula();
      if (ya) pertama = false;
      notifyListeners();
    });
  }

  Future<void> _sambungSemula() async {
    if (_keluar) return;
    try {
      await _p.bilaPutus(_saya, {'putus': true, 'sedia': false});
      await _p.kemas(_saya, {'putus': false});
    } catch (e) {
      debugPrint('Tidak dapat menyambung semula: $e');
    }
  }

  // ---------------------------------------------------------------- Bilik

  /// Dipanggil setiap kali maklumat bilik berubah: ganti ketua yang hilang
  /// dan mulakan permainan bila semua sudah sedia.
  void _semak() {
    if (_keluar) return;
    final a = aktif;
    if (a.isNotEmpty && info.ketua.isNotEmpty) {
      final ketuaAda = a.any((p) => p.uid == info.ketua);
      if (!ketuaAda && a.first.uid == uid) _cuba(_p.tulis('$_akar/info/ketua', uid));
    }
    if (sayaKetua && !info.main && semuaSedia && kini - _dimulakan > 3000) {
      _dimulakan = kini;
      _cuba(_p.kemas('$_akar/info', {
        'status': 'main',
        'benih': 1 + _rawak.nextInt(1000000000),
        'mula': masaServer,
      }));
    }
    notifyListeners();
  }

  bool get semuaSedia {
    final a = aktif;
    return a.length >= minPemain && a.every((p) => p.sedia);
  }

  void _cuba(Future<void> f) {
    f.catchError((Object e) => debugPrint('Bilik $kod: $e'));
  }

  void setSedia(bool ya) => _cuba(_p.kemas(_saya, {'sedia': ya}));

  void hantarGerak(double x, double y) => _cuba(_p.tulis('$_akar/gerak/$uid', {'x': x.round(), 'y': y.round()}));

  void sapa(int k) => _cuba(_p.tulis('$_akar/sapa/$uid', {'k': k, 't': masaServer}));

  void hantarMarkah({required int markah, required int perkataan, required int serangan}) =>
      _cuba(_p.tulis('$_akar/markah/$uid', {'g': info.benih, 'm': markah, 'p': perkataan, 'b': serangan}));

  /// Selepas permainan: kembali ke lobi, bersedia terus jika [mainLagi].
  Future<void> keLobi({required bool mainLagi}) async {
    try {
      if (info.main && kini > info.tamat) await _p.tulis('$_akar/info/status', 'lobi');
      if (mainLagi) await _p.kemas(_saya, {'sedia': true});
    } catch (e) {
      debugPrint('Bilik $kod: $e');
    }
  }

  /// Tinggalkan bilik. Pemain terakhir memadam bilik itu.
  Future<void> keluar() async {
    if (_keluar) return;
    _keluar = true;
    final seorang = aktif.every((p) => p.uid == uid) && sayaKetua;
    for (final s in _langganan) {
      _cuba(s.cancel());
    }
    try {
      await _p.batalBilaPutus(_saya);
      if (seorang) {
        await _p.tulis(_akar, null);
      } else {
        await Future.wait([
          _p.tulis('$_akar/gerak/$uid', null),
          _p.tulis('$_akar/sapa/$uid', null),
        ]);
        await _p.tulis(_saya, null);
      }
    } catch (e) {
      debugPrint('Bilik $kod: $e');
    }
  }

  @override
  void dispose() {
    keluar();
    _sapaMasuk.close();
    super.dispose();
  }
}
