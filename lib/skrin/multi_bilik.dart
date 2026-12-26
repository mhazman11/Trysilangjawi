import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../bunyi.dart';
import '../keadaan.dart';
import '../multi/bilik.dart';
import '../multi/cibi.dart';
import '../multi/padang.dart';
import '../multi/pelantar.dart';
import '../tema.dart';
import '../widgets/ui.dart';
import 'multi_lobi.dart';

/// Multiplayer: tulis nama, pilih watak, kemudian buat atau sertai bilik.
class SkrinMultiBilik extends StatefulWidget {
  const SkrinMultiBilik({super.key, this.pelantar});

  /// Null = Firebase sebenar. Diganti dalam ujian dan demo.
  final Pelantar? pelantar;

  @override
  State<SkrinMultiBilik> createState() => _SkrinMultiBilikState();
}

class _SkrinMultiBilikState extends State<SkrinMultiBilik> {
  late final TextEditingController _nama;
  final _kod = TextEditingController();
  final _fokusKod = FocusNode();
  int _watak = 5;
  bool _sibuk = false;
  String? _ralat;

  @override
  void initState() {
    super.initState();
    final k = KemajuanScope.baca(context);
    final n = k.nama.trim();
    _nama = TextEditingController(text: n.characters.take(hadNama).toString());
    _watak = k.avatar == 0 ? 1 : 5;
    _nama.addListener(_segar);
    _kod.addListener(_segar);
    _fokusKod.addListener(_segar);
    _muat();
  }

  void _segar() => setState(() {});

  Future<void> _muat() async {
    final sp = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _watak = (sp.getInt('multi_watak') ?? _watak).clamp(0, Cibi.senarai.length - 1);
      if (_nama.text.isEmpty) _nama.text = sp.getString('multi_nama') ?? '';
    });
  }

  @override
  void dispose() {
    _nama.dispose();
    _kod.dispose();
    _fokusKod.dispose();
    super.dispose();
  }

  Future<void> _masuk({required bool buat}) async {
    if (_sibuk) return;
    FocusScope.of(context).unfocus();
    Bunyi.segerak();
    final nama = _nama.text.trim();
    if (nama.isEmpty) return setState(() => _ralat = 'Tulis nama kamu dahulu ya!');
    if (!buat && _kod.text.length != 4) return setState(() => _ralat = 'Masukkan 4 angka kod bilik.');
    setState(() {
      _sibuk = true;
      _ralat = null;
    });
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setInt('multi_watak', _watak);
      await sp.setString('multi_nama', nama);
      final p = widget.pelantar ?? PelantarRtdb();
      final b = buat
          ? await Bilik.buat(p, nama: nama, watak: _watak)
          : await Bilik.sertai(p, _kod.text, nama: nama, watak: _watak);
      if (!mounted) return b.dispose();
      await pergi(context, SkrinMultiLobi(bilik: b));
    } on RalatBilik catch (e) {
      _ralat = e.mesej;
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Pentas(
      lapisan: const LatarPadang(),
      child: Stack(
        children: [
          const Positioned(top: 14, left: 16, child: ButangKembali()),
          Positioned(
            top: 6,
            left: 0,
            right: 0,
            child: IgnorePointer(
                child: Text('Multiplayer', textAlign: TextAlign.center, style: Fon.rumi(30, w: FontWeight.w800))),
          ),
          Positioned(left: 16, top: 70, width: 626, height: 454, child: _kadWatak()),
          Positioned(left: 658, top: 70, width: 286, height: 180, child: _kadBuat()),
          Positioned(left: 658, top: 266, width: 286, height: 258, child: _kadSertai()),
          if (_ralat != null)
            Positioned(
              top: 16,
              right: 16,
              child: Pil(
                key: const ValueKey('ralat_multi'),
                warna: W.merah,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Text(_ralat!, style: Fon.rumi(15, c: Colors.white)),
              ),
            ),
          if (_sibuk)
            Positioned.fill(
              child: ColoredBox(
                color: const Color(0x591D2B3A),
                child: Center(
                  child: Pil(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 4, color: W.oren)),
                        const SizedBox(width: 12),
                        Text('Menyambung…', style: Fon.rumi(19, w: FontWeight.w800)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _kadWatak() {
    return Container(
      decoration: kotak(warna: W.krimPutih, radius: 20, bayang: 4),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Nama kamu', style: Fon.rumi(18)),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: TextField(
                    key: const ValueKey('medan_nama_multi'),
                    controller: _nama,
                    maxLength: hadNama,
                    textCapitalization: TextCapitalization.words,
                    style: Fon.rumi(20, h: 1.2),
                    decoration: InputDecoration(
                      counterText: '',
                      suffixText: '${_nama.text.characters.length} / $hadNama',
                      suffixStyle: Fon.rumi(14, c: W.kelabu),
                      filled: true,
                      fillColor: const Color(0xFFF3F8FF),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: W.dakwat, width: 3)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: W.oren, width: 3)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Pilih watak', style: Fon.rumi(18)),
          const SizedBox(height: 4),
          for (var r = 0; r < 2; r++) ...[
            if (r > 0) const SizedBox(height: 9),
            Expanded(
              child: Row(
                children: [
                  for (var i = r * 5; i < r * 5 + 5; i++) ...[
                    if (i % 5 > 0) const SizedBox(width: 9),
                    Expanded(child: _kotakWatak(i)),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _kotakWatak(int i) {
    final w = Cibi.dari(i);
    final pilih = i == _watak;
    return Semantics(
      button: true,
      selected: pilih,
      label: 'Pilih watak ${w.nama}',
      child: GestureDetector(
        key: ValueKey('watak_multi_$i'),
        onTap: () => setState(() => _watak = i),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: w.latar, borderRadius: BorderRadius.circular(14)),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: pilih ? W.oren : W.dakwat, width: pilih ? 5 : 2.5),
          ),
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Positioned(top: 4, child: WatakCibi(watak: i, lebar: 106, jalan: !pilih, lambai: pilih)),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  color: const Color(0xCC1B2440),
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(w.nama, textAlign: TextAlign.center, style: Fon.rumi(14.5, c: Colors.white, h: 1.3)),
                ),
              ),
              if (pilih)
                const Positioned(
                  right: 7,
                  top: 7,
                  child: CircleAvatar(
                      radius: 11, backgroundColor: W.kuning, child: Icon(Icons.check_rounded, size: 18, color: W.dakwat)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kad(String tajuk, String isi, List<Widget> anak) => Container(
        decoration: kotak(warna: W.krimPutih, radius: 20, bayang: 4),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (s, gaya) in [
              (tajuk, Fon.rumi(21, w: FontWeight.w800, h: 1.2)),
              (isi, Fon.rumi(14.5, c: W.kelabu, h: 1.25)),
            ])
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(s, style: gaya)),
            const Spacer(),
            ...anak,
          ],
        ),
      );

  Widget _butang(String k, String teks, IconData ikon, Color warna, VoidCallback onTap) => Timbul(
        key: ValueKey(k),
        height: 54,
        radius: 16,
        warna: warna,
        onTap: onTap,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 27, color: W.dakwat),
            const SizedBox(width: 8),
            Text(teks, style: Fon.rumi(21, w: FontWeight.w800)),
          ],
        ),
      );

  Widget _kadBuat() => _kad('Buat bilik baharu', 'Kamu jadi ketua bilik.\nKongsi kod kepada kawan.', [
        _butang('butang_buat_bilik', 'Buat Bilik', Icons.add_circle_rounded, W.kuning, () => _masuk(buat: true)),
      ]);

  Widget _kadSertai() => _kad('Sertai bilik kawan', 'Masukkan 4 angka kod bilik.', [
        SizedBox(
          height: 64,
          child: Stack(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 4; i++)
                    Container(
                      width: 54,
                      height: 64,
                      margin: const EdgeInsets.symmetric(horizontal: 4.5),
                      alignment: Alignment.center,
                      decoration: kotak(
                        warna: i < _kod.text.length ? const Color(0xFFF3F8FF) : W.kuningPucat,
                        radius: 12,
                        garis: _fokusKod.hasFocus && i == _kod.text.length.clamp(0, 3) ? W.oren : W.dakwat,
                      ),
                      child: Text(i < _kod.text.length ? _kod.text[i] : '',
                          style: Fon.rumi(32, w: FontWeight.w800, h: 1.1)),
                    ),
                ],
              ),
              // Medan sebenar tidak kelihatan; kotak di atas memaparkan isinya.
              Positioned.fill(
                child: Opacity(
                  opacity: 0,
                  child: TextField(
                    key: const ValueKey('medan_kod'),
                    controller: _kod,
                    focusNode: _fokusKod,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(4)],
                    showCursor: false,
                    enableInteractiveSelection: false,
                    expands: true,
                    maxLines: null,
                    onSubmitted: (_) => _masuk(buat: false),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        _butang('butang_sertai_bilik', 'Sertai Bilik', Icons.login_rounded, const Color(0xFF5BE8B0),
            () => _masuk(buat: false)),
      ]);
}
