import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../bunyi.dart';
import '../data/kandungan.dart';
import '../data/silang.dart';
import '../multi/bilik.dart';
import '../multi/cabaran.dart';
import '../multi/cibi.dart';
import '../tema.dart';
import '../widgets/cuaca.dart';
import '../widgets/grid_silang.dart';
import '../widgets/gurita.dart';
import '../widgets/haiwan_bab2.dart';
import '../widgets/panel_petunjuk.dart';
import '../widgets/ui.dart';
import 'multi_akhir.dart';

enum _Fasa { kira, silang, bos }

/// Perlawanan 3 minit: silang kata di tempat berbeza dengan cabaran
/// bercampur, 30 saat terakhir semua pemain menyerang bos bersama.
class SkrinMultiMain extends StatefulWidget {
  const SkrinMultiMain({super.key, required this.bilik});

  final Bilik bilik;

  @override
  State<SkrinMultiMain> createState() => _SkrinMultiMainState();
}

class _SkrinMultiMainState extends State<SkrinMultiMain> with TickerProviderStateMixin {
  Bilik get b => widget.bilik;

  late final InfoBilik _info = b.info;
  late final int _benih = _info.benih;
  late final List<Peringkat> _laluan = laluanSilang(_benih);
  late final List<Perkataan> _kataBos = kataBos(_benih);
  late final List<SoalanMulti> _soalan = soalanPetir(_benih);
  late final BosMulti _bos = BosMulti.dari(_benih);
  late final EnjinCabaran _cabaran = EnjinCabaran(_benih);

  _Fasa _fasa = _Fasa.kira;
  bool _tamat = false;
  final _baki = ValueNotifier<int>(saatMain);
  int _kira = saatSedia;
  Timer? _jam;

  // Silang kata semasa.
  int _indeks = -1, _ke = 0;
  late Peringkat _p;
  late Susunan _susunan;
  late LogikSilang _logik;
  late List<String> _papan;
  Set<Sel> _salah = {};
  Set<String> _pecah = {};

  // Bos.
  int _bosKe = 0;
  List<String> _taipBos = [];
  bool _bosSalah = false;
  int _seranganLama = 0;
  bool _bosKena = false;
  String _penyerang = '';
  Map<String, int> _seranganPemain = {};

  // Markah saya.
  int _markah = 0, _perkataan = 0, _serangan = 0, _petunjuk = 0;
  int _mulaKata = 0;

  // Cabaran.
  int _cabaranLagi = 0;
  JenisCabaran? _sepanduk;
  int _kilat = 0;
  Offset _sasaranKilat = Offset.zero;
  String? _hurufKuiz;
  int _soalanKe = 0, _kuizTunggu = 0;
  String _mesejKuiz = '';

  // Maklum balas.
  String _cakap = 'Jom eja!';
  bool _gembira = false;
  Timer? _tenang;
  String _berita = '';
  Map<String, int> _markahLama = {};
  late final AnimationController _gegar = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));

  Cuaca get _cuaca => _fasa == _Fasa.bos ? _bos.cuaca : cuacaBab(_p.bab, _p.tahap);

  @override
  void initState() {
    super.initState();
    _silangBaharu();
    _cabaranLagi = _info.mulaEja + 6000;
    b.addListener(_bilikUbah);
    _jam = Timer.periodic(const Duration(milliseconds: 200), (_) => _detik());
    _detik();
  }

  bool _dimuat = false;

  /// Muat latar dan bos lebih awal supaya tidak lewat muncul di tengah masa.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_dimuat) return;
    _dimuat = true;
    _muatLatar(_bos.cuaca);
    if (_bos == BosMulti.lanun) precacheImage(const AssetImage('assets/images/lanun.png'), context);
    _muatSeterusnya();
  }

  void _muatSeterusnya() {
    final p = _laluan[(_indeks + 1) % _laluan.length];
    _muatLatar(cuacaBab(p.bab, p.tahap));
  }

  void _muatLatar(Cuaca c) {
    final gambar = latarCuaca(c);
    if (gambar != null) precacheImage(AssetImage(gambar), context);
  }

  @override
  void dispose() {
    Bunyi.lepasSuasana(this);
    b.removeListener(_bilikUbah);
    _jam?.cancel();
    _tenang?.cancel();
    _baki.dispose();
    _gegar.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- Masa

  void _detik() {
    if (!mounted || _tamat) return;
    final kini = b.kini;
    if (kini >= _info.tamat) return _habis();
    final baki = ((_info.tamat - kini) / 1000).ceil();
    _baki.value = min(saatMain, baki);
    if (kini < _info.mulaEja) {
      final k = ((_info.mulaEja - kini) / 1000).ceil();
      if (k != _kira) setState(() => _kira = k);
      return;
    }
    if (_fasa == _Fasa.kira) {
      setState(() {
        _fasa = _Fasa.silang;
        _mulaKata = kini;
      });
    }
    if (_fasa == _Fasa.silang && baki <= saatBos) _mulaBos();
    if (kini >= _cabaranLagi) {
      _cabaranLagi = kini + (_fasa == _Fasa.bos ? 6000 : 8000);
      _datangCabaran();
    }
  }

  void _habis() {
    _tamat = true;
    Bunyi.betul();
    // Tutup dialog yang masih terbuka supaya skrin ini yang diganti.
    final laluan = ModalRoute.of(context);
    Navigator.of(context).popUntil((r) => r == laluan);
    pergi(context, SkrinMultiAkhir(bilik: b, benih: _benih), ganti: true);
  }

  // ---------------------------------------------------------------- Silang kata

  void _silangBaharu() {
    Susunan? s;
    do {
      _indeks = (_indeks + 1) % _laluan.length;
      s = susunMulti(_laluan[_indeks]);
    } while (s == null);
    _ke++;
    _p = _laluan[_indeks];
    _susunan = s;
    _logik = LogikSilang(s, [for (final k in _p.kata) k.huruf])..seterusnya();
    _papan = papanHuruf(_p.kata);
    _salah = {};
    _petunjuk = 0;
    _cabaran.kosongkan();
    _hurufKuiz = null;
    Bunyi.suasana(bunyiCuaca(_cuaca), pemilik: this);
  }

  Sel? get _petakSeterusnya {
    final k = _logik.aktif;
    if (k == null) return null;
    for (final s in _logik.selKata(k)) {
      if (!_logik.isian.containsKey(s)) return s;
    }
    return null;
  }

  void _tekanSel(Sel s) {
    if (_fasa != _Fasa.silang) return;
    final j = _cabaran.petak[s];
    setState(() {
      if (j != null) {
        _cabaran.petak.remove(s);
        Bunyi.kesan(j == JenisCabaran.kelawar ? 'kelawar' : 'buka_kunci', isipadu: .5);
      } else {
        _salah = {};
        _logik.tekanSel(s);
      }
    });
  }

  /// Ketukan pada kekunci yang dihalang. Pulangkan true jika sudah diuruskan.
  bool _halangan(String h) {
    final (j, _) = _cabaran.kekunci[h] ?? (null, 0);
    if (j == null) return false;
    if (j == JenisCabaran.petir) {
      setState(() {
        _hurufKuiz = h;
        _mesejKuiz = '';
      });
      return true;
    }
    setState(() {
      if (_cabaran.ketuk(h)) {
        _pecah = {..._pecah, h};
        Bunyi.kesan(switch (j) {
          JenisCabaran.ais => 'ais_pecah',
          JenisCabaran.batu => 'batu_pecah',
          JenisCabaran.monyet => 'monyet',
          _ => 'buka_kunci',
        });
        Timer(const Duration(milliseconds: 700), () {
          if (mounted) setState(() => _pecah = {..._pecah}..remove(h));
        });
      } else {
        Bunyi.kesan(j == JenisCabaran.batu ? 'batu_ketuk' : 'ais_ketuk', isipadu: .7);
      }
    });
    return true;
  }

  void _taip(String h) {
    if (_fasa == _Fasa.kira || _hurufKuiz != null || _halangan(h)) return;
    if (_fasa == _Fasa.bos) return _taipKeBos(h);
    final s = _petakSeterusnya;
    final j = _cabaran.petak[s];
    if (j != null) {
      return _sebut(j == JenisCabaran.kelawar ? 'Halau kelawar di petak itu dahulu!' : 'Lap kabus di petak itu dahulu!');
    }
    setState(() {
      _salah = {};
      _logik.taip(h);
    });
  }

  void _padam() {
    setState(() {
      if (_fasa == _Fasa.bos) {
        if (_taipBos.isNotEmpty) _taipBos.removeLast();
        return;
      }
      _salah = {};
      _logik.padam();
    });
  }

  void _guna() {
    if (_fasa != _Fasa.silang) return;
    setState(() {
      if (_logik.petunjuk()) {
        _petunjuk++;
        _sebut('Petunjuk! Markah kata ini −20.');
      }
    });
  }

  /// 100 markah (−20 setiap petunjuk) + bonus laju 50 yang susut setiap saat.
  int _kiraMarkah() {
    final saat = (b.kini - _mulaKata) ~/ 1000;
    return max(20, markahKata - 20 * _petunjuk) + max(0, bonusLaju - saat);
  }

  void _tambah(int m, {bool bos = false}) {
    _markah += m;
    _perkataan++;
    if (bos) _serangan++;
    _petunjuk = 0;
    _mulaKata = b.kini;
    b.hantarMarkah(markah: _markah, perkataan: _perkataan, serangan: _serangan);
  }

  void _semak() {
    if (_fasa != _Fasa.silang || _hurufKuiz != null) return;
    final k = _logik.aktif;
    if (k == null) return;
    if (!_logik.penuh(k)) return _sebut('Isi semua petak perkataan ini dahulu.');
    final hasil = _logik.semak();
    if (!hasil.betul) {
      Bunyi.salah();
      setState(() => _salah = hasil.salah);
      _sebut('Belum tepat. Cuba lagi!');
      Timer(const Duration(milliseconds: 900), () {
        if (!mounted || !identical(_salah, hasil.salah)) return;
        setState(() {
          _logik.buangSalah(hasil.salah);
          _salah = {};
        });
      });
      return;
    }
    Bunyi.betul();
    final m = _kiraMarkah();
    setState(() {
      _tambah(m);
      // Petak yang sudah siap tidak perlu ditutup lagi.
      _cabaran.petak.removeWhere((s, _) => _logik.isian.containsKey(s));
      if (_logik.semuaSiap) {
        _silangBaharu();
        _muatSeterusnya();
        _sebut('+$m! Selamat datang ke ${_p.namaTahap}!', gembira: true);
      } else {
        _logik.seterusnya();
        _sebut('Betul! +$m', gembira: true);
      }
    });
  }

  void _sebut(String s, {bool gembira = false}) {
    setState(() {
      _cakap = s;
      _gembira = gembira;
    });
    _tenang?.cancel();
    _tenang = Timer(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      final baki = _logik.jawapan.length - _logik.siap.length;
      setState(() {
        _gembira = false;
        _cakap = _fasa == _Fasa.bos ? 'Eja untuk menyerang!' : 'Lagi $baki perkataan';
      });
    });
  }

  // ---------------------------------------------------------------- Cabaran

  void _datangCabaran() {
    if (_hurufKuiz != null) return;
    final bos = _fasa == _Fasa.bos;
    final perlu = bos
        ? _kataBos[_bosKe % _kataBos.length].huruf.toSet()
        : {
            for (var k = 0; k < _p.kata.length; k++)
              if (!_logik.siap.contains(k)) ..._p.kata[k].huruf,
          };
    final kosong = [
      for (final s in _susunan.milik.keys)
        if (!_logik.isian.containsKey(s)) s,
    ];
    final hasil = _cabaran.muncul(_cuaca, [for (final h in _papanKini) if (perlu.contains(h)) h], kosong, bos: bos);
    if (hasil == null) return;
    final (j, h) = hasil;
    setState(() {
      _sepanduk = j;
      if (j == JenisCabaran.petir) {
        _kilat++;
        _sasaranKilat = _letakKekunci(h!);
      }
    });
    if (j == JenisCabaran.petir || j == JenisCabaran.batu) _gegar.forward(from: 0);
    Bunyi.kesan(switch (j) {
      JenisCabaran.petir => 'guruh',
      JenisCabaran.batu => 'lahar',
      JenisCabaran.monyet => 'monyet',
      JenisCabaran.kelawar => 'kelawar',
      _ => 'ais_ketuk',
    }, isipadu: .7);
  }

  /// Pusat kekunci [h] untuk panah kilat: 7 kekunci sebaris, baris akhir di tengah bersama Padam.
  Offset _letakKekunci(String h) {
    final i = max(0, _papan.indexOf(h)), baris = i ~/ 7, akhir = (_papan.length - 1) ~/ 7;
    final baki = _papan.length - akhir * 7;
    final kanan = baris == akhir && baki < 7 ? 545 + (baki * 50 + 78) / 2 - 22 : 695.0;
    return Offset(kanan - (i % 7) * 50, 373 + (baris - akhir / 2) * 49);
  }

  void _jawab(int i) {
    final q = _soalan[_soalanKe % _soalan.length];
    if (b.kini < _kuizTunggu) return;
    if (i == q.betul) {
      setState(() {
        _cabaran.kekunci.remove(_hurufKuiz);
        _hurufKuiz = null;
        _soalanKe++;
      });
      Bunyi.kesan('buka_kunci');
    } else {
      // Tunggu 2 saat supaya tidak boleh meneka laju-laju.
      _kuizTunggu = b.kini + 2000;
      setState(() => _mesejKuiz = 'Belum tepat! ${q.tip}');
      _gegar.forward(from: 0);
    }
  }

  // ---------------------------------------------------------------- Bos

  int get _nyawaBos => max(4, b.kedudukan.length * 3);

  List<String> get _papanKini => _fasa == _Fasa.bos ? papanHuruf([_kataBos[_bosKe % _kataBos.length]]) : _papan;

  void _mulaBos() {
    setState(() {
      _fasa = _Fasa.bos;
      _cabaran.kosongkan();
      _hurufKuiz = null;
      _sepanduk = null;
      _taipBos = [];
      _mulaKata = b.kini;
      _petunjuk = 0;
      _cabaranLagi = b.kini + 5000;
    });
    Bunyi.suasana(bunyiCuaca(_bos.cuaca), pemilik: this);
    Bunyi.kesan('guruh');
    _gegar.forward(from: 0);
  }

  void _taipKeBos(String h) {
    final kata = _kataBos[_bosKe % _kataBos.length].huruf;
    if (_bosSalah || _taipBos.length >= kata.length) return;
    setState(() => _taipBos.add(h));
    if (_taipBos.length < kata.length) return;
    if (_taipBos.join() == kata.join()) {
      final m = _kiraMarkah();
      setState(() {
        _tambah(m, bos: true);
        _bosKe++;
        _taipBos = [];
        _cabaran.kosongkan();
      });
      Bunyi.kesan('syiling');
      _sebut('Tepat! +$m', gembira: true);
    } else {
      Bunyi.kesan('batu_ketuk');
      setState(() => _bosSalah = true);
      Timer(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        setState(() {
          _bosSalah = false;
          // Kekalkan huruf yang betul dari awal.
          var n = 0;
          while (n < kata.length && n < _taipBos.length && _taipBos[n] == kata[n]) {
            n++;
          }
          _taipBos = _taipBos.take(n).toList();
        });
      });
    }
  }

  // ---------------------------------------------------------------- Bilik

  void _bilikUbah() {
    if (!mounted || _tamat) return;
    final k = b.kedudukan;
    for (final r in k) {
      final u = r.pemain.uid;
      final beza = r.markah - (_markahLama[u] ?? 0);
      if (u != b.uid && beza > 0 && _markahLama.containsKey(u)) _berita = '${r.pemain.nama} +$beza';
      if (r.serangan > (_seranganPemain[u] ?? 0)) _penyerang = u;
    }
    _markahLama = {for (final r in k) r.pemain.uid: r.markah};
    _seranganPemain = {for (final r in k) r.pemain.uid: r.serangan};
    final s = b.seranganBos;
    if (s > _seranganLama) {
      _bosKena = true;
      Timer(const Duration(milliseconds: 850), () {
        if (mounted) setState(() => _bosKena = false);
      });
    }
    _seranganLama = s;
    setState(() {});
  }

  Future<void> _tanyaKeluar() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Keluar dari permainan?', style: Fon.rumi(20, w: FontWeight.w800)),
        content: Text('Kawan-kawan kamu masih bermain.', style: Fon.rumi(16)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Terus main', style: Fon.rumi(16))),
          TextButton(
              key: const ValueKey('sah_keluar_multi'),
              onPressed: () => Navigator.pop(c, true),
              child: Text('Keluar', style: Fon.rumi(16, c: W.merah))),
        ],
      ),
    );
    if (ya == true && mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  // ---------------------------------------------------------------- Lukis

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (pop, _) {
        if (!pop) _tanyaKeluar();
      },
      child: Pentas(
        latar: latarCuaca(_cuaca),
        lapisan: KesanCuaca(cuaca: _cuaca, kilat: _kilat),
        child: AnimatedBuilder(
          animation: _gegar,
          builder: (context, anak) {
            final v = _gegar.value, g = _gegar.isAnimating ? (1 - v) * 7 : 0.0;
            return Transform.translate(offset: Offset(sin(v * pi * 9) * g, cos(v * pi * 7) * g * .6), child: anak);
          },
          child: Stack(
            children: [
              if (_fasa == _Fasa.bos) ..._paparBos() else ..._paparSilang(),
              Positioned(
                left: 16,
                top: 12,
                child: Timbul(
                  key: const ValueKey('keluar_multi'),
                  width: 44,
                  height: 44,
                  radius: 12,
                  bayang: 3,
                  padding: EdgeInsets.zero,
                  label: 'Keluar dari permainan',
                  onTap: _tanyaKeluar,
                  child: const Icon(Icons.close_rounded, size: 26, color: W.dakwat),
                ),
              ),
              Positioned(
                left: 68,
                top: 12,
                width: 310,
                height: 44,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Pil(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                      child: Text(
                          !b.bersambung
                              ? 'Menyambung semula… teruskan mengeja!'
                              : _fasa == _Fasa.bos
                                  ? 'Bilik ${b.kod} · Pusingan bos'
                                  : 'Ke-$_ke: ${_p.namaTahap}',
                          style: Fon.rumi(16, w: FontWeight.w800, c: b.bersambung ? W.dakwat : W.merah)),
                    ),
                  ),
                ),
              ),
              Positioned(left: 392, top: 10, child: _pilJam()),
              Positioned(
                left: _fasa == _Fasa.bos ? null : 584,
                right: _fasa == _Fasa.bos ? 16 : null,
                top: 12,
                child: Pil(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, color: W.emas, size: 24),
                      const SizedBox(width: 4),
                      Text('$_markah', key: const ValueKey('markah_saya'), style: Fon.rumi(18, w: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
              Positioned.fill(child: PanahKilat(sasaran: _sasaranKilat, kali: _kilat)),
              if (_hurufKuiz != null) _kuiz(),
              if (_fasa == _Fasa.kira) _kiraDetik(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pilJam() {
    return ValueListenableBuilder<int>(
      valueListenable: _baki,
      builder: (context, s, _) => Semantics(
        label: 'Baki masa ${formatMasa(s)}',
        child: Container(
          key: const ValueKey('jam_multi'),
          width: 176,
          height: 48,
          decoration: kotak(warna: s <= saatBos ? W.merah : W.oren, radius: 99, bayang: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.timer_rounded, color: Colors.white, size: 28),
              const SizedBox(width: 6),
              Text(formatMasa(s), style: Fon.rumi(28, w: FontWeight.w800, c: Colors.white, h: 1.1)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kiraDetik() {
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0x991B2440),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Sedia! Destinasi pertama: ${_p.namaTahap}', style: Fon.rumi(28, w: FontWeight.w800, c: Colors.white)),
            TweenAnimationBuilder<double>(
              key: ValueKey(_kira),
              tween: Tween(begin: 1.6, end: 1),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              builder: (context, s, c) => Transform.scale(scale: s, child: c),
              child: Text('$_kira', style: Fon.rumi(150, w: FontWeight.w800, c: W.kuning, h: 1.1)),
            ),
            Text('Eja seberapa banyak perkataan dalam 3 minit!', style: Fon.rumi(20, c: Colors.white)),
          ],
        ),
      ),
    );
  }

  List<Widget> _paparSilang() {
    final aktif = _logik.aktif;
    return [
      Positioned(
        left: 16,
        top: 70,
        width: 340,
        height: 454,
        child: Container(
          decoration: kotak(warna: W.krimPutih, radius: 20, bayang: 4),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 13),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: GridSilang(
                    susunan: _susunan,
                    isian: _logik.isian,
                    siap: _logik.siap,
                    aktif: aktif,
                    salah: _salah,
                    lebarMaks: 308,
                    tinggiMaks: 278,
                    saizMaks: 46,
                    tutup: _cabaran.petak.keys.toSet(),
                    gayaPetak: {
                      for (final e in _cabaran.petak.entries)
                        e.key: e.value == JenisCabaran.kelawar ? GayaTutup.kelawar : GayaTutup.kabus,
                    },
                    onTapSel: _tekanSel,
                  ),
                ),
              ),
              Row(
                children: [
                  WatakCibi(watak: b.saya?.watak ?? 0, lebar: 68, lambai: _gembira, lompat: _gembira),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(_cakap,
                        key: const ValueKey('cakap_multi'),
                        maxLines: 2,
                        style: Fon.rumi(16, c: _gembira ? W.hijau : W.dakwat, h: 1.25)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: kotak(warna: W.kuningPucat, radius: 12, sempadan: 2),
                child: Row(
                  children: [
                    Text('Ejaan kamu:', style: Fon.rumi(15)),
                    const Spacer(),
                    if (aktif != null)
                      Text(_logik.ejaan(aktif).isEmpty ? '…' : _logik.ejaan(aktif),
                          textDirection: TextDirection.rtl, style: Fon.jawi(25, h: 1.4, skala: false)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      Positioned(
        left: 370,
        top: 66,
        width: 350,
        height: 170,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 350,
            child: PanelPetunjuk(
              susunan: _susunan,
              kata: _p.kata,
              siap: _logik.siap,
              aktif: aktif,
              padat: true,
              onPilih: (k) => setState(() {
                _salah = {};
                _logik.pilihKata(k);
              }),
            ),
          ),
        ),
      ),
      Positioned(left: 370, top: 239, width: 350, height: 36, child: _jalur()),
      Positioned(
        left: 370,
        top: 281,
        width: 350,
        height: 184,
        child: FittedBox(fit: BoxFit.scaleDown, child: _papanHuruf(44, 350)),
      ),
      Positioned(
        left: 370,
        top: 470,
        width: 350,
        height: 52,
        child: Row(
          children: [
            Timbul(
              key: const ValueKey('petunjuk_multi'),
              width: 124,
              height: 52,
              radius: 16,
              padding: EdgeInsets.zero,
              onTap: _guna,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lightbulb_rounded, color: W.emas, size: 22),
                  const SizedBox(width: 4),
                  Text('Petunjuk', style: Fon.rumi(16)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Timbul(
                key: const ValueKey('semak_multi'),
                height: 52,
                radius: 16,
                warna: W.kuning,
                onTap: _semak,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_rounded, color: W.hijau, size: 26),
                    const SizedBox(width: 6),
                    Text('Semak', style: Fon.rumi(22, w: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      Positioned(left: 734, top: 12, width: 210, height: 512, child: PanelMarkah(bilik: b, berita: _berita)),
    ];
  }

  Widget _papanHuruf(double saiz, double lebar) {
    final petir = {
      for (final e in _cabaran.kekunci.entries)
        if (e.value.$1 == JenisCabaran.petir) e.key,
    };
    return PapanHuruf(
      huruf: _papanKini,
      onHuruf: _taip,
      onPadam: _padam,
      saiz: saiz,
      lebar: lebar,
      beku: {
        for (final e in _cabaran.kekunci.entries)
          if (!petir.contains(e.key)) e.key: e.value.$2,
      },
      gayaKekunci: {for (final e in _cabaran.kekunci.entries) e.key: e.value.$1.gaya},
      pecah: _pecah,
      disambar: petir,
    );
  }

  /// Jalur arahan bagi cabaran terbaru yang belum selesai.
  Widget _jalur() {
    final aktif = {for (final e in _cabaran.kekunci.values) e.$1, ..._cabaran.petak.values};
    final j = aktif.contains(_sepanduk) ? _sepanduk : (aktif.isEmpty ? null : aktif.first);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: kotak(warna: j?.warna ?? W.hijau, radius: 12, sempadan: 2.5),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: j == null ? Alignment.center : Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(j?.ikon ?? Icons.explore_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 6),
            Text(j?.tajuk ?? 'Teruskan mengeja!', style: Fon.rumi(15, w: FontWeight.w800, c: Colors.white)),
            if (j != null) ...[
              const SizedBox(width: 8),
              Text(j.arahan, style: Fon.rumi(13, w: FontWeight.w600, c: Colors.white)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _kuiz() {
    final q = _soalan[_soalanKe % _soalan.length];
    return PopUp(
      lebar: 580,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt_rounded, size: 34, color: W.emas),
              const SizedBox(width: 6),
              Text('KUIZ PETIR!', style: Fon.rumi(26, w: FontWeight.w800, c: W.ungu)),
              const Spacer(),
              ValueListenableBuilder<int>(
                valueListenable: _baki,
                builder: (context, s, _) => Pil(
                    warna: W.oren, child: Text(formatMasa(s), style: Fon.rumi(18, w: FontWeight.w800, c: Colors.white))),
              ),
              const SizedBox(width: 10),
              IconButton(
                tooltip: 'Jawab kemudian',
                onPressed: () => setState(() => _hurufKuiz = null),
                icon: const Icon(Icons.close_rounded, color: W.dakwat, size: 28),
              ),
            ],
          ),
          Text.rich(
            TextSpan(children: [
              const TextSpan(text: 'Huruf '),
              TextSpan(text: _hurufKuiz, style: Fon.jawi(20, c: W.oren, skala: false)),
              const TextSpan(text: ' disambar petir. Pilih ejaan yang betul.'),
            ]),
            style: Fon.rumi(15, c: W.kelabu),
          ),
          const SizedBox(height: 4),
          Text(q.soalan, textAlign: TextAlign.center, style: Fon.rumi(24, w: FontWeight.w800, h: 1.25)),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < q.pilihan.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: Timbul(
                    key: ValueKey('kuiz_multi_$i'),
                    height: 92,
                    radius: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    onTap: () => _jawab(i),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(q.pilihan[i],
                          textDirection: TextDirection.rtl, style: Fon.jawi(34, h: 1.5, skala: false)),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(_mesejKuiz.isEmpty ? 'Masa tetap berjalan. Kawan lain terus mengeja!' : _mesejKuiz,
              textAlign: TextAlign.center, style: Fon.rumi(15, c: _mesejKuiz.isEmpty ? W.kelabu : W.merah)),
        ],
      ),
    );
  }

  List<Widget> _paparBos() {
    final kata = _kataBos[_bosKe % _kataBos.length];
    final penuh = _nyawaBos;
    final baki = max(0, penuh - b.seranganBos);
    final tewas = baki == 0;
    // Saya di depan, ditemani kawan yang berkedudukan tinggi.
    final kawan = [for (final r in b.kedudukan) if (r.pemain.uid != b.uid) r.pemain].take(4).toList();
    final barisan = [...kawan.reversed, if (b.saya != null) b.saya!];
    const letak = [Offset(20, 268), Offset(92, 250), Offset(176, 274), Offset(256, 250), Offset(340, 270)];
    final mula = letak.length - barisan.length;
    final jarak = 120.0 * mula / 2;
    return [
      const Positioned(left: 0, top: 236, child: CustomPaint(size: Size(480, 130), painter: _CatTebing())),
      Positioned(
        left: 250,
        top: 70,
        width: 460,
        child: Container(
          decoration: kotak(warna: W.krimPutih, radius: 20, bayang: 4),
          padding: const EdgeInsets.fromLTRB(14, 3, 14, 10),
          child: Column(
            children: [
              Row(
                children: [
                  Text(_bos.nama, style: Fon.rumi(17, w: FontWeight.w800)),
                  const Spacer(),
                  Text(tewas ? 'Bos tewas! Teruskan mengeja' : 'Semua pemain serang bersama',
                      style: Fon.rumi(14, c: tewas ? W.hijau : W.kelabu)),
                ],
              ),
              Container(
                height: 18,
                decoration: kotak(warna: const Color(0xFFF1EEE4), radius: 99),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.centerLeft,
                child: AnimatedFractionallySizedBox(
                  duration: const Duration(milliseconds: 400),
                  widthFactor: baki / penuh,
                  heightFactor: 1,
                  child: const ColoredBox(color: Color(0xFFEF4444)),
                ),
              ),
            ],
          ),
        ),
      ),
      Positioned(right: 0, top: 124, width: 250, height: 266, child: _lukisBos(tewas)),
      for (var i = 0; i < barisan.length; i++) ...[
        Positioned(
          left: letak[i + mula].dx - jarak + 5,
          top: letak[i + mula].dy - 133,
          child: WatakCibi(
            watak: barisan[i].watak,
            lebar: 116,
            lambai: _bosKena && _penyerang == barisan[i].uid,
            lompat: _bosKena && _penyerang == barisan[i].uid,
          ),
        ),
        Positioned(
          left: letak[i + mula].dx - jarak - 12,
          top: letak[i + mula].dy + 18,
          width: 150,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                  color: barisan[i].uid == b.uid ? W.oren : const Color(0xE01B2440),
                  borderRadius: BorderRadius.circular(99)),
              child: Text(barisan[i].nama, style: Fon.rumi(13, c: Colors.white, h: 1.5)),
            ),
          ),
        ),
      ],
      if (_bosKena) const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _CatSerangan()))),
      Positioned(
        left: 470,
        top: 146,
        width: 260,
        child: Text(_cakap,
            key: const ValueKey('cakap_multi'),
            textAlign: TextAlign.center,
            style: Fon.rumi(_gembira ? 28 : 18, w: FontWeight.w800, c: _gembira ? const Color(0xFFFFE14D) : Colors.white)
                .copyWith(shadows: const [Shadow(color: W.dakwat, blurRadius: 6), Shadow(color: W.dakwat, blurRadius: 3)])),
      ),
      Positioned(
        left: 200,
        top: 324,
        width: 500,
        height: 72,
        child: Container(
          decoration: kotak(warna: W.krimPutih, radius: 20, bayang: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Eja untuk menyerang', style: Fon.rumi(13, c: W.kelabu, h: 1.1)),
                  Text(kata.rumi, key: const ValueKey('kata_bos'), style: Fon.rumi(24, w: FontWeight.w800, h: 1.15)),
                ],
              ),
              const Spacer(),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Row(
                  children: [
                    for (var i = 0; i < kata.huruf.length; i++)
                      Container(
                        width: 43,
                        height: 43,
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        alignment: Alignment.center,
                        decoration: kotak(
                          warna: _bosSalah
                              ? const Color(0xFFFFD4D4)
                              : i < _taipBos.length
                                  ? W.hijauMuda
                                  : i == _taipBos.length
                                      ? W.kuning
                                      : const Color(0xFFF3F8FF),
                          radius: 8,
                          sempadan: 2.5,
                          garis: i == _taipBos.length ? W.oren : W.dakwat,
                        ),
                        child: Text(i < _taipBos.length ? _taipBos[i] : '', style: Fon.jawi(23, h: 1.2, skala: false)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      Positioned(left: 105, top: 410, width: 750, child: _papanHuruf(54, 750)),
    ];
  }

  Widget _lukisBos(bool tewas) {
    return switch (_bos) {
      BosMulti.gurita => WatakGurita(
          saiz: 250,
          keadaan: tewas ? KeadaanGurita.tewas : (_bosKena ? KeadaanGurita.kena : KeadaanGurita.rehat)),
      BosMulti.kelawar => WatakRajaKelawar(
          saiz: 250,
          keadaan: tewas ? KeadaanKelawar.tewas : (_bosKena ? KeadaanKelawar.kena : KeadaanKelawar.rehat)),
      BosMulti.lanun => AnimatedRotation(
          duration: const Duration(milliseconds: 500),
          alignment: Alignment.bottomCenter,
          turns: tewas ? .22 : (_bosKena ? .03 : 0),
          child: Transform.flip(flipX: true, child: Image.asset('assets/images/lanun.png')),
        ),
    };
  }
}

/// Papan markah langsung: 5 teratas, dan kedudukan sendiri jika di bawahnya.
class PanelMarkah extends StatelessWidget {
  const PanelMarkah({super.key, required this.bilik, this.berita = ''});

  final Bilik bilik;
  final String berita;

  static const _tinggi = 62.0;

  @override
  Widget build(BuildContext context) {
    final k = bilik.kedudukan;
    final saya = k.indexWhere((r) => r.pemain.uid == bilik.uid);
    final papar = [for (var i = 0; i < min(5, k.length); i++) i, if (saya >= 5) saya];
    return Container(
      decoration: kotak(warna: W.krimPutih, radius: 20, bayang: 4),
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.leaderboard_rounded, size: 22, color: W.dakwat),
              const SizedBox(width: 6),
              Text('Papan Markah', style: Fon.rumi(18, w: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Stack(
              children: [
                for (var n = 0; n < papar.length; n++)
                  AnimatedPositioned(
                    key: ValueKey('markah_${k[papar[n]].pemain.uid}'),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    left: 0,
                    right: 0,
                    top: n * (_tinggi + 6) + (papar[n] >= 5 ? 8 : 0),
                    height: _tinggi,
                    child: _baris(papar[n] + 1, k[papar[n]]),
                  ),
              ],
            ),
          ),
          Text(berita, maxLines: 1, overflow: TextOverflow.ellipsis, style: Fon.rumi(15, c: W.hijau)),
        ],
      ),
    );
  }

  Widget _baris(int no, BarisMarkah r) {
    final aku = r.pemain.uid == bilik.uid;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration:
          BoxDecoration(color: aku ? W.kuning : const Color(0xFFF1EEE4), borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          SizedBox(
              width: 21,
              child: FittedBox(fit: BoxFit.scaleDown, child: Text('$no', style: Fon.rumi(18, w: FontWeight.w800)))),
          const SizedBox(width: 3),
          MukaCibi(watak: r.pemain.watak, saiz: 40),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.pemain.nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: Fon.rumi(14.5, h: 1.15)),
                Text(r.pemain.putus ? 'terputus' : '${r.perkataan} kata',
                    maxLines: 1, style: Fon.rumi(12, c: aku ? W.dakwat : W.kelabu, h: 1.15)),
              ],
            ),
          ),
          Text('${r.markah}', style: Fon.rumi(17, w: FontWeight.w800)),
        ],
      ),
    );
  }
}

/// Tebing batu tempat pemain berdiri semasa lawan bos.
class _CatTebing extends CustomPainter {
  const _CatTebing();

  @override
  void paint(Canvas c, Size s) {
    Path rupa(List<double> n) => Path()..addPolygon([for (var i = 0; i < n.length; i += 2) Offset(n[i], n[i + 1])], true);
    final badan = rupa([-200, 22, 60, 12, 190, 18, 330, 10, 452, 20, 474, 40, 440, 72, 396, 84, 352, 112, 230, 130, -200, 130]);
    c.drawPath(badan, Paint()..color = const Color(0xFF4A4660));
    c.drawPath(rupa([-200, 22, 60, 12, 190, 18, 330, 10, 452, 20, 474, 40, 400, 58, 250, 62, 110, 56, -200, 64]),
        Paint()..color = const Color(0xFF7C7896));
    c.drawPath(
        badan,
        Paint()
          ..color = const Color(0xFF1B2440)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(_CatTebing o) => false;
}

/// Kilat dari pemain ke bos bila ada yang mengeja dengan betul.
class _CatSerangan extends CustomPainter {
  const _CatSerangan();

  @override
  void paint(Canvas c, Size s) {
    final p = Path()
      ..addPolygon(const [
        Offset(458, 236), Offset(548, 208), Offset(560, 234), Offset(650, 204), Offset(660, 230), Offset(748, 214), //
      ], false);
    for (final (w, t) in const [(W.dakwat, 17.0), (Color(0xFFFFE14D), 11.0), (Colors.white, 4.0)]) {
      c.drawPath(
          p,
          Paint()
            ..color = w
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = t);
    }
    final bintang = Path()
      ..addPolygon([
        for (var i = 0; i < 16; i++)
          Offset(762 + cos(i * pi / 8) * (i.isOdd ? 20 : 42), 212 + sin(i * pi / 8) * (i.isOdd ? 20 : 42)),
      ], true);
    c.drawPath(bintang, Paint()..color = const Color(0xFFFFB020));
    c.drawPath(
        bintang,
        Paint()
          ..color = W.dakwat
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(_CatSerangan o) => false;
}
