import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../bunyi.dart';
import '../multi/bilik.dart';
import '../multi/cibi.dart';
import '../tema.dart';
import '../widgets/ui.dart';

/// Kedudukan akhir semua pemain dalam bilik.
class SkrinMultiAkhir extends StatefulWidget {
  const SkrinMultiAkhir({super.key, required this.bilik, required this.benih});

  final Bilik bilik;
  final int benih;

  @override
  State<SkrinMultiAkhir> createState() => _SkrinMultiAkhirState();
}

class _SkrinMultiAkhirState extends State<SkrinMultiAkhir> {
  Bilik get b => widget.bilik;
  late List<BarisMarkah> _senarai = b.kedudukan;

  /// Beberapa saat pertama masih menerima markah kawan yang lambat sampai.
  bool _muktamad = false;
  late final Timer _tutup;

  @override
  void initState() {
    super.initState();
    b.addListener(_ubah);
    _tutup = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      _ubah();
      setState(() => _muktamad = true);
      Bunyi.kesan('peti_terbuka');
    });
  }

  @override
  void dispose() {
    b.removeListener(_ubah);
    _tutup.cancel();
    super.dispose();
  }

  void _ubah() {
    if (!mounted || _muktamad || b.info.benih != widget.benih) return;
    setState(() => _senarai = b.kedudukan);
  }

  void _lobi({required bool mainLagi}) {
    b.keLobi(mainLagi: mainLagi);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final saya = _senarai.indexWhere((r) => r.pemain.uid == b.uid);
    final juara = _senarai.isEmpty ? '' : _senarai.first.pemain.nama;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) _lobi(mainLagi: false);
      },
      child: Pentas(
        child: Stack(
          children: [
            const Positioned(left: 0, top: 0, width: 530, height: 330, child: _Konfeti()),
            Positioned(
              left: 75,
              top: 12,
              width: 380,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                decoration: kotak(warna: W.krimPutih, radius: 18, bayang: 4),
                child: Column(
                  children: [
                    Text('Masa tamat!', style: Fon.rumi(32, w: FontWeight.w800, h: 1.25)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        !_muktamad
                            ? 'Mengira markah…'
                            : saya == 0
                                ? 'Tahniah ${b.saya?.nama ?? ''}, juara Bilik ${b.kod}!'
                                : 'Tahniah $juara! Kamu di tempat ke-${saya + 1}.',
                        style: Fon.rumi(17, h: 1.2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_senarai.length > 1) _podium(1, 34, 100, const Color(0xFFD5DDEE), 128),
            if (_senarai.isNotEmpty) _podium(0, 190, 132, W.kuning, 152),
            if (_senarai.length > 2) _podium(2, 346, 82, const Color(0xFFF0B486), 128),
            Positioned(left: 536, top: 20, width: 408, height: 440, child: _jadual()),
            Positioned(
              left: 34,
              bottom: 14,
              child: _butang('akhir_rumah', 210, Colors.white, Icons.home_rounded, 'Laman Utama',
                  () => Navigator.of(context).popUntil((r) => r.isFirst)),
            ),
            Positioned(
              left: 536,
              bottom: 14,
              child: _butang('akhir_lobi', 190, const Color(0xFF5BE8B0), Icons.groups_rounded, 'Balik ke Lobi',
                  () => _lobi(mainLagi: false)),
            ),
            Positioned(
              left: 740,
              bottom: 14,
              child: _butang(
                  'akhir_main_lagi', 204, W.kuning, Icons.replay_rounded, 'Main Lagi', () => _lobi(mainLagi: true)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _butang(String k, double lebar, Color warna, IconData ikon, String teks, VoidCallback onTap) => Timbul(
        key: ValueKey(k),
        width: lebar,
        height: 52,
        radius: 16,
        padding: EdgeInsets.zero,
        warna: warna,
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 26, color: W.dakwat),
            const SizedBox(width: 6),
            Text(teks, style: Fon.rumi(19, w: FontWeight.w800)),
          ],
        ),
      );

  Widget _podium(int i, double x, double tinggi, Color warna, double lebar) {
    final r = _senarai[i];
    return Positioned(
      left: x - 20,
      bottom: 78,
      width: 190,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.translate(
            offset: const Offset(0, 9),
            child: WatakCibi(watak: r.pemain.watak, lebar: lebar, lambai: i != 1, lompat: i == 0, arah: i == 2 ? -1 : 1),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 20, end: tinggi),
            duration: Duration(milliseconds: 700 + 200 * (2 - i)),
            curve: Curves.easeOutCubic,
            builder: (context, h, anak) => Container(
              width: 150,
              height: h,
              decoration: BoxDecoration(
                color: warna,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                border: Border.all(color: W.dakwat, width: 3),
              ),
              child: ClipRect(child: OverflowBox(maxHeight: 200, alignment: Alignment.topCenter, child: anak)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 2),
                Text(r.pemain.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: Fon.rumi(17, w: FontWeight.w800, h: 1.2)),
                Text('${r.markah}', style: Fon.rumi(25, w: FontWeight.w800, h: 1.05)),
                Text('${i + 1}',
                    style: Fon.rumi(i == 0 ? 42 : 24, w: FontWeight.w800, c: W.dakwat.withValues(alpha: .45), h: 1.1)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _jadual() {
    return Container(
      decoration: kotak(warna: W.krimPutih, radius: 20, bayang: 4),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.emoji_events_rounded, size: 28, color: W.emas),
              const SizedBox(width: 6),
              Text('Kedudukan Akhir', style: Fon.rumi(23, w: FontWeight.w800)),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: Row(
              children: [
                Text('Pemain', style: Fon.rumi(13, c: W.kelabu)),
                const Spacer(),
                Text('Perkataan', style: Fon.rumi(13, c: W.kelabu)),
                SizedBox(
                    width: 74, child: Text('Markah', textAlign: TextAlign.right, style: Fon.rumi(13, c: W.kelabu))),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              key: const ValueKey('senarai_akhir'),
              padding: EdgeInsets.zero,
              itemCount: _senarai.length,
              separatorBuilder: (_, __) => const SizedBox(height: 7),
              itemBuilder: (context, i) {
                final r = _senarai[i];
                final aku = r.pemain.uid == b.uid;
                return Container(
                  height: 58,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                      color: aku ? W.kuning : const Color(0xFFF1EEE4), borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      SizedBox(width: 26, child: Text('${i + 1}', style: Fon.rumi(20, w: FontWeight.w800))),
                      MukaCibi(watak: r.pemain.watak, saiz: 44),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('${r.pemain.nama}${aku ? ' (kamu)' : ''}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: Fon.rumi(17)),
                      ),
                      Text('${r.perkataan}', style: Fon.rumi(17, w: FontWeight.w800)),
                      SizedBox(
                          width: 74,
                          child: Text('${r.markah}',
                              textAlign: TextAlign.right, style: Fon.rumi(21, w: FontWeight.w800))),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Kertas warna-warni yang jatuh perlahan sekali sahaja.
class _Konfeti extends StatelessWidget {
  const _Konfeti();

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(seconds: 3),
        curve: Curves.easeOut,
        builder: (context, v, _) => CustomPaint(painter: _CatKonfeti(v)),
      );
}

class _CatKonfeti extends CustomPainter {
  _CatKonfeti(this.v);

  final double v;

  @override
  void paint(Canvas c, Size s) {
    final r = Random(5);
    const warna = [W.kuning, Color(0xFF5CE1EE), Color(0xFFF472B6), W.hijau];
    for (var i = 0; i < 60; i++) {
      final x = r.nextDouble() * s.width, y = r.nextDouble() * s.height, laju = .5 + r.nextDouble() * .8;
      c.save();
      c.translate(x + sin(v * 6 + i) * 8, y * min(1, v * laju * 1.6) - 10);
      c.rotate(i + v * 6);
      c.drawRect(const Rect.fromLTWH(-4, -4, 8, 8), Paint()..color = warna[i % 4]);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_CatKonfeti o) => o.v != v;
}
