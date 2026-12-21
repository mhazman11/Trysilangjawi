import 'package:flutter/material.dart';

import '../data/gambar_kata.dart';
import '../data/kandungan.dart';
import '../tema.dart';
import '../widgets/eja_seret.dart';
import '../widgets/ui.dart';

/// Eja Jawi: "Teka Gambar" (gambar rawak) dan "Latihan" (pilih perkataan
/// sendiri daripada senarai boleh skrol di sebelah kiri).
class SkrinEja extends StatefulWidget {
  const SkrinEja({super.key});

  @override
  State<SkrinEja> createState() => _SkrinEjaState();
}

class _SkrinEjaState extends State<SkrinEja> {
  bool _latihan = false;

  // Teka Gambar: semua gambar digilir secara rawak sebelum berulang.
  final List<Perkataan> _dek = [...senaraiBergambar]..shuffle();
  int _giliran = 0;

  // Latihan
  final _skrol = ScrollController();
  int _pilih = 0;

  /// Naik setiap kali perkataan bertukar, supaya EjaSeret bermula semula.
  int _pusingan = 0;

  static const double _tinggiBaris = 54;

  @override
  void dispose() {
    _skrol.dispose();
    super.dispose();
  }

  void _gambarSeterusnya() => setState(() {
        _pusingan++;
        _giliran++;
        if (_giliran == _dek.length) {
          _dek.shuffle();
          _giliran = 0;
        }
      });

  void _pilihKata(int i) => setState(() {
        _pusingan++;
        _pilih = i;
      });

  void _latihanSeterusnya() {
    _pilihKata((_pilih + 1) % senaraiEja.length);
    // Pastikan perkataan baharu kelihatan dalam senarai.
    if (_skrol.hasClients) {
      _skrol.animateTo(
        ((_pilih - 2) * _tinggiBaris).clamp(0.0, _skrol.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final kata = _latihan ? senaraiEja[_pilih] : _dek[_giliran];
    return Pentas(
      redup: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
        child: Column(
          children: [
            SizedBox(
              height: 50,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Align(alignment: Alignment.centerLeft, child: ButangKembali()),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _tab('Teka Gambar', Icons.image_rounded, false),
                      const SizedBox(width: 12),
                      _tab('Latihan', Icons.list_alt_rounded, true),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Row(
                children: [
                  if (_latihan) ...[_senarai(), const SizedBox(width: 16)],
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      decoration: kotak(warna: W.krim, radius: 22, sempadan: 4, bayang: 6),
                      child: EjaSeret(
                        key: ValueKey('eja_${_latihan}_$_pusingan'),
                        kata: kata,
                        onSeterusnya: _latihan ? _latihanSeterusnya : _gambarSeterusnya,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tab(String teks, IconData ikon, bool latihan) {
    final aktif = _latihan == latihan;
    return Timbul(
      key: ValueKey(latihan ? 'tab_latihan' : 'tab_teka'),
      width: 176,
      height: 46,
      warna: aktif ? W.kuning : Colors.white,
      padding: EdgeInsets.zero,
      onTap: aktif ? null : () => setState(() => _latihan = latihan),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(ikon, size: 22, color: W.dakwat),
          const SizedBox(width: 6),
          Text(teks, style: Fon.rumi(19, w: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _senarai() => Container(
        width: 236,
        padding: const EdgeInsets.all(6),
        decoration: kotak(warna: W.krimPutih, radius: 22, sempadan: 4, bayang: 6),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Material(
            type: MaterialType.transparency,
            child: Scrollbar(
              controller: _skrol,
              thumbVisibility: true,
              child: ListView.builder(
                key: const ValueKey('senarai_eja'),
                controller: _skrol,
                itemExtent: _tinggiBaris,
                itemCount: senaraiEja.length,
                itemBuilder: (context, i) {
                  final k = senaraiEja[i];
                  return InkWell(
                    key: ValueKey('pilih_${k.rumi}'),
                    onTap: () => _pilihKata(i),
                    child: Container(
                      margin: const EdgeInsets.fromLTRB(2, 2, 12, 2),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: i == _pilih ? W.kuningMuda : null,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 34,
                            child: Text(gambarKata(k.rumi) ?? '', style: const TextStyle(fontSize: 22)),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(k.rumi,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Fon.rumi(18, w: i == _pilih ? FontWeight.w800 : FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
}
