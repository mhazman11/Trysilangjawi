import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../bunyi.dart';
import '../multi/bilik.dart';
import '../multi/cibi.dart';
import '../multi/padang.dart';
import '../tema.dart';
import '../widgets/ui.dart';
import 'multi_main.dart';

/// Ruang menunggu: pemain berjalan di padang, menyapa kawan dan tekan Sedia.
class SkrinMultiLobi extends StatefulWidget {
  const SkrinMultiLobi({super.key, required this.bilik});

  final Bilik bilik;

  @override
  State<SkrinMultiLobi> createState() => _SkrinMultiLobiState();
}

/// Kawasan padang yang boleh dipijak (koordinat Pentas).
const _padang = Rect.fromLTRB(40, 338, 920, 500);

/// Kelajuan berjalan (unit Pentas sesaat) dan selang menghantar kedudukan.
const _laju = 190.0, _selangHantar = 0.25;

/// Seorang pemain di padang, dilicinkan antara kedudukan yang diterima.
class _Jasad {
  _Jasad(this.x, this.y)
      : tx = x,
        ty = y;

  double x, y, tx, ty;
  double fasa = 0, jalan = 0, arah = 1, _pandang = 1;
  double lambaiHingga = -1, lompatHingga = -1, cakapHingga = -1;
  String cakap = '';
  TextPainter? label, gelembung;
  String kunciLabel = '';

  /// Kedalaman: lebih jauh (atas) = lebih kecil.
  double get saiz => .41 + (y - 340) / 150 * .24;

  /// Bergerak sejauh [dx],[dy]; y dianggap 1.6x lebih jauh (perspektif).
  void gerak(double dx, double dy, double dt) {
    x = (x + dx).clamp(_padang.left, _padang.right);
    y = (y + dy).clamp(_padang.top, _padang.bottom);
    final d = sqrt(dx * dx + dy * dy * 2.56);
    fasa += d / (98 * saiz) * 2 * pi;
    if (dx.abs() > .05) _pandang = dx.sign;
    final mahu = dt <= 0 ? 0.0 : (d / dt / 90).clamp(0.0, 1.0);
    jalan += (mahu - jalan) * min(1, dt * 12);
    arah += (_pandang - arah) * min(1, dt * 12);
  }

  /// Ikut sasaran dari internet: cukup laju untuk mengejar tanpa melompat.
  void ikut(double dt) {
    final dx = tx - x, dy = ty - y;
    final d = sqrt(dx * dx + dy * dy * 2.56);
    if (d < .5) return gerak(0, 0, dt);
    final langkah = min(d, max(_laju * .95, d / .4) * dt);
    gerak(dx * langkah / d, dy * langkah / d, dt);
  }
}

class _SkrinMultiLobiState extends State<SkrinMultiLobi> with SingleTickerProviderStateMixin {
  Bilik get b => widget.bilik;

  final _jasad = <String, _Jasad>{};
  final _bingkai = ValueNotifier<double>(0);
  late final Ticker _jam;
  late final StreamSubscription<(String, int)> _sapa;
  Offset _kayu = Offset.zero; // −1..1
  Offset? _sasar;
  double _t = 0, _hantarTerakhir = 0;
  (double, double)? _dihantar;
  int _benihMain = 0;
  bool _bukaSapa = false;
  final _tekan = <LogicalKeyboardKey>{};

  _Jasad get _saya => _jasad[b.uid]!;

  @override
  void initState() {
    super.initState();
    final r = Random();
    _jasad[b.uid] = _Jasad(200 + r.nextDouble() * 480, 365 + r.nextDouble() * 60);
    b.addListener(_bilikUbah);
    PaintingBinding.instance.systemFonts.addListener(_fonTiba);
    _sapa = b.sapaMasuk.listen(_terimaSapa);
    _jam = createTicker(_detik);
    if (WatakCibi.animasi) _jam.start();
    HardwareKeyboard.instance.addHandler(_papanKekunci);
    Bunyi.suasana('suasana_padang', pemilik: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _hantar();
      _bilikUbah();
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_papanKekunci);
    Bunyi.lepasSuasana(this);
    PaintingBinding.instance.systemFonts.removeListener(_fonTiba);
    b.removeListener(_bilikUbah);
    _sapa.cancel();
    _jam.dispose();
    _bingkai.dispose();
    b.dispose();
    super.dispose();
  }

  void _bilikUbah() {
    if (!mounted) return;
    setState(() {});
    final i = b.info;
    if (i.main && i.benih != _benihMain && b.kini < i.tamat) {
      _benihMain = i.benih;
      _kayu = Offset.zero;
      _sasar = null;
      pergi(context, SkrinMultiMain(bilik: b));
    }
  }

  /// Nama dan sapaan disusun semula selepas fon atau emoji habis dimuat turun.
  void _fonTiba() {
    for (final j in _jasad.values) {
      j
        ..kunciLabel = ''
        ..gelembung = null;
    }
  }

  void _terimaSapa((String, int) s) {
    final (uid, k) = s;
    final j = _jasad[uid];
    if (j == null || k < 0 || k >= sapaan.length) return;
    j
      ..cakap = sapaan[k]
      ..gelembung = null
      ..cakapHingga = _t + 3;
    // 👋 dan salam: melambai; selebihnya melompat gembira.
    if (k == 0 || k == 4 || k == 5 || k == 6) {
      j.lambaiHingga = _t + 2.4;
    } else {
      j.lompatHingga = _t + 1.8;
    }
  }

  bool _papanKekunci(KeyEvent e) {
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return false;
    final arah = {
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
    };
    if (!arah.contains(e.logicalKey)) return false;
    e is KeyUpEvent ? _tekan.remove(e.logicalKey) : _tekan.add(e.logicalKey);
    double n(LogicalKeyboardKey k) => _tekan.contains(k) ? 1 : 0;
    _kayu = Offset(n(LogicalKeyboardKey.arrowRight) - n(LogicalKeyboardKey.arrowLeft),
        n(LogicalKeyboardKey.arrowDown) - n(LogicalKeyboardKey.arrowUp));
    _sasar = null;
    return true;
  }

  void _hantar() {
    final kini = (_saya.x.roundToDouble(), _saya.y.roundToDouble());
    if (kini == _dihantar) return;
    _dihantar = kini;
    _hantarTerakhir = _t;
    b.hantarGerak(kini.$1, kini.$2);
  }

  void _detik(Duration d) {
    final t = d.inMicroseconds / 1e6;
    final dt = (t - _t).clamp(0.0, .1);
    _t = t;

    // Diri sendiri: kayu ria, atau berjalan ke tempat yang diketik.
    final s = _saya;
    var v = _kayu;
    final sasar = _sasar;
    if (v == Offset.zero && sasar != null) {
      final beza = Offset(sasar.dx - s.x, (sasar.dy - s.y) * 1.6);
      if (beza.distance < 4) {
        _sasar = null;
      } else {
        v = beza / max(beza.distance, 1);
      }
    }
    if (v.distance > 1) v /= v.distance;
    s.gerak(v.dx * _laju * dt, v.dy * _laju / 1.6 * dt, dt);
    if (t - _hantarTerakhir > _selangHantar) _hantar();

    // Kawan lain.
    final ada = {for (final p in b.aktif) p.uid};
    _jasad.removeWhere((u, _) => u != b.uid && !ada.contains(u));
    for (final u in ada) {
      if (u == b.uid) continue;
      final g = b.gerak[u];
      final j = _jasad.putIfAbsent(u, () {
        final h = u.hashCode.abs();
        return _Jasad(g?.$1 ?? 120.0 + h % 700, g?.$2 ?? 360.0 + h ~/ 700 % 110);
      });
      if (g != null) {
        j
          ..tx = g.$1
          ..ty = g.$2;
      }
      j.ikut(dt);
    }
    _bingkai.value = t;
  }

  void _gerakKayu(Offset o) {
    final v = (o - const Offset(56, 56)) / 40;
    setState(() => _kayu = v.distance < .15 ? Offset.zero : (v.distance > 1 ? v / v.distance : v));
    _sasar = null;
  }

  void _kongsi() {
    Clipboard.setData(ClipboardData(text: 'Jom main SilangJawi! Kod bilik saya: ${b.kod}'));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('Kod disalin. Tampal dan hantar kepada kawan!', style: Fon.rumi(16, c: Colors.white))));
  }

  @override
  Widget build(BuildContext context) {
    final aktif = b.aktif;
    final belum = aktif.where((p) => !p.sedia).length;
    final sedia = b.saya?.sedia ?? false;
    final status = !b.bersambung
        ? 'Menyambung semula…'
        : aktif.length < minPemain
            ? 'Tunggu sekurang-kurangnya seorang kawan…'
            : belum > 0
                ? 'Menunggu $belum pemain…'
                : 'Semua sedia! Permainan bermula…';
    return Pentas(
      lapisan: const LatarPadang(),
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              key: const ValueKey('padang_lobi'),
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => _sasar = Offset(d.localPosition.dx.clamp(_padang.left, _padang.right),
                  d.localPosition.dy.clamp(_padang.top, _padang.bottom)),
              child: RepaintBoundary(child: CustomPaint(painter: _CatLobi(this))),
            ),
          ),
          const Positioned(top: 14, left: 16, child: ButangKembali(label: 'Keluar bilik')),
          Positioned(
            left: 128,
            top: 14,
            child: Timbul(
              key: const ValueKey('kod_bilik'),
              height: 46,
              radius: 99,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              label: 'Kod bilik ${b.kod}, ketik untuk salin',
              onTap: _kongsi,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Kod bilik', style: Fon.rumi(17)),
                  const SizedBox(width: 10),
                  Text(b.kod, style: Fon.rumi(25, w: FontWeight.w800, c: W.oren, h: 1.1).copyWith(letterSpacing: 4)),
                  const SizedBox(width: 6),
                  const Icon(Icons.copy_rounded, size: 20, color: W.dakwat),
                ],
              ),
            ),
          ),
          Positioned(right: 16, top: 14, width: 212, child: _senarai(aktif, status)),
          Positioned(left: 22, bottom: 18, child: _kayuRia()),
          Positioned(right: 174, bottom: 20, child: _barSapa()),
          Positioned(
            right: 16,
            bottom: 20,
            child: Timbul(
              key: const ValueKey('butang_sedia'),
              width: 142,
              height: 56,
              radius: 16,
              warna: sedia ? W.hijauMuda : W.kuning,
              onTap: () {
                Bunyi.kesan('buka_kunci', isipadu: .5);
                b.setSedia(!sedia);
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(sedia ? Icons.check_circle_rounded : Icons.play_arrow_rounded, size: 28, color: W.dakwat),
                  const SizedBox(width: 6),
                  Text(sedia ? 'Sedia!' : 'Sedia', style: Fon.rumi(22, w: FontWeight.w800)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _senarai(List<PemainBilik> aktif, String status) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          decoration: kotak(warna: W.krimPutih, radius: 20, bayang: 4),
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.groups_rounded, size: 22, color: W.dakwat),
                  const SizedBox(width: 8),
                  Text('Pemain ${aktif.length} / $hadPemain', style: Fon.rumi(17, w: FontWeight.w800)),
                ],
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 165),
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  children: [
                    for (final p in aktif)
                      SizedBox(
                        height: 33,
                        child: Row(
                          children: [
                            MukaCibi(watak: p.watak, saiz: 29),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text('${p.nama}${p.uid == b.uid ? ' (kamu)' : ''}',
                                  maxLines: 1, overflow: TextOverflow.ellipsis, style: Fon.rumi(14.5)),
                            ),
                            Text(p.sedia ? 'Sedia' : 'Belum', style: Fon.rumi(13, c: p.sedia ? W.hijau : W.oren)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(color: const Color(0xE61B2440), borderRadius: BorderRadius.circular(16)),
          child: Text(status, textAlign: TextAlign.center, style: Fon.rumi(14, c: Colors.white, h: 1.25)),
        ),
      ],
    );
  }

  Widget _kayuRia() {
    return Semantics(
      label: 'Kayu ria untuk berjalan',
      child: GestureDetector(
        key: const ValueKey('kayu_ria'),
        onPanDown: (d) => _gerakKayu(d.localPosition),
        onPanUpdate: (d) => _gerakKayu(d.localPosition),
        onPanEnd: (_) => setState(() => _kayu = Offset.zero),
        onPanCancel: () => setState(() => _kayu = Offset.zero),
        child: Container(
          width: 112,
          height: 112,
          decoration: BoxDecoration(
              color: const Color(0xA00A1240), shape: BoxShape.circle, border: Border.all(color: W.dakwat, width: 3)),
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (final (ikon, a) in const [
                (Icons.keyboard_arrow_up_rounded, Alignment.topCenter),
                (Icons.keyboard_arrow_down_rounded, Alignment.bottomCenter),
                (Icons.keyboard_arrow_left_rounded, Alignment.centerLeft),
                (Icons.keyboard_arrow_right_rounded, Alignment.centerRight),
              ])
                Align(alignment: a, child: Icon(ikon, size: 36, color: Colors.white)),
              Transform.translate(
                offset: _kayu * 30,
                child: Container(width: 40, height: 40, decoration: kotak(warna: W.kuning, radius: 20)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _barSapa() {
    void hantar(int k) {
      b.sapa(k);
      if (_bukaSapa) setState(() => _bukaSapa = false);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (_bukaSapa)
          Container(
            width: 330,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: kotak(warna: W.krimPutih, radius: 18, bayang: 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var k = 4; k < sapaan.length; k++)
                  Timbul(
                    key: ValueKey('sapa_$k'),
                    height: 38,
                    radius: 12,
                    bayang: 2,
                    sempadan: 2,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    warna: W.kuningPucat,
                    onTap: () => hantar(k),
                    child: Text(sapaan[k], style: Fon.rumi(15)),
                  ),
              ],
            ),
          ),
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: kotak(warna: W.krimPutih, radius: 20, bayang: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var k = 0; k < 4; k++)
                InkResponse(
                  key: ValueKey('sapa_$k'),
                  onTap: () => hantar(k),
                  radius: 24,
                  child: SizedBox(
                      width: 42, height: 50, child: Center(child: Text(sapaan[k], style: const TextStyle(fontSize: 25)))),
                ),
              const SizedBox(width: 4),
              GestureDetector(
                key: const ValueKey('butang_sapa'),
                onTap: () => setState(() => _bukaSapa = !_bukaSapa),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(color: W.kuningPucat, borderRadius: BorderRadius.circular(10)),
                  child: Row(
                    children: [
                      const Icon(Icons.chat_rounded, size: 19, color: W.dakwat),
                      const SizedBox(width: 5),
                      Text('Sapa', style: Fon.rumi(15)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CatLobi extends CustomPainter {
  _CatLobi(this.s) : super(repaint: s._bingkai);

  final _SkrinMultiLobiState s;

  @override
  void paint(Canvas c, Size size) {
    final t = s._t;
    final susun = [
      for (final p in s.b.aktif)
        if (s._jasad[p.uid] case final j?) (p, j),
    ]..sort((a, b) => a.$2.y.compareTo(b.$2.y));
    // Bilik ramai: watak dikecilkan sedikit supaya padang tidak sesak.
    final kecil = susun.length > 10 ? .82 : 1.0;

    for (final (p, j) in susun) {
      final saya = p.uid == s.b.uid;
      final sz = j.saiz * kecil;
      if (saya) {
        c.drawOval(
            Rect.fromCenter(center: Offset(j.x, j.y), width: 136 * sz, height: 41 * sz),
            Paint()
              ..color = W.kuning
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4);
      }
      lukisCibi(
          c,
          p.watak,
          Offset(j.x, j.y),
          sz,
          PoseCibi(
            t: t,
            fasa: j.fasa,
            jalan: j.jalan,
            arah: j.arah,
            lambai: ((j.lambaiHingga - t) / .25).clamp(0.0, 1.0),
            lompat: t < j.lompatHingga ? sin((j.lompatHingga - t) / .6 * pi).abs() * 34 : 0,
          ));
      final kunci = '${p.nama}|$saya';
      if (j.kunciLabel != kunci) {
        j
          ..kunciLabel = kunci
          ..label = _teks(p.nama, 13, Colors.white);
      }
      final l = j.label!;
      final kotak = Rect.fromCenter(center: Offset(j.x, j.y + 18), width: l.width + 18, height: 19);
      c.drawRRect(RRect.fromRectAndRadius(kotak, const Radius.circular(10)),
          Paint()..color = saya ? W.oren : const Color(0xD90C143C));
      l.paint(c, kotak.center - Offset(l.width / 2, l.height / 2));
    }

    // Gelembung sapaan di atas semua watak.
    for (final (_, j) in susun) {
      if (t >= j.cakapHingga) continue;
      final g = j.gelembung ??= _teks(j.cakap, j.cakap.runes.length <= 2 ? 24 : 14, W.dakwat);
      final sz = j.saiz * kecil;
      final bawah = j.y - 232 * sz - 6;
      final x = j.x.clamp(g.width / 2 + 16, lebarPentas - g.width / 2 - 16);
      final k = Rect.fromLTWH(x - g.width / 2 - 12, bawah - g.height - 10, g.width + 24, g.height + 8);
      final rupa = Path()
        ..addRRect(RRect.fromRectAndRadius(k, const Radius.circular(12)))
        ..addPolygon([Offset(j.x - 7, k.bottom - 1), Offset(j.x, k.bottom + 9), Offset(j.x + 7, k.bottom - 1)], true);
      c.drawPath(
          rupa,
          Paint()
            ..color = W.dakwat
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 5);
      c.drawPath(rupa, Paint()..color = Colors.white);
      g.paint(c, Offset(k.left + 12, k.top + 4));
    }
  }

  static TextPainter _teks(String s, double saiz, Color w) => TextPainter(
      text: TextSpan(text: s, style: Fon.rumi(saiz, c: w, h: 1.2)), textDirection: TextDirection.ltr, maxLines: 1)
    ..layout();

  @override
  bool shouldRepaint(_CatLobi o) => true;
}
