// Mode Multiplayer – latar padang sekolah pada waktu siang (lobi & pilih watak).
// Bahagian yang tetap dilukis sekali; hanya awan, wau dan jubin huruf bergerak.

import 'dart:math';

import 'package:flutter/material.dart';

import '../tema.dart';
import 'cibi.dart';

double _rnd(num n) {
  final v = sin(n * 127.1) * 43758.5453;
  return v - v.floorToDouble();
}

const _dk = Color(0xFF1B2440);

class LatarPadang extends StatefulWidget {
  const LatarPadang({super.key});

  @override
  State<LatarPadang> createState() => _LatarPadangState();
}

class _LatarPadangState extends State<LatarPadang> with SingleTickerProviderStateMixin {
  // Tempoh satu pusingan awan supaya tiada lompatan bila berulang.
  late final AnimationController _jam = AnimationController(vsync: this, duration: const Duration(seconds: 240));

  @override
  void initState() {
    super.initState();
    PaintingBinding.instance.systemFonts.addListener(_fonTiba);
    if (WatakCibi.animasi) _jam.repeat();
  }

  /// Huruf Jawi disusun semula selepas fonnya habis dimuat turun.
  void _fonTiba() {
    for (final (tp, _, _) in _CatLangit._huruf) {
      tp.markNeedsLayout();
    }
  }

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_fonTiba);
    _jam.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _CatPadang())),
        RepaintBoundary(child: CustomPaint(painter: _CatLangit(_jam))),
      ],
    );
  }
}

/// Skala koordinat 960 x 540 supaya memenuhi [s]. Garis rumput kekal di
/// tempat yang sama dengan kandungan Pentas (berpusat, dipotong di tepi).
void _penuhi(Canvas c, Size s) {
  final k = max(s.width / lebarPentas, s.height / tinggiPentas);
  c.translate((s.width - lebarPentas * k) / 2, (s.height - tinggiPentas * k) / 2);
  c.scale(k);
}

class _CatPadang extends CustomPainter {
  @override
  void paint(Canvas c, Size size) {
    c.clipRect(Offset.zero & size);
    _penuhi(c, size);
    final cat = Paint();
    void elips(double x, double y, double a, double b, Color w) =>
        c.drawOval(Rect.fromCenter(center: Offset(x, y), width: a * 2, height: b * 2), cat..color = w);

    const langit = Rect.fromLTWH(0, 0, 960, 312);
    c.drawRect(
        langit,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF4DB8F5), Color(0xFF9ADEFB), Color(0xFFE3F8FF)]).createShader(langit));
    final sinar = Rect.fromCircle(center: const Offset(486, 92), radius: 170);
    c.drawCircle(
        sinar.center,
        170,
        Paint()
          ..shader = const RadialGradient(colors: [Color(0xFFFFFBE0), Color(0xD9FFF096), Color(0x00FFF096)], stops: [0, .2, 1])
              .createShader(sinar));
    elips(486, 92, 30, 30, const Color(0xFFFFE27A));

    void bukit(Color w, List<double> q) {
      final p = Path()
        ..moveTo(0, 320)
        ..lineTo(0, q[0]);
      final s = 960 / (q.length - 1);
      for (var i = 0; i < q.length - 1; i++) {
        p.cubicTo((i + .5) * s, q[i], (i + .5) * s, q[i + 1], (i + 1) * s, q[i + 1]);
      }
      p.lineTo(960, 320);
      c.drawPath(p, cat..color = w);
    }

    bukit(const Color(0xFFA9DDC9), [214, 250, 196, 246, 206, 240, 190]);
    bukit(const Color(0xFF7CCB92), [262, 232, 270, 244, 268, 236, 262]);
    _sekolah(c, cat);
    bukit(const Color(0xFF4FB463), [292, 280, 296, 298, 302, 300, 284]);

    // Padang berjalur potongan rumput.
    c.drawRect(const Rect.fromLTWH(0, 302, 960, 238), cat..color = const Color(0xFF8FDB5A));
    double jalur(int q) => 302 + 238 * pow(q / 8, 1.6).toDouble();
    for (var k = 0; k < 8; k += 2) {
      c.drawRect(Rect.fromLTRB(0, jalur(k), 960, jalur(k + 1)), cat..color = const Color(0xFF7FD04E));
    }
    final kapur = Paint()
      ..color = const Color(0xD9FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    c.drawPath(
        Path()
          ..moveTo(-60, 540)
          ..lineTo(150, 322)
          ..lineTo(810, 322)
          ..lineTo(1020, 540),
        kapur);
    c.drawOval(Rect.fromCenter(center: const Offset(480, 420), width: 340, height: 92), kapur);
    c.drawLine(const Offset(480, 322), const Offset(480, 540), kapur..strokeWidth = 3);
    _gol(c, 128, 1);
    _gol(c, 832, -1);

    void pokok(double x, double y, double z) {
      c.save();
      c.translate(x, y);
      c.scale(z);
      elips(0, 2, 44, 8, const Color(0x4014501E));
      c.drawRect(const Rect.fromLTWH(-7, -52, 14, 54), cat..color = const Color(0xFF8B5A34));
      for (final (a, b, r) in const [(-24.0, -66.0, 26.0), (24.0, -66.0, 26.0), (0.0, -92.0, 32.0)]) {
        elips(a, b, r, r, const Color(0xFF2F9E4F));
      }
      for (final (a, b, r) in const [(-28.0, -74.0, 14.0), (14.0, -78.0, 14.0), (-6.0, -104.0, 17.0)]) {
        elips(a, b, r, r, const Color(0xFF57C46A));
      }
      c.restore();
    }

    pokok(40, 366, 1.15);
    pokok(920, 368, 1.15);
    pokok(250, 308, .5);
    pokok(420, 306, .42);

    final rumput = Paint()
      ..color = const Color(0xFF4FA636)
      ..strokeWidth = 2;
    for (var i = 0; i < 34; i++) {
      final x = _rnd(i + 5) * 960, y = 400 + _rnd(i + 40) * 136;
      c.drawLine(Offset(x - 4, y), Offset(x - 6, y - 8), rumput);
      c.drawLine(Offset(x, y), Offset(x, y - 10), rumput);
      c.drawLine(Offset(x + 4, y), Offset(x + 7, y - 7), rumput);
      if (i % 3 != 0) continue;
      final w = const [Colors.white, Color(0xFFFFD25E), Color(0xFFFF8FB8)][i % 9 ~/ 3];
      for (var k = 0; k < 5; k++) {
        elips(x + 12 + cos(k * 1.257) * 3.4, y - 5 + sin(k * 1.257) * 3.4, 2.4, 2.4, w);
      }
      elips(x + 12, y - 5, 2, 2, const Color(0xFFF59E0B));
    }
  }

  void _sekolah(Canvas c, Paint cat) {
    const krim = Color(0xFFFFF4D6), bumbung = Color(0xFFE2574C);
    void kotak(double x, double y, double w, double h, Color k) => c.drawRect(Rect.fromLTWH(x, y, w, h), cat..color = k);
    void rupa(List<Offset> q, Color k) => c.drawPath(Path()..addPolygon(q, true), cat..color = k);
    kotak(560, 238, 176, 62, krim);
    rupa(const [Offset(550, 240), Offset(572, 220), Offset(724, 220), Offset(746, 240)], bumbung);
    kotak(626, 206, 44, 94, krim);
    rupa(const [Offset(618, 208), Offset(648, 184), Offset(678, 208)], bumbung);
    for (final x in const [570.0, 596.0, 680.0, 706.0]) {
      kotak(x, 248, 16, 14, const Color(0xFF5BA9D6));
      kotak(x, 274, 16, 14, const Color(0xFF5BA9D6));
    }
    c.drawCircle(const Offset(648, 224), 9, cat..color = Colors.white);
    kotak(639, 274, 18, 26, const Color(0xFF8B5A3C));
  }

  void _gol(Canvas c, double x, double k) {
    final jaring = Paint()
      ..color = const Color(0x99FFFFFF)
      ..strokeWidth = 1;
    for (var i = 0; i <= 7; i++) {
      c.drawLine(Offset(x + k * i * 9, 312), Offset(x + k * i * 9, 364), jaring);
    }
    for (var i = 0; i <= 5; i++) {
      c.drawLine(Offset(x, 312 + i * 10), Offset(x + k * 64, 312 + i * 10), jaring);
    }
    c.drawPath(
        Path()
          ..moveTo(x, 366)
          ..lineTo(x, 310)
          ..lineTo(x + k * 64, 310)
          ..lineTo(x + k * 64, 366),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5);
  }

  @override
  bool shouldRepaint(_CatPadang o) => false;
}

class _CatLangit extends CustomPainter {
  _CatLangit(this.jam) : super(repaint: jam);

  final Animation<double> jam;

  static final _huruf = [
    for (final (h, x, y, w) in const [
      ('ا', 52.0, 112.0, Color(0xFFFFF8E7)),
      ('ج', 318.0, 150.0, Color(0xFFD6F5E0)),
      ('ڤ', 570.0, 72.0, Color(0xFFFFE9B0)),
      ('ڠ', 690.0, 118.0, Color(0xFFDDEBFF)),
    ])
      (
        TextPainter(
            text: TextSpan(text: h, style: Fon.jawi(24, c: _dk, h: 1.2, skala: false)), textDirection: TextDirection.rtl),
        Offset(x, y),
        w
      )
  ];

  @override
  void paint(Canvas c, Size size) {
    c.clipRect(Offset.zero & size);
    _penuhi(c, size);
    final t = jam.value * 240;
    final cat = Paint();
    for (final (x0, y, s, pusing) in const [
      (230.0, 86.0, .9, 1.0), (600.0, 150.0, .65, 1.0), (860.0, 96.0, 1.0, 2.0), (20.0, 166.0, .6, 1.0), //
    ]) {
      final x = (x0 + 140 + jam.value * 1240 * pusing) % 1240 - 140;
      final p = Path()..addRect(Rect.fromLTWH(x - 26 * s, y + 6 * s, 114 * s, 19 * s));
      for (final (q, w, r) in const [(0.0, 0.0, 26.0), (28.0, -13.0, 31.0), (60.0, -3.0, 27.0), (86.0, 6.0, 18.0), (-24.0, 8.0, 17.0)]) {
        p.addOval(Rect.fromCircle(center: Offset(x + q * s, y + w * s), radius: r * s));
      }
      c.drawPath(p, cat..color = const Color(0xF2FFFFFF));
    }
    _wau(c, 390, 92, .72, const Color(0xFFE2574C), 0, t);
    _wau(c, 196, 120, .55, const Color(0xFF3B82F6), 2, t);
    for (var i = 0; i < _huruf.length; i++) {
      final (tp, o, w) = _huruf[i];
      c.save();
      c.translate(o.dx, o.dy + sin(t * 1.1 + i * 1.7) * 7);
      c.rotate(sin(t * .7 + i) * .1);
      final r = RRect.fromRectAndRadius(const Rect.fromLTWH(-19, -19, 38, 38), const Radius.circular(8));
      c.drawRRect(r.inflate(2), cat..color = _dk);
      c.drawRRect(r, cat..color = w);
      tp.layout();
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2 - 1));
      c.restore();
    }
  }

  void _wau(Canvas c, double x, double y, double s, Color w, double f, double t) {
    c.save();
    c.translate(x + sin(t * .8 + f) * 10, y + cos(t * 1.1 + f) * 7);
    c.rotate(.25 + sin(t * .9 + f) * .12);
    c.scale(s);
    final garis = Paint()
      ..color = _dk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round;
    c.drawPath(
        Path()
          ..moveTo(0, 10)
          ..quadraticBezierTo(-16, 60, 8, 110),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
    final sayap = Path()
      ..moveTo(0, -34)
      ..cubicTo(12, -20, 40, -22, 46, -6)
      ..cubicTo(30, 0, 10, 2, 0, 10)
      ..cubicTo(-10, 2, -30, 0, -46, -6)
      ..cubicTo(-40, -22, -12, -20, 0, -34)
      ..close();
    final ekor = Path()
      ..moveTo(-22, 22)
      ..cubicTo(-20, 40, 20, 40, 22, 22)
      ..cubicTo(12, 30, -12, 30, -22, 22)
      ..close();
    c.drawPath(sayap, garis);
    c.drawPath(sayap, Paint()..color = w);
    c.drawPath(ekor, garis);
    c.drawPath(ekor, Paint()..color = const Color(0xFFFFD25E));
    c.drawCircle(const Offset(0, -9), 6, Paint()..color = Colors.white);
    c.restore();
  }

  @override
  bool shouldRepaint(_CatLangit o) => false;
}
