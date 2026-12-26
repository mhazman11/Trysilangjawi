import 'dart:math';

import 'package:flutter/material.dart';

import '../data/silang.dart';
import '../tema.dart';
import 'haiwan_bab2.dart';
import 'ui.dart';

/// Grid silang kata Jawi. Dilukis kanan-ke-kiri: lajur 0 di sebelah kanan.
class GridSilang extends StatelessWidget {
  const GridSilang({
    super.key,
    required this.susunan,
    required this.isian,
    required this.siap,
    this.aktif,
    this.salah = const {},
    this.onTapSel,
    this.saizMaks = 46,
    this.lebarMaks = 430,
    this.tinggiMaks = 360,
    this.tutup = const {},
    this.gayaTutup = GayaTutup.kabus,
    this.gayaPetak = const {},
  });

  final Susunan susunan;
  final Map<Sel, String> isian;
  final Set<int> siap;
  final int? aktif;
  final Set<Sel> salah;
  final ValueChanged<Sel>? onTapSel;
  final double saizMaks, lebarMaks, tinggiMaks;

  /// Petak yang ditutup kabus (Pulau Menara Jam) atau dakwat gurita (bos Bab 3).
  /// Ketik untuk lap.
  final Set<Sel> tutup;
  final GayaTutup gayaTutup;

  /// Gaya khas bagi petak tertentu (Multiplayer mencampurkan cabaran).
  final Map<Sel, GayaTutup> gayaPetak;

  double get saiz {
    final a = lebarMaks / susunan.lajur, b = tinggiMaks / susunan.baris;
    return [a, b, saizMaks].reduce((x, y) => x < y ? x : y);
  }

  @override
  Widget build(BuildContext context) {
    final s = saiz;
    final selAktif = aktif == null ? <Sel>{} : susunan.letakKata(aktif!).sel.toSet();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var r = 0; r < susunan.baris; r++)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var c = 0; c < susunan.lajur; c++) _sel((r, c), s, selAktif),
              ],
            ),
        ],
      ),
    );
  }

  Widget _sel(Sel sel, double s, Set<Sel> selAktif) {
    final milik = susunan.milik[sel];
    if (milik == null) return SizedBox(width: s, height: s);

    final selesai = milik.any(siap.contains);
    final isAktif = selAktif.contains(sel);
    final isSalah = salah.contains(sel);
    final huruf = isian[sel];
    final no = susunan.nombor[sel];
    final ditutup = tutup.contains(sel);
    final gayaTutup = gayaPetak[sel] ?? this.gayaTutup;

    final Color latar;
    if (isSalah) {
      latar = const Color(0xFFFFD4D4);
    } else if (selesai) {
      latar = W.hijauMuda;
    } else if (isAktif) {
      latar = W.kuningMuda;
    } else {
      latar = Colors.white;
    }

    return Semantics(
      label: ditutup
          ? 'Petak ${sel.$1 + 1},${sel.$2 + 1} ditutup ${switch (gayaTutup) { GayaTutup.kabus => 'kabus', GayaTutup.dakwat => 'dakwat', GayaTutup.kelawar => 'kelawar' }}, ketik untuk ${gayaTutup == GayaTutup.kelawar ? 'halau' : 'lap'}'
          : 'Petak ${sel.$1 + 1},${sel.$2 + 1}${huruf != null ? ' huruf $huruf' : ' kosong'}',
      button: onTapSel != null,
      child: GestureDetector(
        onTap: onTapSel == null ? null : () => onTapSel!(sel),
        child: Container(
          width: s,
          height: s,
          margin: EdgeInsets.zero,
          decoration: BoxDecoration(
            color: latar,
            border: Border.all(color: isAktif ? W.oren : W.dakwat, width: isAktif ? 2.6 : 1.6),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Stack(
            children: [
              if (no != null)
                Positioned(
                  top: 1,
                  right: 3,
                  child: Text('$no', style: Fon.rumi(s * 0.26, w: FontWeight.w800, c: W.oren, h: 1)),
                ),
              if (huruf != null)
                Center(
                  child: Padding(
                    padding: EdgeInsets.only(top: s * 0.06),
                    child: Text(
                      huruf,
                      style: Fon.jawi(s * 0.5, c: selesai ? W.hijau : W.dakwat, h: 1.1, skala: false),
                    ),
                  ),
                ),
              if (ditutup)
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.3, end: 1),
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack,
                    builder: (context, v, _) => Transform.scale(
                      scale: v,
                      child: CustomPaint(painter: _CatTutup(gayaTutup)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum GayaTutup { kabus, dakwat, kelawar }

/// Gumpalan kabus putih atau percikan dakwat ungu gelap di atas petak.
class _CatTutup extends CustomPainter {
  _CatTutup(this.gaya);

  final GayaTutup gaya;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    final r = s.width / 2;
    if (gaya == GayaTutup.kelawar) {
      canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(r * 0.3)), Paint()..color = const Color(0xE6221433));
      lukisKelawar(canvas, c + Offset(0, r * 0.08), s.width * 0.92, 0.2);
      return;
    }
    if (gaya == GayaTutup.kabus) {
      final cat = Paint()..color = const Color(0xF2F8FAFC);
      for (final o in const [Offset(-0.35, 0.1), Offset(0.3, 0.12), Offset(0, -0.18), Offset(0, 0.25)]) {
        canvas.drawCircle(c + o * r * 1.2, r * 0.62, cat);
      }
      final garis = Paint()
        ..color = const Color(0xFF94A3B8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;
      canvas.drawArc(Rect.fromCircle(center: c + Offset(0, -0.18) * r * 1.2, radius: r * 0.62), pi * 1.1, pi * 0.8, false, garis);
    } else {
      final cat = Paint()..color = const Color(0xF21E1033);
      canvas.drawCircle(c, r * 0.95, cat);
      for (var i = 0; i < 7; i++) {
        final a = i * 0.9 + 0.4;
        canvas.drawCircle(c + Offset(cos(a), sin(a)) * r * (0.95 + (i % 3) * 0.12), r * (0.16 + (i % 2) * 0.1), cat);
      }
      canvas.drawCircle(c + Offset(-r * 0.3, -r * 0.3), r * 0.14, Paint()..color = const Color(0x667C3AED));
    }
  }

  @override
  bool shouldRepaint(_CatTutup o) => o.gaya != gaya;
}

/// Rupa huruf yang dihalang pada papan kekunci: ais (Bab 1 Tahap 2),
/// kekunci rosak berpercik (Pulau Kota Teknologi), tertimbus pasir (Pulau Padang Pasir),
/// lahar membatu (Gunung Berapi) atau diduduki monyet nakal (Hutan Rimba).
enum GayaHalang { ais, rosak, pasir, batu, monyet }

/// Papan huruf Jawi (kanan ke kiri).
class PapanHuruf extends StatelessWidget {
  const PapanHuruf({
    super.key,
    required this.huruf,
    required this.onHuruf,
    this.onPadam,
    this.saiz = 40,
    this.lebar = 440,
    this.disorot = const {},
    this.beku = const {},
    this.pecah = const {},
    this.disambar = const {},
    this.gayaHalang = GayaHalang.ais,
    this.gayaKekunci = const {},
  });

  final List<String> huruf;
  final ValueChanged<String> onHuruf;
  final VoidCallback? onPadam;
  final double saiz, lebar;
  final Set<String> disorot;

  /// Tahap 2: huruf beku → bilangan ketukan lagi untuk memecahkan ais (1–3).
  final Map<String, int> beku;

  /// Huruf yang aisnya baru pecah (serpihan ais terbang).
  final Set<String> pecah;

  /// Tahap 3: huruf yang disambar petir (hangus & berkunci sehingga kuiz dijawab).
  final Set<String> disambar;

  /// Rupa huruf dalam [beku].
  final GayaHalang gayaHalang;

  /// Gaya khas bagi huruf tertentu (Multiplayer mencampurkan cabaran).
  final Map<String, GayaHalang> gayaKekunci;

  @override
  Widget build(BuildContext context) {
    String namaHalang(String h) => switch (gayaKekunci[h] ?? gayaHalang) {
      GayaHalang.ais => 'beku',
      GayaHalang.rosak => 'rosak',
      GayaHalang.pasir => 'tertimbus pasir',
      GayaHalang.batu => 'menjadi batu',
      GayaHalang.monyet => 'diduduki monyet',
    };
    return SizedBox(
      width: lebar,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          children: [
            for (final h in huruf)
              KesanKekunci(
                key: ValueKey('kesan_$h'),
                saiz: saiz,
                beku: beku[h],
                pecah: pecah.contains(h),
                disambar: disambar.contains(h),
                gaya: gayaKekunci[h] ?? gayaHalang,
                child: Timbul(
                  key: ValueKey('kekunci_$h'),
                  width: saiz,
                  height: saiz,
                  radius: 10,
                  bayang: 3,
                  sempadan: 2.4,
                  padding: EdgeInsets.zero,
                  warna: disambar.contains(h)
                      ? const Color(0xFF2E2648)
                      : (disorot.contains(h) ? W.kuningMuda : W.krimPutih),
                  label: beku.containsKey(h)
                      ? 'Huruf $h ${namaHalang(h)}, ketuk ${beku[h]} kali lagi'
                      : (disambar.contains(h) ? 'Huruf $h disambar petir, jawab kuiz' : 'Huruf $h'),
                  onTap: () => onHuruf(h),
                  child: Text(h,
                      style: Fon.jawi(saiz * 0.5,
                          h: 1.2, skala: false, c: disambar.contains(h) ? const Color(0xFF8D86A8) : W.dakwat)),
                ),
              ),
            if (onPadam != null)
              Timbul(
                key: const ValueKey('kekunci_padam'),
                width: saiz * 1.8,
                height: saiz,
                radius: 10,
                bayang: 3,
                sempadan: 2.4,
                padding: EdgeInsets.zero,
                warna: const Color(0xFFFFD4D4),
                label: 'Padam',
                onTap: onPadam,
                child: const Icon(Icons.backspace_outlined, size: 20, color: W.merah),
              ),
          ],
        ),
      ),
    );
  }
}

/// Hiasan cabaran di atas satu kekunci: blok ais (retak ikut ketukan),
/// serpihan ais bila pecah, atau kesan hangus berpercik bila disambar petir.
class KesanKekunci extends StatefulWidget {
  const KesanKekunci({
    super.key,
    required this.child,
    required this.saiz,
    this.beku,
    this.pecah = false,
    this.disambar = false,
    this.gaya = GayaHalang.ais,
  });

  final Widget child;
  final double saiz;
  final GayaHalang gaya;
  final int? beku;
  final bool pecah, disambar;

  @override
  State<KesanKekunci> createState() => _KesanKekunciState();
}

class _KesanKekunciState extends State<KesanKekunci> with TickerProviderStateMixin {
  late final AnimationController _goyang =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  late final AnimationController _serpih =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  late final AnimationController _percik =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void initState() {
    super.initState();
    if (widget.disambar) _percik.repeat();
  }

  @override
  void didUpdateWidget(KesanKekunci lama) {
    super.didUpdateWidget(lama);
    if (widget.beku != lama.beku && lama.beku != null) _goyang.forward(from: 0);
    if (widget.pecah && !lama.pecah) _serpih.forward(from: 0);
    if (widget.disambar && !lama.disambar) {
      _goyang.forward(from: 0);
      _percik.repeat();
    } else if (!widget.disambar && lama.disambar) {
      _percik.stop();
      _serpih.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _goyang.dispose();
    _serpih.dispose();
    _percik.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.saiz;
    final ais = widget.beku != null;
    return AnimatedBuilder(
      animation: Listenable.merge([_goyang, _serpih, _percik]),
      builder: (context, anak) {
        final g = _goyang.isAnimating ? sin(_goyang.value * pi * 6) * 5 * (1 - _goyang.value) : 0.0;
        return Transform.translate(
          offset: Offset(g, 0),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              anak!,
              if (ais)
                Positioned.fill(
                  bottom: 3,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: switch (widget.gaya) {
                        GayaHalang.ais => _CatAis(widget.beku!),
                        GayaHalang.rosak => _CatRosak(widget.beku!, _percik.value),
                        GayaHalang.pasir => _CatPasirKekunci(widget.beku!),
                        GayaHalang.batu => _CatBatu(widget.beku!),
                        GayaHalang.monyet => _CatMonyetKekunci(widget.beku!, _percik.value),
                      },
                    ),
                  ),
                ),
              if (widget.disambar)
                Positioned.fill(
                  bottom: 3,
                  child: IgnorePointer(child: CustomPaint(painter: _CatHangus(_percik.value))),
                ),
              if (_serpih.isAnimating)
                Positioned(
                  left: -s,
                  top: -s,
                  width: s * 3,
                  height: s * 3,
                  child: IgnorePointer(
                    child: CustomPaint(painter: _CatSerpih(_serpih.value, widget.disambar || !widget.pecah, batu: widget.gaya == GayaHalang.batu)),
                  ),
                ),
            ],
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _CatAis extends CustomPainter {
  _CatAis(this.baki);

  final int baki; // 3 = utuh, 2 = retak, 1 = retak besar

  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(10));
    canvas.drawRRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xD9FFFFFF), Color(0xC7BEE4FF), Color(0xD18CC8F5)],
        ).createShader(Offset.zero & s),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..color = const Color(0xFF5FB2E8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // Kilauan.
    final kilau = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(s.width * 0.18, s.height * 0.32), Offset(s.width * 0.32, s.height * 0.18), kilau);
    canvas.drawLine(Offset(s.width * 0.2, s.height * 0.5), Offset(s.width * 0.5, s.height * 0.2), kilau..strokeWidth = 1.6);
    // Retak ikut ketukan.
    final retak = Paint()
      ..color = const Color(0xFF0F4C78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    Offset p(double x, double y) => Offset(s.width * x, s.height * y);
    if (baki <= 2) {
      canvas.drawPath(
          Path()
            ..moveTo(p(.5, 0).dx, 0)
            ..lineTo(p(.44, .28).dx, p(.44, .28).dy)
            ..lineTo(p(.58, .44).dx, p(.58, .44).dy)
            ..lineTo(p(.4, .66).dx, p(.4, .66).dy)
            ..lineTo(p(.5, 1).dx, s.height),
          retak);
    }
    if (baki <= 1) {
      canvas.drawPath(
          Path()
            ..moveTo(0, p(0, .36).dy)
            ..lineTo(p(.24, .42).dx, p(.24, .42).dy)
            ..lineTo(p(.4, .66).dx, p(.4, .66).dy)
            ..moveTo(p(.58, .44).dx, p(.58, .44).dy)
            ..lineTo(p(.8, .3).dx, p(.8, .3).dy)
            ..lineTo(s.width, p(1, .42).dy)
            ..moveTo(p(.58, .44).dx, p(.58, .44).dy)
            ..lineTo(p(.74, .74).dx, p(.74, .74).dy)
            ..lineTo(p(.94, .86).dx, p(.94, .86).dy),
          retak);
    }
    // Baki ketukan di bucu.
    final tp = TextPainter(
      text: TextSpan(text: '$baki×', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF0F4C78))),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(s.width - tp.width - 4, s.height - tp.height - 1));
  }

  @override
  bool shouldRepaint(_CatAis o) => o.baki != baki;
}

/// Kekunci rosak: skrin retak gelap dengan percikan biru (perlu dibaiki).
class _CatRosak extends CustomPainter {
  _CatRosak(this.baki, this.t);

  final int baki;
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(10));
    canvas.drawRRect(r, Paint()..color = const Color(0xD9102A43));
    canvas.drawRRect(
      r,
      Paint()
        ..color = const Color(0xFF22D3EE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    final percik = Paint()
      ..color = Color.fromRGBO(103, 232, 249, 0.5 + 0.5 * sin(t * pi * 2).abs())
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(s.width * 0.55, s.height * 0.12)
        ..lineTo(s.width * 0.38, s.height * 0.46)
        ..lineTo(s.width * 0.58, s.height * 0.5)
        ..lineTo(s.width * 0.42, s.height * 0.86),
      percik,
    );
    if (baki <= 1) {
      canvas.drawLine(Offset(s.width * 0.15, s.height * 0.3), Offset(s.width * 0.85, s.height * 0.7), percik..strokeWidth = 1.4);
    }
    final tp = TextPainter(
      text: TextSpan(text: '$baki×', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF67E8F9))),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(s.width - tp.width - 4, s.height - tp.height - 1));
  }

  @override
  bool shouldRepaint(_CatRosak o) => o.baki != baki || o.t != t;
}

/// Kekunci tertimbus pasir (busut pasir; makin rendah setiap sapuan).
class _CatPasirKekunci extends CustomPainter {
  _CatPasirKekunci(this.baki);

  final int baki;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(10)));
    final tinggi = baki >= 2 ? 1.0 : 0.55;
    final atas = s.height * (1 - tinggi);
    final busut = Path()
      ..moveTo(0, s.height)
      ..lineTo(0, atas + s.height * 0.18)
      ..quadraticBezierTo(s.width * 0.3, atas - s.height * 0.05, s.width * 0.55, atas + s.height * 0.08)
      ..quadraticBezierTo(s.width * 0.8, atas + s.height * 0.16, s.width, atas + s.height * 0.1)
      ..lineTo(s.width, s.height)
      ..close();
    canvas.drawPath(
      busut,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xF2F4C26B), Color(0xF2C98A3A)],
        ).createShader(Offset.zero & s),
    );
    final bintik = Paint()..color = const Color(0x99A0642A);
    for (var i = 0; i < 9; i++) {
      canvas.drawCircle(Offset(s.width * ((i * 0.37) % 1), atas + s.height * (0.3 + (i * 0.23) % 0.6) * tinggi), 1.4, bintik);
    }
    canvas.restore();
    final tp = TextPainter(
      text: TextSpan(text: '$baki×', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF5B3A1E))),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(s.width - tp.width - 4, s.height - tp.height - 1));
  }

  @override
  bool shouldRepaint(_CatPasirKekunci o) => o.baki != baki;
}

/// Kekunci dibaluti lahar yang sudah keras menjadi batu (retak ikut ketukan).
class _CatBatu extends CustomPainter {
  _CatBatu(this.baki);

  final int baki; // 3 = utuh, 2 = retak, 1 = hampir pecah

  @override
  void paint(Canvas canvas, Size s) {
    final r = RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(10));
    canvas.drawRRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xF578716C), Color(0xF544403C), Color(0xF52A2623)],
        ).createShader(Offset.zero & s),
    );
    // Lahar yang masih membara di celah batu.
    final bara = Paint()
      ..color = const Color(0xFFFF7A1A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset p(double x, double y) => Offset(s.width * x, s.height * y);
    final retak = Path()
      ..moveTo(p(.1, .7).dx, p(.1, .7).dy)
      ..lineTo(p(.32, .6).dx, p(.32, .6).dy)
      ..lineTo(p(.45, .78).dx, p(.45, .78).dy);
    if (baki <= 2) {
      retak
        ..moveTo(p(.55, 0).dx, 0)
        ..lineTo(p(.48, .3).dx, p(.48, .3).dy)
        ..lineTo(p(.62, .5).dx, p(.62, .5).dy)
        ..lineTo(p(.5, .75).dx, p(.5, .75).dy);
    }
    if (baki <= 1) {
      retak
        ..moveTo(0, p(0, .35).dy)
        ..lineTo(p(.26, .4).dx, p(.26, .4).dy)
        ..lineTo(p(.48, .3).dx, p(.48, .3).dy)
        ..moveTo(p(.62, .5).dx, p(.62, .5).dy)
        ..lineTo(p(.86, .4).dx, p(.86, .4).dy)
        ..lineTo(s.width, p(1, .62).dy);
    }
    canvas.drawPath(retak, Paint()
      ..color = const Color(0x88FF7A1A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawPath(retak, bara);
    // Bintik batu.
    final bintik = Paint()..color = const Color(0x55000000);
    for (var i = 0; i < 6; i++) {
      canvas.drawCircle(p((i * 0.37 + 0.1) % 0.9 + 0.05, (i * 0.29 + 0.15) % 0.8 + 0.1), 2, bintik);
    }
    canvas.drawRRect(r, Paint()
      ..color = const Color(0xFF1C1917)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    final tp = TextPainter(
      text: TextSpan(text: '$baki×', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFFFFB37A))),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(s.width - tp.width - 4, s.height - tp.height - 1));
  }

  @override
  bool shouldRepaint(_CatBatu o) => o.baki != baki;
}

/// Monyet nakal duduk di atas kekunci (ketuk untuk halau).
class _CatMonyetKekunci extends CustomPainter {
  _CatMonyetKekunci(this.baki, this.t);

  final int baki;
  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(10)), Paint()..color = const Color(0xCC2F5D1E));
    // Daun pisang di belakang.
    final daun = Paint()..color = const Color(0xFF4CAF50);
    canvas.drawOval(Rect.fromLTWH(-s.width * 0.1, s.height * 0.55, s.width * 0.7, s.height * 0.35), daun);
    canvas.drawOval(Rect.fromLTWH(s.width * 0.4, s.height * 0.6, s.width * 0.7, s.height * 0.32), daun);
    lukisMonyet(canvas, Offset(s.width / 2, s.height * 0.46), s.width * 0.78, senyum: baki >= 2 ? 1.2 : 0.4);
    final tp = TextPainter(
      text: TextSpan(text: '$baki×', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(s.width - tp.width - 4, s.height - tp.height - 1));
  }

  @override
  bool shouldRepaint(_CatMonyetKekunci o) => o.baki != baki;
}

class _CatHangus extends CustomPainter {
  _CatHangus(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size s) {
    // Ikon kilat berkelip di bucu dan percikan elektrik.
    final kuning = Paint()..color = const Color(0xFFFFD43B);
    final kilat = Path()
      ..moveTo(s.width * 0.30, s.height * 0.02)
      ..lineTo(s.width * 0.08, s.height * 0.34)
      ..lineTo(s.width * 0.20, s.height * 0.34)
      ..lineTo(s.width * 0.14, s.height * 0.56)
      ..lineTo(s.width * 0.36, s.height * 0.22)
      ..lineTo(s.width * 0.24, s.height * 0.22)
      ..close();
    canvas.drawPath(kilat, kuning..color = Color.fromRGBO(255, 212, 59, 0.6 + 0.4 * sin(t * pi * 2).abs()));
    for (var i = 0; i < 4; i++) {
      final f = (t + i * 0.25) % 1;
      final a = i * 1.7 + t * 6;
      final c = Offset(s.width / 2 + cos(a) * s.width * 0.42, s.height / 2 + sin(a) * s.height * 0.42);
      canvas.drawCircle(c, 2.5 * (1 - f) + 1, Paint()..color = Color.fromRGBO(255, 243, 160, 1 - f));
    }
    // Ikon mangga kecil.
    final m = Paint()
      ..color = const Color(0xFFFFD43B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final b = Rect.fromLTWH(s.width * 0.06, s.height * 0.66, s.width * 0.24, s.height * 0.22);
    canvas.drawRRect(RRect.fromRectAndRadius(b, const Radius.circular(2)), m);
    canvas.drawArc(Rect.fromLTWH(b.left + b.width * 0.18, b.top - b.height * 0.6, b.width * 0.64, b.height * 1.1), pi, pi, false, m);
  }

  @override
  bool shouldRepaint(_CatHangus o) => o.t != t;
}

class _CatSerpih extends CustomPainter {
  _CatSerpih(this.v, this.percikan, {this.batu = false});

  final double v;

  /// Serpihan batu kelabu (lahar membatu) dan bukan ais.
  final bool batu;
  final bool percikan; // true = percikan emas (huruf dibuka semula), false = serpihan ais

  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2, s.height / 2);
    final cat = Paint();
    for (var i = 0; i < 12; i++) {
      final a = i / 12 * pi * 2 + 0.3;
      final jarak = s.width * 0.18 + v * s.width * 0.32;
      final p = c + Offset(cos(a), sin(a)) * jarak + Offset(0, v * v * 24);
      cat.color = percikan
          ? Color.fromRGBO(255, 212, 59, 1 - v)
          : batu
              ? (i.isEven ? const Color(0xFF57534E) : const Color(0xFFFF7A1A)).withValues(alpha: 1 - v)
              : Color.fromRGBO(i.isEven ? 255 : 190, i.isEven ? 255 : 228, 255, 1 - v);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(v * 4 + i);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 7 - v * 3, height: 5 - v * 2), cat);
      canvas.restore();
    }
    // Gelang cahaya.
    canvas.drawCircle(
      c,
      s.width * 0.18 + v * s.width * 0.25,
      Paint()
        ..color = (percikan ? const Color(0xFFFFD43B) : (batu ? const Color(0xFFFF8A3D) : const Color(0xFF78C8FF)))
            .withValues(alpha: 0.8 * (1 - v))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  @override
  bool shouldRepaint(_CatSerpih o) => o.v != v;
}

/// Logik permainan silang kata yang dikongsi skrin Permainan & Lawan Bos.
class LogikSilang {
  LogikSilang(this.susunan, this.jawapan);

  final Susunan susunan;

  /// Senarai huruf setiap perkataan, ikut indeks kata.
  final List<List<String>> jawapan;

  final Map<Sel, String> isian = {};
  final Set<int> siap = {};
  final Set<Sel> terkunci = {};
  int? aktif;

  bool get semuaSiap => siap.length == jawapan.length;

  List<Sel> selKata(int k) => susunan.letakKata(k).sel;

  /// Ketik petak: pilih perkataan (tukar arah jika petak silang ditekan semula).
  void tekanSel(Sel s) {
    final milik = susunan.milik[s];
    if (milik == null) return;
    final belum = milik.where((k) => !siap.contains(k)).toList();
    if (belum.isEmpty) return;
    if (belum.length > 1 && belum.contains(aktif)) {
      aktif = belum.firstWhere((k) => k != aktif);
    } else {
      aktif = belum.first;
    }
  }

  void pilihKata(int k) {
    if (!siap.contains(k)) aktif = k;
  }

  /// Isi petak kosong pertama dalam perkataan aktif.
  bool taip(String h) {
    final k = aktif;
    if (k == null) return false;
    for (final s in selKata(k)) {
      if (!isian.containsKey(s)) {
        isian[s] = h;
        return true;
      }
    }
    return false;
  }

  /// Padam huruf terakhir (yang tidak terkunci) dalam perkataan aktif.
  void padam() {
    final k = aktif;
    if (k == null) return;
    for (final s in selKata(k).reversed) {
      if (isian.containsKey(s) && !terkunci.contains(s)) {
        isian.remove(s);
        return;
      }
    }
  }

  bool penuh(int k) => selKata(k).every(isian.containsKey);

  String ejaan(int k) => [for (final s in selKata(k)) isian[s] ?? ''].join();

  /// Semak perkataan aktif. Betul → kunci; salah → pulangkan petak salah.
  ({bool betul, Set<Sel> salah}) semak() {
    final k = aktif!;
    final sel = selKata(k);
    final salah = <Sel>{};
    for (var i = 0; i < sel.length; i++) {
      if (isian[sel[i]] != jawapan[k][i]) salah.add(sel[i]);
    }
    if (salah.isEmpty) {
      siap.add(k);
      terkunci.addAll(sel);
      return (betul: true, salah: salah);
    }
    return (betul: false, salah: salah);
  }

  /// Kosongkan petak yang salah (huruf silang yang betul dikekalkan).
  void buangSalah(Set<Sel> salah) {
    for (final s in salah) {
      if (!terkunci.contains(s)) isian.remove(s);
    }
  }

  /// Dedahkan satu huruf dalam perkataan aktif. Pulangkan false jika tiada.
  bool petunjuk() {
    final k = aktif;
    if (k == null) return false;
    final sel = selKata(k);
    for (var i = 0; i < sel.length; i++) {
      if (isian[sel[i]] != jawapan[k][i]) {
        isian[sel[i]] = jawapan[k][i];
        terkunci.add(sel[i]);
        return true;
      }
    }
    return false;
  }

  /// Pilih perkataan seterusnya yang belum siap.
  void seterusnya() {
    for (var k = 0; k < jawapan.length; k++) {
      if (!siap.contains(k)) {
        aktif = k;
        return;
      }
    }
    aktif = null;
  }
}
