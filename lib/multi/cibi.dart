// Mode Multiplayer – 10 watak cibi (5 lelaki, 5 perempuan) yang dilukis
// dengan kod supaya kaki, tangan dan rambut boleh bergerak dengan licin.
//
// Setiap watak dilukis dengan tapak kaki di (0, 0); tinggi asal ~230 unit.

import 'dart:math';

import 'package:flutter/material.dart';

import '../tema.dart';

const _dk = Color(0xFF1B2440);

enum GayaCibi { songkok, topi, kerinting, cacak, fon, tudung, sanggul, tocang, ekor }

class Cibi {
  const Cibi(this.nama, this.gaya, this.kulit, this.rambut, this.baju, this.baju2, this.seluar, this.kasut, this.latar,
      {this.perempuan = false, this.tudung2 = _dk});

  final String nama;
  final GayaCibi gaya;

  /// [rambut] ialah warna tudung bagi watak bertudung ([tudung2] = lipatannya).
  final Color kulit, rambut, baju, baju2, seluar, kasut, latar, tudung2;
  final bool perempuan;

  static const senarai = <Cibi>[
    Cibi('Adam', GayaCibi.songkok, Color(0xFFE8B48A), Color(0xFF2A1F1C), Color(0xFF22A06B), Color(0xFFFFD25E),
        Color(0xFF22A06B), Color(0xFF2B2F45), Color(0xFF1F7A5A)),
    Cibi('Danial', GayaCibi.topi, Color(0xFFF2C49B), Color(0xFF4A2C1D), Color(0xFF3B82F6), Color(0xFFFFFFFF),
        Color(0xFF39456B), Color(0xFFEF4444), Color(0xFF2C5FC4)),
    Cibi('Kavin', GayaCibi.kerinting, Color(0xFF9A6240), Color(0xFF1D1716), Color(0xFFF97316), Color(0xFFFFFFFF),
        Color(0xFF23305E), Color(0xFFF8FAFC), Color(0xFFB8541A)),
    Cibi('Wei Jie', GayaCibi.cacak, Color(0xFFFAD7B5), Color(0xFF20242F), Color(0xFFFACC15), Color(0xFF1B2440),
        Color(0xFF5B6B8C), Color(0xFF0EA5B7), Color(0xFFA5820F)),
    Cibi('Irfan', GayaCibi.fon, Color(0xFFC98B5E), Color(0xFF2B1D18), Color(0xFF8B5CF6), Color(0xFF5EF0E0),
        Color(0xFF2A2F4A), Color(0xFF5EF0E0), Color(0xFF6D45C9)),
    Cibi('Aisyah', GayaCibi.tudung, Color(0xFFF2C49B), Color(0xFF14B8A6), Color(0xFFFFF4DC), Color(0xFF14B8A6),
        Color(0xFF3D6F8E), Color(0xFF8B5A3C), Color(0xFF0F8377),
        perempuan: true, tudung2: Color(0xFF0D8F82)),
    Cibi('Hana', GayaCibi.tudung, Color(0xFFDDA277), Color(0xFFF472B6), Color(0xFF4F5FD0), Color(0xFFFFD25E),
        Color(0xFF2F3878), Color(0xFFF9A8D4), Color(0xFFB83F80),
        perempuan: true, tudung2: Color(0xFFD14C93)),
    Cibi('Mei Ling', GayaCibi.sanggul, Color(0xFFFBDDBF), Color(0xFF25202B), Color(0xFFEF4444), Color(0xFFFFD25E),
        Color(0xFFFFF1E0), Color(0xFFEF4444), Color(0xFFB93232),
        perempuan: true),
    Cibi('Priya', GayaCibi.tocang, Color(0xFFA86C46), Color(0xFF1E1618), Color(0xFFD946EF), Color(0xFFFFD25E),
        Color(0xFF7E22CE), Color(0xFFFFD25E), Color(0xFF9A2CB0),
        perempuan: true),
    Cibi('Sofia', GayaCibi.ekor, Color(0xFFF6CDA6), Color(0xFF7A4426), Color(0xFFA3E635), Color(0xFF1B2440),
        Color(0xFF3B82A8), Color(0xFFFFFFFF), Color(0xFF5F8F17),
        perempuan: true),
  ];

  static Cibi dari(int i) => senarai[i.clamp(0, senarai.length - 1)];
}

/// Pose satu watak pada satu saat.
class PoseCibi {
  const PoseCibi({
    this.fasa = 0,
    this.jalan = 0,
    this.t = 0,
    this.arah = 1,
    this.lambai = 0,
    this.lompat = 0,
    this.bayang = true,
  });

  /// Fasa langkah (radian), kekuatan jalan 0–1, masa (saat), arah −1..1,
  /// lambaian 0–1 dan tinggi lompatan (unit watak).
  final double fasa, jalan, t, arah, lambai, lompat;
  final bool bayang;
}

final _laluan = <String, Path>{};

/// Laluan SVG ringkas (M, L, C, Q, Z koordinat mutlak), disimpan supaya tidak
/// dibaca semula setiap bingkai.
Path _p(String s) => _laluan.putIfAbsent(s, () {
      final path = Path();
      for (final m in RegExp(r'([MLCQZ])([^MLCQZ]*)').allMatches(s)) {
        final n = [for (final x in RegExp(r'-?[\d.]+').allMatches(m[2]!)) double.parse(x[0]!)];
        switch (m[1]) {
          case 'M':
            path.moveTo(n[0], n[1]);
          case 'L':
            for (var i = 0; i < n.length; i += 2) {
              path.lineTo(n[i], n[i + 1]);
            }
          case 'C':
            for (var i = 0; i < n.length; i += 6) {
              path.cubicTo(n[i], n[i + 1], n[i + 2], n[i + 3], n[i + 4], n[i + 5]);
            }
          case 'Q':
            for (var i = 0; i < n.length; i += 4) {
              path.quadraticBezierTo(n[i], n[i + 1], n[i + 2], n[i + 3]);
            }
          default:
            path.close();
        }
      }
      return path;
    });

Path _elips(double x, double y, double a, double b) =>
    Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: a * 2, height: b * 2));

void _isi(Canvas c, Path p, Color w, [double garis = 4]) {
  if (garis > 0) c.drawPath(p, _garis(_dk, garis * 2));
  c.drawPath(p, Paint()..color = w);
}

Paint _garis(Color w, double tebal, {bool bulat = false}) => Paint()
  ..color = w
  ..style = PaintingStyle.stroke
  ..strokeWidth = tebal
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = bulat ? StrokeCap.round : StrokeCap.butt;

/// Tangan / kaki dua ruas dengan satu sendi. Pulangkan hujungnya.
Offset _anggota(Canvas c, double x, double y, double a1, double a2, double l1, double l2, double tebal, Color w1,
    Color w2) {
  final p0 = Offset(x, y);
  final p1 = p0 + Offset(sin(a1), cos(a1)) * l1;
  final p2 = p1 + Offset(sin(a2), cos(a2)) * l2;
  c.drawPath(
      Path()
        ..moveTo(p0.dx, p0.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy),
      _garis(_dk, tebal + 8, bulat: true));
  c.drawLine(p1, p2, _garis(w2, tebal, bulat: true));
  c.drawLine(p0, p1, _garis(w1, tebal, bulat: true));
  return p2;
}

/// Lukis watak [i] dengan tapak kaki di [kaki].
void lukisCibi(Canvas c, int i, Offset kaki, double s, PoseCibi o) {
  final w = Cibi.dari(i);
  final g0 = w.gaya;
  final ph = o.fasa, a = o.jalan, t = o.t;
  final h = t + i * 1.37;
  if (o.bayang) {
    final k = 1 - min(.4, o.lompat / 120);
    c.drawOval(Rect.fromCenter(center: kaki, width: 80 * k * s, height: 20 * k * s), Paint()..color = const Color(0x52050A28));
  }
  c.save();
  c.translate(kaki.dx, kaki.dy - o.lompat * s);
  c.scale(s * (o.arah.abs() < .08 ? .08 : o.arah), s);

  final sudut = .62 * a;
  final dy = 42 * (1 - cos(sudut * sin(ph)));
  final nafas = sin(h * 2.4) * 1.4 * (1 - a);

  void lukisKaki(double hx, double f) {
    final an = sin(f) * sudut, bk = max(0.0, cos(f)) * .95 * a;
    final p = _anggota(c, hx, -52 + dy, an, an - bk, 22, 20, 17, w.seluar, w.seluar);
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate((bk - an) * .7);
    _isi(c, _p('M-10 -5 L6 -5 C16 -4 19 2 18 8 L-10 8 C-13 4 -13 -1 -10 -5Z'), w.kasut);
    c.restore();
  }

  final lenganPanjang = const {GayaCibi.topi, GayaCibi.fon, GayaCibi.tudung, GayaCibi.songkok}.contains(g0);
  void lukisTangan(double sx, double f, double lm) {
    final an = -sin(f) * .75 * a, b = .3 + .35 * a;
    final a1 = an * (1 - lm) + lm * 1.75;
    final a2 = (an + b) * (1 - lm) + lm * (2.45 + sin(t * 10) * .4);
    final p = _anggota(c, sx, -103 + dy - nafas * .6, a1, a2, 18 + lm * 8, 15 + lm * 7, 13, w.baju,
        lenganPanjang ? w.baju : w.kulit);
    _isi(c, _elips(p.dx, p.dy, 8.5, 8.5), w.kulit);
  }

  final ayun = sin(ph - .6) * a * 5 + sin(h * 1.8) * 1.5;

  // Belakang badan: rambut panjang, tocang, hujung tudung.
  c.save();
  c.translate(2, -160 + dy - nafas);
  switch (g0) {
    case GayaCibi.tocang:
      _isi(c, _p('M-50 -4 C-56 34 -50 56 -36 60 L36 56 C50 40 54 20 50 0Z'), w.rambut);
      for (var k = 0; k < 5; k++) {
        _isi(c, _elips(-44 - ayun * k * .55 - k * 2, 34 + k * 15, 10 - k * .8, 10), w.rambut);
      }
      _isi(c, _elips(-54 - ayun * 2.4, 107, 6, 5), w.baju2);
    case GayaCibi.ekor:
      _isi(
          c,
          Path()
            ..moveTo(-40, -30)
            ..cubicTo(-84, -44, -98, -6 + ayun, -84 - ayun, 34 + ayun)
            ..cubicTo(-72, 24, -58, 8, -42, -4)
            ..close(),
          w.rambut);
    case GayaCibi.tudung:
      _isi(
          c,
          Path()
            ..moveTo(-30, 26)
            ..cubicTo(-52, 40, -66 - ayun * 1.5, 58, -72 - ayun * 2.4, 76 + ayun)
            ..cubicTo(-54, 82, -36, 80, -20, 72)
            ..close(),
          w.tudung2);
    default:
  }
  c.restore();

  if (o.lambai < .05) lukisTangan(20, ph + pi, 0);
  lukisKaki(9, ph + pi);
  lukisKaki(-9, ph);

  _lukisBadan(c, w, dy - nafas * .5, sin(ph) * 3 * a, o.arah < 0);
  _lukisKepala(c, w, -160 + dy - nafas, sin(h * 1.3) * .025 + sin(ph * 2) * .018 * a, sin(ph) * 3 * a,
      kelip: h % 3.6 < .13, gembira: o.lambai > .4 || o.lompat > 3);

  lukisTangan(-21, ph, 0);
  if (o.lambai >= .05) lukisTangan(20, ph + pi, o.lambai);
  c.restore();
}

void _lukisBadan(Canvas c, Cibi w, double dy, double g, bool cermin) {
  c.save();
  c.translate(0, dy);
  if (w.perempuan) {
    _isi(
        c,
        Path()
          ..moveTo(-19, -116)
          ..lineTo(19, -116)
          ..cubicTo(27, -96, 30, -70, 36 + g, -44)
          ..cubicTo(16, -36, -16, -36, -36 + g, -44)
          ..cubicTo(-30, -70, -27, -96, -19, -116)
          ..close(),
        w.baju);
    c.drawPath(
        Path()
          ..moveTo(-33 + g, -51)
          ..quadraticBezierTo(0, -41, 33 + g, -51),
        _garis(w.baju2, 5));
  } else {
    _isi(c, _p('M-20 -116 L20 -116 C27 -100 28 -76 27 -50 C12 -44 -12 -44 -27 -50 C-28 -76 -27 -100 -20 -116Z'), w.baju);
  }
  void g2(String s, double tebal, [Color? k]) => c.drawPath(_p(s), _garis(k ?? w.baju2, tebal));
  switch (w.gaya) {
    case GayaCibi.songkok: // samping
      _isi(c, _p('M-28 -74 L28 -74 L31 -42 C12 -36 -12 -36 -31 -42Z'), w.baju2);
      g2('M-22 -72 L-12 -41 M-10 -72 L-20 -41 M-6 -72 L4 -41 M6 -72 L-4 -41 M10 -72 L20 -41 M22 -72 L12 -41', 2,
          const Color(0xFFC98A1B));
    case GayaCibi.topi:
      g2('M4 -102 L4 -90 M16 -102 L16 -92', 4);
      c.drawPath(_p('M-14 -70 L20 -70 L24 -54 L-18 -54Z'), Paint()..color = const Color(0x401B2440));
    case GayaCibi.kerinting: // nombor 7 (tidak terbalik bila pandang kiri)
      c.save();
      c.translate(5, 0);
      if (cermin) c.scale(-1, 1);
      g2('M-7 -86 L7 -86 L-2 -68', 5);
      c.restore();
    case GayaCibi.cacak:
      g2('M-27 -88 L27 -88 M-27 -74 L27 -74', 4);
    case GayaCibi.fon:
      g2('M6 -110 L6 -49 M-26 -72 L27 -72', 4);
    case GayaCibi.sanggul:
      g2('M-6 -104 Q10 -88 24 -90', 4);
      c.drawCircle(const Offset(8, -93), 4, Paint()..color = w.baju2);
    case GayaCibi.tocang:
      g2('M-18 -112 Q14 -86 30 -54', 8);
    case GayaCibi.ekor:
      g2('M7 -110 L9 -46', 3);
    case GayaCibi.tudung:
  }
  c.restore();
}

void _lukisKepala(Canvas c, Cibi w, double y, double condong, double g, {required bool kelip, required bool gembira}) {
  c.save();
  c.translate(3, y);
  c.rotate(condong);
  final td = w.gaya == GayaCibi.tudung;
  final cat = Paint();
  if (td) {
    _isi(
        c,
        Path()
          ..moveTo(-38, 28)
          ..cubicTo(-46, 58, -30, 82, -2 + g * .5, 86)
          ..cubicTo(26, 84, 42, 62, 42, 30)
          ..close(),
        w.rambut);
    _isi(
        c,
        _p('M-53 8 C-58 -38 -30 -60 4 -60 C40 -60 60 -36 55 8 C53 34 40 48 22 54 C6 58 -8 57 -20 53 C-42 46 -52 30 -53 8Z'),
        w.rambut);
    _isi(c, _elips(10, 5, 38, 36), w.kulit, 3);
  } else {
    _isi(c, _elips(-44, 10, 10, 12), w.kulit);
    _isi(c, _elips(0, 0, 49, 46), w.kulit);
    c.drawPath(_elips(-45, 10, 4, 6), cat..color = const Color(0x40783214));
  }

  // Muka.
  final mata = td ? const [-2.0, 30.0] : const [-1.0, 32.0];
  cat.color = const Color(0x52FF5A5A);
  c.drawPath(_elips(mata[0] - 9, 22, 8, 5), cat);
  c.drawPath(_elips(mata[1] + 7, 22, 7, 5), cat);
  const hitam = Color(0xFF231A2B);
  for (final q in mata) {
    if (kelip) {
      c.drawArc(Rect.fromCircle(center: Offset(q, 6), radius: 7), .3, 2.54, false, _garis(_dk, 3.5, bulat: true));
    } else {
      c.drawPath(_elips(q, 7, 7.5, 10.5), cat..color = hitam);
      c.drawPath(_elips(q + 2.5, 3, 3, 3.8), cat..color = Colors.white);
      c.drawPath(_elips(q - 2.5, 11.5, 1.6, 2), cat);
    }
    c.drawPath(
        Path()
          ..moveTo(q - 7, -10)
          ..quadraticBezierTo(q, -14, q + 7, -10),
        _garis(td ? const Color(0xFF3A2620) : w.rambut, 3.2, bulat: true));
    if (w.perempuan && !kelip) {
      final k = q > 10 ? 1 : -1;
      c.drawLine(Offset(q + 6 * k, 1), Offset(q + 11 * k, -3), _garis(hitam, 2.6, bulat: true));
    }
  }
  final mx = (mata[0] + mata[1]) / 2;
  if (gembira) {
    c.drawPath(
        Path()
          ..moveTo(mx - 8, 20)
          ..quadraticBezierTo(mx, 23, mx + 8, 20)
          ..quadraticBezierTo(mx + 6, 33, mx, 33)
          ..quadraticBezierTo(mx - 6, 33, mx - 8, 20),
        cat..color = const Color(0xFF8C2F39));
  } else {
    c.drawPath(
        Path()
          ..moveTo(mx - 6, 22)
          ..quadraticBezierTo(mx, 28, mx + 6, 22),
        _garis(const Color(0xFF7A2E33), 3, bulat: true));
  }

  _lukisRambut(c, w, cat);
  c.restore();
}

void _lukisRambut(Canvas c, Cibi w, Paint cat) {
  final r = w.rambut;
  switch (w.gaya) {
    case GayaCibi.songkok:
      _isi(c, _p('M-50 10 C-54 -8 -52 -20 -46 -26 L48 -26 C51 -16 51 -8 49 0 L42 -14 L-36 -14 L-40 12Z'), r, 3);
      _isi(c, _p('M-50 -18 L-42 -62 C-18 -72 26 -72 46 -62 L52 -18 C24 -28 -22 -28 -50 -18Z'), const Color(0xFF23263A));
      c.drawPath(_p('M-40 -57 Q2 -66 44 -57'), _garis(const Color(0xFF4A5078), 3));
    case GayaCibi.topi:
      _isi(
          c,
          _p('M-50 12 C-60 -34 -30 -60 4 -58 C40 -58 60 -32 50 2 C46 -12 40 -20 30 -27 C14 -16 -14 -13 -28 -20 C-33 -8 -38 0 -40 12Z'),
          r);
      _isi(c, _p('M-52 -16 C-52 -50 -26 -66 2 -66 C32 -66 52 -48 52 -18 C22 -26 -24 -26 -52 -16Z'), const Color(0xFFEF4444));
      _isi(c, _p('M18 -25 C42 -30 68 -24 78 -12 C60 -14 38 -12 20 -13Z'), const Color(0xFFC62F2F));
      c.drawCircle(const Offset(6, -44), 9, cat..color = Colors.white);
    case GayaCibi.kerinting:
      final bulat = [
        for (final (x, y, j) in const [
          (-46.0, -4.0, 12.0), (-46.0, -22.0, 14.0), (-34.0, -38.0, 15.0), (-16.0, -49.0, 16.0), //
          (6.0, -52.0, 16.0), (27.0, -46.0, 15.0), (42.0, -31.0, 14.0), (48.0, -14.0, 10.0),
          (-20.0, -26.0, 13.0), (2.0, -30.0, 13.0), (24.0, -28.0, 12.0),
        ])
          (Offset(x, y), j)
      ];
      for (final (o, j) in bulat) {
        c.drawCircle(o, j + 4, cat..color = _dk);
      }
      for (final (o, j) in bulat) {
        c.drawCircle(o, j, cat..color = r);
      }
    case GayaCibi.cacak:
      _isi(
          c,
          _p('M-50 12 C-56 -8 -54 -20 -50 -28 L-60 -40 L-42 -42 L-42 -62 L-22 -54 L-12 -74 L4 -58 L22 -74 L28 -55 L46 -60 L44 -42 L60 -34 L50 -22 C52 -12 51 -6 50 0 L42 -18 L30 -12 L20 -24 L6 -12 L-6 -24 L-20 -10 L-30 -20 L-40 12Z'),
          r);
      final cermin = _garis(const Color(0xFFE11D48), 3.5);
      c.drawPath(_elips(-1, 7, 14, 13), cermin);
      c.drawPath(_elips(32, 7, 13, 13), cermin);
      c.drawPath(_p('M13 6 L19 6 M-15 5 L-42 2'), cermin);
    case GayaCibi.fon:
      _isi(
          c,
          _p('M-50 12 C-60 -36 -30 -62 6 -60 C44 -58 60 -32 50 2 C48 -14 44 -22 36 -28 C30 -10 4 -8 -10 -26 C-14 -12 -28 -8 -34 -12 C-38 -4 -40 4 -40 12Z'),
          r);
      const putih = Color(0xFFE8ECFF);
      final lilit = Rect.fromCircle(center: const Offset(0, -4), radius: 57);
      c.drawArc(lilit, 3.35, 2.25, false, _garis(_dk, 15));
      c.drawArc(lilit, 3.35, 2.25, false, _garis(putih, 7));
      _isi(c, _elips(-50, 10, 13, 18), putih);
      c.drawPath(_elips(-50, 10, 7, 11), cat..color = w.baju2);
    case GayaCibi.sanggul:
      _isi(c, _elips(-36, -52, 18, 17), r);
      _isi(c, _elips(40, -50, 17, 16), r);
      _isi(
          c,
          _p('M-52 22 C-62 -34 -30 -60 4 -58 C42 -58 62 -32 52 18 C48 6 46 -4 44 -14 L-34 -14 C-38 0 -40 10 -42 24Z'),
          r);
      final reben = _garis(const Color(0xFFEF4444), 6);
      c.drawArc(Rect.fromCircle(center: const Offset(-27, -41), radius: 11), 2.2, 3.4, false, reben);
      c.drawArc(Rect.fromCircle(center: const Offset(32, -41), radius: 10), 3.8, 3.2, false, reben);
    case GayaCibi.tocang:
      _isi(
          c,
          _p('M-52 20 C-62 -36 -30 -60 4 -58 C42 -58 60 -34 51 14 C50 -8 38 -28 12 -38 C0 -22 -28 -12 -38 -8 C-42 2 -42 12 -44 22Z'),
          r);
      c.drawCircle(const Offset(17, -14), 3.2, cat..color = const Color(0xFFEF4444));
      _isi(c, _elips(-40, -22, 7, 7), const Color(0xFFFFD25E), 3);
    case GayaCibi.ekor:
      _isi(
          c,
          _p('M-51 16 C-60 -36 -30 -60 4 -58 C42 -58 60 -32 51 8 C49 -8 44 -18 36 -26 C20 -8 -14 -8 -34 -22 C-38 -8 -40 4 -42 16Z'),
          r);
      _isi(c, _p('M-40 -28 L-58 -42 L-56 -18Z'), const Color(0xFFF472B6), 3);
      _isi(c, _p('M-40 -28 L-30 -48 L-22 -32Z'), const Color(0xFFF472B6), 3);
    case GayaCibi.tudung:
      c.drawPath(_p('M-40 -26 Q-46 10 -26 38'), _garis(w.tudung2, 3));
      _isi(c, _elips(-22, 60, 6, 6), const Color(0xFFFFD25E), 2.5);
  }
}

/// Watak cibi berdiri (bernafas & berkelip), boleh melambai atau melompat.
class WatakCibi extends StatefulWidget {
  const WatakCibi({super.key, required this.watak, this.lebar = 120, this.lambai = false, this.lompat = false, this.jalan = false, this.arah = 1});

  final int watak;
  final double lebar, arah;
  final bool lambai, lompat, jalan;

  /// Matikan dalam ujian (pumpAndSettle tidak akan selesai jika berulang).
  static bool animasi = true;

  @override
  State<WatakCibi> createState() => _WatakCibiState();
}

class _WatakCibiState extends State<WatakCibi> with SingleTickerProviderStateMixin {
  late final AnimationController _jam = AnimationController(vsync: this, duration: const Duration(seconds: 60));

  @override
  void initState() {
    super.initState();
    if (WatakCibi.animasi) _jam.repeat();
  }

  @override
  void dispose() {
    _jam.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Watak ${Cibi.dari(widget.watak).nama}',
      image: true,
      child: RepaintBoundary(
        child: CustomPaint(size: Size(widget.lebar, widget.lebar * 1.25), painter: _CatCibi(widget, _jam)),
      ),
    );
  }
}

class _CatCibi extends CustomPainter {
  _CatCibi(this.w, this.jam) : super(repaint: jam);

  final WatakCibi w;
  final Animation<double> jam;

  @override
  void paint(Canvas canvas, Size s) {
    final t = jam.value * 60;
    lukisCibi(
      canvas,
      w.watak,
      Offset(s.width / 2, s.height * .94),
      s.height * .0039,
      PoseCibi(
        t: t,
        arah: w.arah,
        fasa: t * 7.2,
        jalan: w.jalan ? .8 : 0,
        lambai: w.lambai ? 1 : 0,
        lompat: w.lompat ? (sin(t * 5)).abs() * 18 : 0,
      ),
    );
  }

  @override
  bool shouldRepaint(_CatCibi o) =>
      o.w.watak != w.watak || o.w.lambai != w.lambai || o.w.lompat != w.lompat || o.w.jalan != w.jalan || o.w.arah != w.arah;
}

/// Ikon bulat muka watak (tidak bergerak).
class MukaCibi extends StatelessWidget {
  const MukaCibi({super.key, required this.watak, this.saiz = 40});

  final int watak;
  final double saiz;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: saiz,
      height: saiz,
      decoration: BoxDecoration(
        color: Cibi.dari(watak).latar,
        shape: BoxShape.circle,
        border: Border.all(color: W.dakwat, width: 2),
      ),
      child: ClipOval(child: CustomPaint(painter: _CatMuka(watak))),
    );
  }
}

class _CatMuka extends CustomPainter {
  _CatMuka(this.watak);

  final int watak;

  @override
  void paint(Canvas canvas, Size s) {
    final k = s.width / 128;
    canvas.clipRect(Offset.zero & s);
    lukisCibi(canvas, watak, Offset(s.width / 2 - 3 * k, s.height / 2 + 166 * k), k, const PoseCibi(t: .5, bayang: false));
  }

  @override
  bool shouldRepaint(_CatMuka o) => o.watak != watak;
}
