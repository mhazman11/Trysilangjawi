// Mode Multiplayer – kandungan perlawanan dan cabaran bercampur.
//
// Semua pemain mendapat benih yang sama daripada bilik, jadi susunan silang
// kata, perkataan bos dan urutan cabaran adalah sama untuk semua orang.

import 'package:flutter/material.dart';

import '../data/bab2.dart';
import '../data/bab3.dart';
import '../data/kandungan.dart';
import '../data/silang.dart';
import '../widgets/cuaca.dart';
import '../widgets/grid_silang.dart';

/// Penjana rawak Park–Miller. `Random(benih)` tidak dijamin sama antara
/// Android dan web, sedangkan semua pemain mesti mendapat soalan yang sama.
class RawakTetap {
  RawakTetap(int benih) : _s = benih.abs() % 2147483646 + 1;
  int _s;

  double nilai() {
    _s = _s * 48271 % 2147483647;
    return _s / 2147483647;
  }

  int bawah(int n) => (nilai() * n).floor();

  List<T> kocok<T>(Iterable<T> xs) {
    final l = [...xs];
    for (var i = l.length - 1; i > 0; i--) {
      final j = bawah(i + 1);
      final t = l[i];
      l[i] = l[j];
      l[j] = t;
    }
    return l;
  }
}

/// Urutan silang kata: setiap satu di tempat pengembaraan yang berbeza
/// daripada yang sebelumnya.
List<Peringkat> laluanSilang(int benih) {
  final baki = RawakTetap(benih).kocok([
    for (final p in [...senaraiPeringkat, ...senaraiPeringkatBab2, ...senaraiPeringkatBab3])
      if (p.tahap <= 3) p,
  ]);
  final hasil = <Peringkat>[];
  while (baki.isNotEmpty) {
    final lalu = hasil.isEmpty ? null : hasil.last;
    final i = baki.indexWhere((p) => lalu == null || cuacaBab(p.bab, p.tahap) != cuacaBab(lalu.bab, lalu.tahap));
    hasil.add(baki.removeAt(i < 0 ? 0 : i));
  }
  return hasil;
}

/// Susun silang kata supaya muat dalam kad yang lebih kecil; null jika terlalu lebar.
Susunan? susunMulti(Peringkat p) => susun([for (final k in p.kata) k.huruf], maxLajur: 10, maxBaris: 9);

/// Perkataan pendek untuk menyerang bos.
List<Perkataan> kataBos(int benih) {
  final ada = <String>{};
  return RawakTetap(benih + 7).kocok([
    for (final p in [...senaraiPeringkat, ...senaraiPeringkatBab2, ...senaraiPeringkatBab3])
      for (final k in p.kata)
        if (k.huruf.length >= 3 && k.huruf.length <= 6 && k.huruf.every(bolehSilang) && !k.jawi.contains(' ') && ada.add(k.jawi))
          k,
  ]);
}

/// Soalan "pilih ejaan yang betul" bagi huruf yang disambar petir.
class SoalanMulti {
  const SoalanMulti(this.soalan, this.pilihan, this.betul, this.tip);
  final String soalan, tip;
  final List<String> pilihan;
  final int betul;
}

List<SoalanMulti> soalanPetir(int benih) => RawakTetap(benih + 13).kocok([
      for (final s in senaraiSoalanPetir) SoalanMulti(s.rumi, s.pilihan, s.betul, s.tip),
      for (final s in [...senaraiHalangan, ...senaraiHalanganBab2, ...senaraiHalanganBab3])
        SoalanMulti(s.ayat.replaceAll('___', '_____'), s.pilihan, s.betul, s.pecahan),
    ]);

/// Bos pusingan akhir, bergilir ikut benih.
enum BosMulti {
  lanun('Kapten Lanun', Cuaca.ribut),
  kelawar('Raja Kelawar', Cuaca.sarang),
  gurita('Raksasa Gurita', Cuaca.laut);

  const BosMulti(this.nama, this.cuaca);
  final String nama;
  final Cuaca cuaca;

  static BosMulti dari(int benih) => values[RawakTetap(benih + 3).bawah(values.length)];
}

/// Semua cabaran permainan sebenar.
enum JenisCabaran {
  ais('HURUF BEKU!', 'Ketuk huruf berais 3 kali.', 3, Color(0xFF1B6FA8), Icons.ac_unit_rounded),
  batu('LAHAR!', 'Ketuk batu 3 kali.', 3, Color(0xFFC2410C), Icons.local_fire_department_rounded),
  monyet('MONYET NAKAL!', 'Ketuk monyet 2 kali.', 2, Color(0xFF15803D), Icons.forest_rounded),
  rosak('KEKUNCI ROSAK!', 'Ketuk 2 kali untuk baiki.', 2, Color(0xFF0E7490), Icons.electric_bolt_rounded),
  pasir('RIBUT PASIR!', 'Ketuk 2 kali untuk sapu.', 2, Color(0xFFB45309), Icons.air_rounded),
  kabus('KABUS!', 'Ketik petak untuk lap.', 1, Color(0xFFC2410C), Icons.cloud_rounded),
  kelawar('KELAWAR!', 'Ketik petak untuk halau.', 1, Color(0xFF4C1D95), Icons.nightlight_round),
  petir('PETIR!', 'Jawab kuiz untuk buka huruf.', 1, Color(0xFF3B2A86), Icons.bolt_rounded);

  const JenisCabaran(this.tajuk, this.arahan, this.ketukan, this.warna, this.ikon);
  final String tajuk, arahan;
  final int ketukan;
  final Color warna;
  final IconData ikon;

  /// Menutup petak grid (bukan kekunci).
  bool get padaPetak => this == kabus || this == kelawar;

  GayaHalang get gaya => switch (this) {
        batu => GayaHalang.batu,
        monyet => GayaHalang.monyet,
        rosak => GayaHalang.rosak,
        pasir => GayaHalang.pasir,
        _ => GayaHalang.ais,
      };

  /// Cabaran asal bagi sesuatu tempat (null = Padang Ceria).
  static JenisCabaran? tempat(Cuaca c) => switch (c) {
        Cuaca.salji => ais,
        Cuaca.gunung => batu,
        Cuaca.hutan => monyet,
        Cuaca.elektrik => rosak,
        Cuaca.pasir => pasir,
        Cuaca.kabus => kabus,
        Cuaca.gua || Cuaca.sarang => kelawar,
        Cuaca.ribut || Cuaca.laut => petir,
        Cuaca.cerah => null,
      };
}

/// Cabaran yang sedang aktif. Paling banyak [had] pada satu masa.
class EnjinCabaran {
  EnjinCabaran(int benih) : _r = RawakTetap(benih + 29);

  static const had = 3;
  final RawakTetap _r;

  /// Huruf dihalang → (jenis, ketukan berbaki); petak ditutup → jenis.
  final Map<String, (JenisCabaran, int)> kekunci = {};
  final Map<Sel, JenisCabaran> petak = {};

  int get jumlah => kekunci.length + petak.length;

  void kosongkan() {
    kekunci.clear();
    petak.clear();
  }

  /// Datangkan cabaran baharu. Separuh masa ialah cabaran asal tempat itu,
  /// selebihnya bercampur. Pulangkan jenis dan hurufnya (jika pada kekunci).
  (JenisCabaran, String?)? muncul(Cuaca cuaca, List<String> huruf, List<Sel> kosong, {bool bos = false}) {
    // Nombor rawak sentiasa diambil supaya urutan kekal sama antara pemain.
    final asal = _r.nilai() < .5, k1 = _r.nilai(), k2 = _r.nilai();
    if (jumlah >= had) return null;
    var boleh = [
      for (final j in JenisCabaran.values)
        if (!bos || (!j.padaPetak && j != JenisCabaran.petir)) j
    ];
    final khas = JenisCabaran.tempat(cuaca);
    if (asal && boleh.contains(khas)) boleh = [khas!];
    final j = boleh[(k1 * boleh.length).floor()];
    if (j.padaPetak) {
      final calon = kosong.where((s) => !petak.containsKey(s)).toList();
      if (calon.isEmpty) return null;
      petak[calon[(k2 * calon.length).floor()]] = j;
      return (j, null);
    }
    final calon = huruf.where((h) => !kekunci.containsKey(h)).toList();
    if (calon.isEmpty) return null;
    final h = calon[(k2 * calon.length).floor()];
    kekunci[h] = (j, j.ketukan);
    return (j, h);
  }

  /// Ketuk kekunci yang dihalang. Pulangkan true jika sudah bebas.
  bool ketuk(String h) {
    final (j, baki) = kekunci[h]!;
    if (baki <= 1) {
      kekunci.remove(h);
      return true;
    }
    kekunci[h] = (j, baki - 1);
    return false;
  }
}
