import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../bunyi.dart';
import '../data/gambar_kata.dart';
import '../data/kandungan.dart';
import '../tema.dart';
import 'ui.dart';

/// Eja satu perkataan Jawi: seret huruf ke dalam kotak (kanan ke kiri).
///
/// Bila semua kotak penuh, jawapan disemak sendiri. Maklum balas ialah bunyi
/// sahaja: betul → huruf bercantum menjadi satu perkataan; salah → huruf yang
/// tersilap kembali ke bawah. Huruf juga boleh diketik.
///
/// Beri `key` yang berbeza bagi setiap perkataan supaya keadaan bermula semula.
class EjaSeret extends StatefulWidget {
  const EjaSeret({super.key, required this.kata, this.onSeterusnya, this.rawak});

  final Perkataan kata;
  final VoidCallback? onSeterusnya;

  /// Untuk susunan huruf yang tetap dalam ujian.
  final Random? rawak;

  @override
  State<EjaSeret> createState() => _EjaSeretState();
}

class _EjaSeretState extends State<EjaSeret> {
  static const _umpan = ['ا', 'ب', 'ت', 'د', 'ر', 'س', 'ک', 'ل', 'م', 'ن', 'و', 'ه', 'ي', 'ڤ', 'ج', 'ڠ'];

  late final List<String> _jawapan = widget.kata.huruf;
  late final List<String> _huruf = _sediaHuruf();

  /// Indeks [_huruf] dalam setiap kotak; null = kosong. Kotak 0 paling kanan.
  late final List<int?> _kotak = List.filled(_jawapan.length, null);
  bool _siap = false;
  Timer? _pulang;

  List<String> _sediaHuruf() {
    final r = widget.rawak ?? Random();
    // Dua huruf umpan yang tiada dalam perkataan.
    final umpan = [
      for (final h in _umpan)
        if (!_jawapan.contains(h)) h,
    ]..shuffle(r);
    return [..._jawapan, ...umpan.take(2)]..shuffle(r);
  }

  @override
  void dispose() {
    _pulang?.cancel();
    super.dispose();
  }

  bool get _terkunci => _siap || _pulang != null;

  void _letak(int h, int kotak) {
    if (_terkunci) return;
    setState(() {
      // Huruf dari kotak lain: tukar tempat dengan isi kotak sasaran.
      final asal = _kotak.indexOf(h);
      if (asal >= 0) _kotak[asal] = _kotak[kotak];
      _kotak[kotak] = h;
    });
    _semak();
  }

  void _letakKosongPertama(int h) {
    final i = _kotak.indexOf(null);
    if (i >= 0) _letak(h, i);
  }

  void _buang(int h) {
    final i = _kotak.indexOf(h);
    if (_terkunci || i < 0) return;
    setState(() => _kotak[i] = null);
  }

  void _semak() {
    if (_kotak.contains(null)) return;
    final silap = [
      for (var i = 0; i < _kotak.length; i++)
        if (_huruf[_kotak[i]!] != _jawapan[i]) i,
    ];
    if (silap.isEmpty) {
      Bunyi.betul();
      setState(() => _siap = true);
      return;
    }
    Bunyi.salah();
    _pulang = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        _pulang = null;
        for (final i in silap) {
          _kotak[i] = null;
        }
      });
    });
  }

  /// Huruf yang sudah diletak, bercantum; kotak kosong memutuskan sambungan.
  String get _cantuman => [for (final h in _kotak) h == null ? ' ' : _huruf[h]].join().trim();

  @override
  Widget build(BuildContext context) {
    final k = widget.kata;
    return Column(
      children: [
        Expanded(child: Center(child: _Gambar(kata: k))),
        SizedBox(
          height: 48,
          child: Text(_siap ? '' : _cantuman,
              key: const ValueKey('cantuman_eja'),
              textDirection: TextDirection.rtl,
              style: Fon.jawi(28, c: W.oren, h: 1.5, skala: false)),
        ),
        SizedBox(
          height: 92,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 420),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
            child: _siap ? _perkataanCantum() : _barisKotak(),
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 122,
          child: Center(
            child: _siap
                ? (widget.onSeterusnya == null
                    ? null
                    : Timbul(
                        key: const ValueKey('eja_seterusnya'),
                        width: 210,
                        height: 58,
                        radius: 18,
                        bayang: 5,
                        warna: W.kuning,
                        onTap: widget.onSeterusnya,
                        child: Text('Seterusnya', style: Fon.rumi(24, w: FontWeight.w800)),
                      ))
                : _dulang(),
          ),
        ),
      ],
    );
  }

  Widget _perkataanCantum() => Container(
        key: const ValueKey('perkataan_cantum'),
        padding: const EdgeInsets.symmetric(horizontal: 34),
        decoration: kotak(warna: W.kuningPucat, radius: 18, sempadan: 4, bayang: 5),
        child: Center(
          widthFactor: 1,
          child: Text(widget.kata.jawi,
              textDirection: TextDirection.rtl, style: Fon.jawi(44, h: 1.5, skala: false)),
        ),
      );

  Widget _barisKotak() => FittedBox(
        key: const ValueKey('baris_kotak'),
        fit: BoxFit.scaleDown,
        child: Row(
          textDirection: TextDirection.rtl,
          children: [
            for (var i = 0; i < _kotak.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: DragTarget<int>(
                  key: ValueKey('kotak_eja_$i'),
                  onWillAcceptWithDetails: (_) => !_terkunci,
                  onAcceptWithDetails: (d) => _letak(d.data, i),
                  builder: (context, calon, _) {
                    final h = _kotak[i];
                    return Container(
                      width: 68,
                      height: 80,
                      alignment: Alignment.center,
                      decoration: kotak(
                        warna: calon.isNotEmpty ? W.kuningMuda : W.krimPutih,
                        radius: 14,
                        garis: calon.isNotEmpty ? W.oren : W.kelabu,
                      ),
                      child: h == null
                          ? null
                          : _Huruf(
                              huruf: _huruf[h],
                              id: h,
                              boleh: !_terkunci,
                              onKetik: () => _buang(h),
                              onLepasLuar: () => _buang(h),
                            ),
                    );
                  },
                ),
              ),
          ],
        ),
      );

  Widget _dulang() => FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Wrap(
            textDirection: TextDirection.rtl,
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var h = 0; h < _huruf.length; h++)
                // Tempat huruf kekal walaupun sudah diambil, supaya yang lain tidak beralih.
                _kotak.contains(h)
                    ? const SizedBox(width: _Huruf.lebar, height: _Huruf.tinggi)
                    : _Huruf(
                        key: ValueKey('huruf_eja_$h'),
                        huruf: _huruf[h],
                        id: h,
                        boleh: !_terkunci,
                        onKetik: () => _letakKosongPertama(h),
                      ),
            ],
          ),
        ),
      );
}

/// Gambar besar dengan ejaan Rumi; ayat petunjuk jika tiada gambar.
class _Gambar extends StatelessWidget {
  const _Gambar({required this.kata});

  final Perkataan kata;

  @override
  Widget build(BuildContext context) {
    final g = gambarKata(kata.rumi);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (g != null)
            Semantics(
              label: 'Gambar ${kata.rumi}',
              child: ExcludeSemantics(
                child: Text(g, key: const ValueKey('gambar_eja'), style: const TextStyle(fontSize: 92, height: 1.15)),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Text(kata.ayat, textAlign: TextAlign.center, style: Fon.rumi(20, w: FontWeight.w600, h: 1.3)),
            ),
          Text(kata.rumi, style: Fon.rumi(28, w: FontWeight.w800, h: 1.2)),
        ],
      ),
    );
  }
}

/// Satu kepingan huruf yang boleh diseret atau diketik.
class _Huruf extends StatelessWidget {
  const _Huruf({
    super.key,
    required this.huruf,
    required this.id,
    required this.boleh,
    required this.onKetik,
    this.onLepasLuar,
  });

  static const double lebar = 58, tinggi = 56;

  final String huruf;
  final int id;
  final bool boleh;
  final VoidCallback onKetik;

  /// Dipanggil bila huruf dilepaskan di luar mana-mana kotak.
  final VoidCallback? onLepasLuar;

  @override
  Widget build(BuildContext context) {
    // Pentas diskalakan oleh FittedBox tetapi bayang seretan dilukis pada
    // lapisan atas tanpa skala, jadi skala sebenar perlu dikira semula.
    double skala() => (context.findRenderObject()! as RenderBox).getTransformTo(null).getMaxScaleOnAxis();
    return Draggable<int>(
      data: id,
      maxSimultaneousDrags: boleh ? 1 : 0,
      dragAnchorStrategy: (d, c, titik) => (c.findRenderObject()! as RenderBox).globalToLocal(titik) * skala(),
      onDraggableCanceled: (a, b) => onLepasLuar?.call(),
      feedback: Builder(builder: (_) {
        final s = skala();
        return SizedBox(
          width: lebar * s,
          height: tinggi * s,
          child: FittedBox(child: Material(type: MaterialType.transparency, child: _rupa(angkat: true))),
        );
      }),
      childWhenDragging: Opacity(opacity: 0.25, child: _rupa()),
      child: Semantics(
        button: true,
        label: 'Huruf $huruf',
        excludeSemantics: true,
        child: GestureDetector(onTap: boleh ? onKetik : null, child: _rupa()),
      ),
    );
  }

  Widget _rupa({bool angkat = false}) => Container(
        width: lebar,
        height: tinggi,
        alignment: Alignment.center,
        decoration: kotak(warna: angkat ? W.kuningMuda : W.kuning, radius: 12, sempadan: 2.5, bayang: angkat ? 5 : 3),
        child: Text(huruf, style: Fon.jawi(28, h: 1.3, skala: false)),
      );
}
