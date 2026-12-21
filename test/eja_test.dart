import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:silangjawi/bunyi.dart';
import 'package:silangjawi/data/gambar_kata.dart';
import 'package:silangjawi/data/kandungan.dart';
import 'package:silangjawi/keadaan.dart';
import 'package:silangjawi/skrin/eja.dart';
import 'package:silangjawi/tema.dart';
import 'package:silangjawi/widgets/eja_seret.dart';

const _kata = Perkataan('بوت', 'bot', 'bot', 'Ayah menaiki ___.');

/// Huruf dalam dulang yang memaparkan [huruf].
Finder _dulang(String huruf) => find.ancestor(
      of: find.text(huruf),
      matching: find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key! as ValueKey).value}'.startsWith('huruf_eja_')),
    );

Future<void> _seret(WidgetTester t, String huruf, int kotak) async {
  final dari = t.getCenter(_dulang(huruf).first);
  final ke = t.getCenter(find.byKey(ValueKey('kotak_eja_$kotak')));
  await t.timedDragFrom(dari, ke - dari, const Duration(milliseconds: 200));
  await t.pump();
}

void main() {
  setUp(() {
    Fon.google = false;
    Bunyi.dayakan = false;
  });

  void saiz(WidgetTester t, Size s) {
    t.view.physicalSize = s;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    // Fon ujian lebih lebar daripada Baloo 2; susun atur sebenar disemak dalam pelayar.
    final asal = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) asal?.call(d);
    };
    addTearDown(() => FlutterError.onError = asal);
  }

  test('setiap gambar merujuk perkataan yang wujud dalam permainan', () {
    final ada = {for (final k in senaraiEja) k.rumi};
    expect([...gambarBenda.keys, ...gambarPerbuatan.keys].where((r) => !ada.contains(r)), isEmpty);
  });

  // Skala 1x, dan 0.5x seperti skrin telefon kecil.
  for (final s in const [Size(960, 540), Size(480, 270)]) {
    testWidgets('seret huruf ke kotak: betul → bercantum (${s.width.toInt()})', (t) async {
      saiz(t, s);
      await t.pumpWidget(MaterialApp(home: Pentas(child: EjaSeret(kata: _kata, rawak: Random(1)))));
      await _seret(t, 'ب', 0);
      await _seret(t, 'و', 1);
      expect(find.byKey(const ValueKey('perkataan_cantum')), findsNothing);
      await _seret(t, 'ت', 2);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('perkataan_cantum')), findsOneWidget);
      expect(find.text('بوت'), findsOneWidget);
    });
  }

  testWidgets('salah → hanya huruf yang silap kembali ke dulang', (t) async {
    saiz(t, const Size(960, 540));
    await t.pumpWidget(MaterialApp(home: Pentas(child: EjaSeret(kata: _kata, rawak: Random(1)))));
    await _seret(t, 'ب', 0);
    await _seret(t, 'ت', 1);
    await _seret(t, 'و', 2);
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('perkataan_cantum')), findsNothing);
    expect(_dulang('ب'), findsNothing);
    expect(_dulang('ت'), findsOneWidget);
    expect(_dulang('و'), findsOneWidget);
  });

  testWidgets('Latihan: skrol senarai dan pilih perkataan', (t) async {
    saiz(t, const Size(960, 540));
    await t.pumpWidget(KemajuanScope(notifier: Kemajuan(), child: const MaterialApp(home: SkrinEja())));
    expect(find.byKey(const ValueKey('gambar_eja')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('tab_latihan')));
    await t.pump();
    final sasaran = find.byKey(const ValueKey('pilih_sungai'));
    await t.dragUntilVisible(sasaran, find.byKey(const ValueKey('senarai_eja')), const Offset(0, -250));
    await t.pumpAndSettle();
    await t.tap(sasaran);
    await t.pump();
    expect(t.widget<EjaSeret>(find.byType(EjaSeret)).kata.rumi, 'sungai');
  });
}
