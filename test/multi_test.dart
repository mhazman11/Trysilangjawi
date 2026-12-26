import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:silangjawi/bunyi.dart';
import 'package:silangjawi/data/silang.dart';
import 'package:silangjawi/keadaan.dart';
import 'package:silangjawi/multi/bilik.dart';
import 'package:silangjawi/multi/cabaran.dart';
import 'package:silangjawi/multi/cibi.dart';
import 'package:silangjawi/multi/pelantar.dart';
import 'package:silangjawi/papan_dalam_talian.dart';
import 'package:silangjawi/skrin/home.dart';
import 'package:silangjawi/skrin/multi_bilik.dart';
import 'package:silangjawi/tema.dart';
import 'package:silangjawi/widgets/cuaca.dart';
import 'package:silangjawi/widgets/watak_perempuan.dart';

/// Biar semua Future & Stream dalam ingatan selesai.
Future<void> _tunggu() => Future<void>.delayed(const Duration(milliseconds: 5));

/// Fon ujian lebih lebar daripada fon sebenar.
void _abaikanLimpah() {
  final asal = FlutterError.onError;
  FlutterError.onError = (d) {
    if (!d.toString().contains('overflowed')) asal?.call(d);
  };
  addTearDown(() => FlutterError.onError = asal);
}

void main() {
  late ServerIngatan server;
  late int jam;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Fon.google = false;
    Bunyi.dayakan = false;
    PapanDalamTalian.dayakan = false;
    WatakPerempuan.animasi = false;
    WatakCibi.animasi = false;
    jam = 1800000000000;
    server = ServerIngatan()..jam = () => jam;
    Bilik.jamUjian = () => jam;
  });
  tearDown(() => Bilik.jamUjian = null);

  group('Kandungan', () {
    test('benih sama = perlawanan sama; tempat berturutan berbeza', () {
      for (final benih in [1, 42, 987654321]) {
        final a = laluanSilang(benih), b = laluanSilang(benih);
        expect([for (final p in a) '${p.bab}.${p.no}'], [for (final p in b) '${p.bab}.${p.no}']);
        expect(a.length, greaterThan(30));
        // Hanya hujung senarai boleh kehabisan pilihan.
        for (var i = 1; i < 20; i++) {
          expect(cuacaBab(a[i].bab, a[i].tahap), isNot(cuacaBab(a[i - 1].bab, a[i - 1].tahap)));
        }
        expect([for (final k in kataBos(benih)) k.jawi], [for (final k in kataBos(benih)) k.jawi]);
      }
      expect([for (final p in laluanSilang(1)) p.no], isNot([for (final p in laluanSilang(2)) p.no]));
    });

    test('kebanyakan silang kata muat dalam kad kecil', () {
      final semua = laluanSilang(3);
      final muat = semua.where((p) => susunMulti(p) != null).length;
      expect(muat, greaterThan(25), reason: '$muat daripada ${semua.length}');
      expect(kataBos(3).length, greaterThan(20));
      for (final q in soalanPetir(3)) {
        expect(q.betul, inInclusiveRange(0, q.pilihan.length - 1));
      }
    });

    test('cabaran: paling banyak 3 serentak, semua jenis muncul, boleh dihapuskan', () {
      final jenis = <JenisCabaran>{};
      final e = EnjinCabaran(11);
      const huruf = ['ا', 'ب', 'ت', 'س', 'ک'];
      final petak = <Sel>[for (var i = 0; i < 6; i++) (0, i)];
      for (var i = 0; i < 400; i++) {
        final h = e.muncul(Cuaca.cerah, huruf, petak);
        if (h != null) jenis.add(h.$1);
        expect(e.jumlah, lessThanOrEqualTo(EnjinCabaran.had));
        if (i % 3 == 2) e.kosongkan();
      }
      expect(jenis, JenisCabaran.values.toSet());
      // Ais perlu tepat 3 ketukan.
      e.kosongkan();
      e.kekunci['ب'] = (JenisCabaran.ais, 3);
      expect([e.ketuk('ب'), e.ketuk('ب'), e.ketuk('ب')], [false, false, true]);
      // Semasa bos: tiada kuiz atau petak ditutup.
      for (var i = 0; i < 200; i++) {
        final h = e.muncul(Cuaca.laut, huruf, petak, bos: true);
        if (h != null) expect(h.$1 == JenisCabaran.petir || h.$1.padaPetak, isFalse);
        e.kosongkan();
      }
    });
  });

  group('Bilik', () {
    Future<Bilik> buat(String id) => Bilik.buat(PelantarIngatan(server, id), nama: id, watak: 1);
    Future<Bilik> sertai(String id, String kod) =>
        Bilik.sertai(PelantarIngatan(server, id), kod, nama: id, watak: 2);

    test('buat, sertai, semua sedia → bermula dengan benih sama', () async {
      final a = await buat('ali');
      final c = await sertai('abu', a.kod);
      await _tunggu();
      expect([for (final p in a.aktif) p.nama], unorderedEquals(['ali', 'abu']));
      a.setSedia(true);
      await _tunggu();
      expect(a.info.main, isFalse);
      c.setSedia(true);
      await _tunggu();
      expect(a.info.main, isTrue);
      expect(c.info.benih, a.info.benih);
      expect(a.info.tamat - a.info.mulaEja, 180000);
      // Sedia dikosongkan supaya pusingan seterusnya tidak bermula sendiri.
      expect(a.saya!.sedia || c.saya!.sedia, isFalse);
      await expectLater(sertai('lambat', a.kod), throwsA(isA<RalatBilik>()));

      jam = a.info.mulaEja + 20000;
      c.hantarMarkah(markah: 150, perkataan: 1, serangan: 0);
      a.hantarMarkah(markah: 270, perkataan: 2, serangan: 1);
      await _tunggu();
      expect([for (final r in c.kedudukan) '${r.pemain.nama} ${r.markah}'], ['ali 270', 'abu 150']);
      expect(c.seranganBos, 1);

      jam = a.info.tamat + 1000;
      await c.keLobi(mainLagi: true);
      await _tunggu();
      expect(a.info.main, isFalse);
      a.setSedia(true);
      await _tunggu();
      expect(a.info.main, isTrue);
      expect(a.kedudukan.every((r) => r.markah == 0), isTrue, reason: 'markah lama tidak dibawa');
      a.dispose();
      c.dispose();
    });

    test('seorang diri tidak boleh bermula', () async {
      final a = await buat('ali');
      a.setSedia(true);
      await _tunggu();
      expect(a.info.main, isFalse);
      a.dispose();
      await _tunggu();
      expect(server.baca('bilik/${a.kod}'), isNull, reason: 'bilik kosong dipadam');
    });

    test('20 orang boleh masuk, yang ke-21 ditolak', () async {
      final a = await buat('p00');
      final lain = [for (var i = 1; i < 20; i++) await sertai('p${i.toString().padLeft(2, '0')}', a.kod)];
      await _tunggu();
      expect(a.aktif.length, 20);
      jam += 10;
      await expectLater(
          sertai('p20', a.kod), throwsA(isA<RalatBilik>().having((e) => e.mesej, 'mesej', contains('penuh'))));
      await _tunggu();
      expect(a.aktif.length, 20);
      for (final b in [a, ...lain]) {
        b.dispose();
      }
    });

    test('ketua terputus: kawan jadi ketua; sambung semula kekalkan markah', () async {
      final pa = PelantarIngatan(server, 'ali');
      final a = await Bilik.buat(pa, nama: 'ali', watak: 0);
      jam += 5;
      final c = await sertai('abu', a.kod);
      await _tunggu();
      a.setSedia(true);
      c.setSedia(true);
      await _tunggu();
      a.hantarMarkah(markah: 140, perkataan: 1, serangan: 0);
      await _tunggu();
      pa.setSambungan(false);
      await _tunggu();
      expect(c.sayaKetua, isTrue);
      expect(c.aktif.length, 1);
      expect(c.kedudukan.first.markah, 140);
      expect(c.kedudukan.first.pemain.putus, isTrue);
      pa.setSambungan(true);
      await _tunggu();
      expect(c.aktif.length, 2);
      a.dispose();
      c.dispose();
    });

    test('kod salah atau bilik basi ditolak', () async {
      await expectLater(sertai('abu', '0000'), throwsA(isA<RalatBilik>()));
      final a = await buat('ali');
      await _tunggu();
      jam += 4 * 60 * 60 * 1000;
      await expectLater(sertai('abu', a.kod), throwsA(isA<RalatBilik>()));
      a.dispose();
    });
  });

  test('database.rules.json ialah JSON sah dan sepadan dengan had permainan', () {
    final teks = File('database.rules.json').readAsStringSync();
    final r = (jsonDecode(teks) as Map)['rules']['bilik'][r'$kod'] as Map;
    expect(r.keys, containsAll(['info', 'pemain', 'gerak', 'sapa', 'markah']));
    expect(r['sapa'][r'$uid']['k']['.validate'], contains('< ${sapaan.length}'));
    expect(r['pemain'][r'$uid']['watak']['.validate'], contains('< ${Cibi.senarai.length}'));
    expect(r['markah'][r'$uid']['.validate'], contains('* ${markahKata + bonusLaju}'));
  });

  testWidgets('Laman utama: kredit dan butang Multiplayer membuka pilihan watak', (t) async {
    t.view.physicalSize = const Size(1920, 1080);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    _abaikanLimpah();
    await t.pumpWidget(KemajuanScope(notifier: Kemajuan(), child: const MaterialApp(home: SkrinHome())));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Rujukan daripada Buku Teks Jawi dan Khat darjah 3 JAKIM.'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('butang_multiplayer')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 900));
    expect(find.byKey(const ValueKey('medan_nama_multi')), findsOneWidget);
    expect(find.byKey(const ValueKey('watak_multi_9')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('Aliran penuh: buat bilik → lobi → mengeja → bos → kedudukan → lobi', (t) async {
    t.view.physicalSize = const Size(1920, 1080);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    _abaikanLimpah();
    Future<void> maju([int ms = 300]) async {
      jam += ms;
      await t.pump(Duration(milliseconds: ms));
      await t.pump(const Duration(milliseconds: 300));
    }

    await t.pumpWidget(KemajuanScope(
        notifier: Kemajuan(), child: MaterialApp(home: SkrinMultiBilik(pelantar: PelantarIngatan(server, 'saya')))));
    await maju();
    await t.tap(find.byKey(const ValueKey('butang_buat_bilik')));
    await maju();
    expect(find.byKey(const ValueKey('ralat_multi')), findsOneWidget); // nama kosong
    await t.enterText(find.byKey(const ValueKey('medan_nama_multi')), 'Aisyah');
    await t.tap(find.byKey(const ValueKey('watak_multi_5')));
    await t.tap(find.byKey(const ValueKey('butang_buat_bilik')));
    await maju();
    await maju();
    final kod = (server.akar['bilik'] as Map).keys.single as String;
    expect(find.text(kod), findsOneWidget);

    late Bilik kawan;
    await t.runAsync(() async {
      kawan = await Bilik.sertai(PelantarIngatan(server, 'kawan'), kod, nama: 'Danial', watak: 1);
      await _tunggu();
    });
    await maju();
    expect(find.text('Danial'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('sapa_0')));
    await maju();
    expect(server.baca('bilik/$kod/sapa/saya/k'), 0);

    await t.tap(find.byKey(const ValueKey('butang_sedia')));
    await t.runAsync(() async {
      kawan.setSedia(true);
      await _tunggu();
    });
    await maju(500);
    expect(find.byKey(const ValueKey('jam_multi')), findsOneWidget);

    // Selepas kiraan 5 saat, eja semua perkataan pertama.
    await maju(5200);
    final benih = kawan.info.benih;
    final p = laluanSilang(benih).firstWhere((p) => susunMulti(p) != null);
    final s = susunMulti(p)!;
    final isi = <Sel>{};
    for (var k = 0; k < p.kata.length; k++) {
      final sel = s.letakKata(k).sel;
      for (var i = 0; i < sel.length; i++) {
        if (!isi.add(sel[i])) continue;
        await t.tap(find.byKey(ValueKey('kekunci_${p.kata[k].huruf[i]}')));
        await t.pump();
      }
      await t.tap(find.byKey(const ValueKey('semak_multi')));
      await t.pump();
      expect(server.baca('bilik/$kod/markah/saya/p'), k + 1);
    }
    final markah = server.baca('bilik/$kod/markah/saya/m') as int;
    expect(markah, inInclusiveRange(100 * p.kata.length, 150 * p.kata.length));

    // Masuk pusingan bos dan serang sekali.
    await maju(150500);
    final kata = kataBos(benih).first;
    expect(find.text(kata.rumi), findsOneWidget);
    for (final h in kata.huruf) {
      await t.tap(find.byKey(ValueKey('kekunci_$h')));
      await t.pump();
    }
    expect(server.baca('bilik/$kod/markah/saya/b'), 1);
    await maju(1000);

    // Tamat → kedudukan akhir → balik ke lobi.
    await maju(35000);
    await maju(5000);
    expect(find.text('Kedudukan Akhir'), findsOneWidget);
    expect(find.textContaining('juara Bilik $kod'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('akhir_lobi')));
    await maju(1000);
    expect(find.byKey(const ValueKey('butang_sedia')), findsOneWidget);
    expect(server.baca('bilik/$kod/info/status'), 'lobi');

    // Keluar: pemain dibuang daripada bilik, kawan jadi ketua.
    await t.tap(find.bySemanticsLabel('Keluar bilik').first);
    await maju(1000);
    await maju(1000);
    await t.runAsync(_tunggu);
    expect(server.baca('bilik/$kod/pemain/saya'), isNull);
    expect(kawan.sayaKetua, isTrue);
    kawan.dispose();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
