// Demo Multiplayer tanpa internet: 7 "kawan" dikawal komputer.
// Untuk menyemak rupa dan pergerakan sahaja; tidak termasuk dalam aplikasi.
//
//   flutter run -t tools/demo_multi.dart -d chrome
//   ?kawan=19  : bilangan kawan
//   ?rumah      : buka laman utama
//   ?langkau=150 : langkau ke saat tertentu selepas permainan bermula

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:silangjawi/bunyi.dart';
import 'package:silangjawi/keadaan.dart';
import 'package:silangjawi/multi/bilik.dart';
import 'package:silangjawi/multi/cibi.dart';
import 'package:silangjawi/multi/pelantar.dart';
import 'package:silangjawi/papan_dalam_talian.dart';
import 'package:silangjawi/skrin/home.dart';
import 'package:silangjawi/skrin/multi_bilik.dart';

final server = ServerIngatan();
final r = Random(4);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  Bunyi.dayakan = false;
  PapanDalamTalian.dayakan = false;
  final q = Uri.base.queryParameters;
  final kawan = int.tryParse(q['kawan'] ?? '') ?? 7;
  final langkau = int.tryParse(q['langkau'] ?? '') ?? 0;
  var beza = 0;
  int jam() => DateTime.now().millisecondsSinceEpoch + beza;
  server.jam = jam;
  // ignore: invalid_use_of_visible_for_testing_member
  Bilik.jamUjian = jam;

  // Tunggu pemain membuat bilik, kemudian kawan masuk seorang demi seorang.
  Timer.periodic(const Duration(milliseconds: 300), (t) {
    final semua = server.akar['bilik'] as Map?;
    if (semua == null || semua.isEmpty) return;
    t.cancel();
    final kod = '${semua.keys.first}';
    for (var i = 0; i < kawan; i++) {
      Timer(Duration(milliseconds: 250 * i), () => _bot(kod, i));
    }
    if (langkau > 0) {
      Timer.periodic(const Duration(milliseconds: 200), (t) {
        if (server.baca('bilik/$kod/info/status') != 'main') return;
        t.cancel();
        beza += langkau * 1000;
      });
    }
  });
  runApp(KemajuanScope(
      notifier: Kemajuan(),
      child: MaterialApp(debugShowCheckedModeBanner: false, home: q.containsKey('rumah') ? const SkrinHome() : SkrinMultiBilik(pelantar: PelantarIngatan(server, 'saya')))));
}

Future<void> _bot(String kod, int i) async {
  final w = i % 10;
  final b = await Bilik.sertai(PelantarIngatan(server, 'bot$i'), kod,
      nama: i < 10 ? Cibi.dari(w).nama : 'Kawan ${i + 1}', watak: w);
  var x = 120 + r.nextDouble() * 720, y = 345 + r.nextDouble() * 140;
  b.hantarGerak(x, y);
  var tx = x, ty = y, m = 0, p = 0, s = 0, n = 0;
  Timer.periodic(const Duration(milliseconds: 250), (_) {
    n++;
    if (!b.info.main) {
      m = p = s = 0;
      if (r.nextInt(14) == 0) {
        tx = 60 + r.nextDouble() * 840;
        ty = 345 + r.nextDouble() * 145;
      }
      final d = Offset(tx - x, (ty - y) * 1.6);
      if (d.distance > 8) {
        x += d.dx / d.distance * 44;
        y += d.dy / d.distance * 44 / 1.6;
        b.hantarGerak(x, y);
      }
      if (r.nextInt(50) == 0) b.sapa(r.nextInt(sapaan.length));
      if (n > 12 && b.saya?.sedia == false) b.setSedia(true);
    } else if (b.kini > b.info.mulaEja && b.kini < b.info.tamat && r.nextInt(30 + i * 5) == 0) {
      p++;
      m += 90 + r.nextInt(55);
      if (b.info.tamat - b.kini < 30000) s++;
      b.hantarMarkah(markah: m, perkataan: p, serangan: s);
    }
  });
}
