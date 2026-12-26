import 'package:flutter/material.dart';

import '../bunyi.dart';
import '../keadaan.dart';
import '../tema.dart';
import '../widgets/avatar_watak.dart';
import '../widgets/ui.dart';
import '../widgets/tapak_tanah.dart';
import '../widgets/watak_pengembara.dart';
import '../widgets/watak_perempuan.dart';
import 'bab.dart';
import 'papan_markah.dart';
import 'masuk_cikgu.dart';
import 'multi_bilik.dart';
import 'profil.dart';
import 'profil_saya.dart';
import 'tetapan.dart';

/// Laman utama: tajuk, watak pengembara, "Log Masuk" dan "Mula Main".
class SkrinHome extends StatelessWidget {
  const SkrinHome({super.key});

  @override
  Widget build(BuildContext context) {
    final k = KemajuanScope.of(context);
    final cikgu = k.modCikgu;
    return Pentas(
      // Mod cikgu: latar diwarnakan hijau tua dengan bingkai supaya jelas berbeza.
      lapisan: cikgu
          ? IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  color: hijauCikgu.withValues(alpha: 0.5),
                  border: Border.all(color: hijauCikgu, width: 14),
                ),
              ),
            )
          : null,
      child: Stack(
        children: [
          // Budak lelaki di kiri (pandang kanan), budak perempuan di kanan (pandang kiri).
          // Tapak tanah supaya watak berdiri elok atas denai (bukan atas daun).
          const Positioned(left: -24, bottom: -2, child: TapakTanah()),
          const Positioned(right: -24, bottom: -2, child: TapakTanah(cermin: true)),
          const Positioned(left: 6, bottom: 8, child: WatakPengembara(lebar: 200)),
          const Positioned(right: 6, bottom: 8, child: WatakPerempuan(lebar: 200)),
          Positioned(top: 16, left: 16, child: _TukarMod(cikgu: cikgu)),
          Positioned(
            top: 16,
            right: 16,
            child: Row(
              children: [
                if (k.logMasuk && !cikgu) ...[
                  PilBintang(bintang: k.bintang),
                  const SizedBox(width: 8),
                ],
                Timbul(
                  key: const ValueKey('butang_papan_markah'),
                  width: 48,
                  height: 48,
                  radius: 14,
                  padding: EdgeInsets.zero,
                  warna: W.kuning,
                  label: 'Papan Markah',
                  onTap: () => pergi(context, const SkrinPapanMarkah()),
                  child: const Icon(Icons.emoji_events_rounded, size: 28, color: W.dakwat),
                ),
                const SizedBox(width: 8),
                // Profil murid (kemajuan & log keluar); belum log masuk → skrin Log Masuk.
                Timbul(
                  key: const ValueKey('butang_profil'),
                  width: 48,
                  height: 48,
                  radius: 24, // bulat, tanpa kotak
                  padding: EdgeInsets.zero,
                  warna: W.kuningPucat,
                  label: 'Profil',
                  onTap: () => pergi(context, k.logMasuk ? const SkrinProfilSaya() : const SkrinProfil()),
                  child: k.logMasuk
                      ? AvatarWatak(avatar: k.avatar, saiz: 42, sempadan: 0)
                      : const Icon(Icons.person_rounded, size: 30, color: W.dakwat),
                ),
                const SizedBox(width: 8),
                Timbul(
                  width: 48,
                  height: 48,
                  radius: 14,
                  padding: EdgeInsets.zero,
                  label: 'Tetapan',
                  onTap: () => pergi(context, const SkrinTetapan()),
                  child: const Icon(Icons.settings_rounded, size: 28, color: W.dakwat),
                ),
              ],
            ),
          ),
          Positioned.fill(
            right: 200,
            left: 200,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo dengan tulisan Jawi di tengah, tepat di atas perkataan Rumi "SilangJawi".
                SizedBox(
                  width: 504,
                  height: 190,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: Semantics(
                          label: 'SilangJawi',
                          image: true,
                          child: Image.asset('assets/images/logo_silangjawi.png', height: 170, fit: BoxFit.contain),
                        ),
                      ),
                      // Teks Rumi dalam logo merentang ~33%–99% lebar imej; pusatnya ~66%.
                      Positioned(
                        left: 504 * 0.33,
                        right: 504 * 0.01,
                        top: 24,
                        child: Text('سيلڠ جاوي',
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: Fon.jawi(36, c: W.oren, h: 1.2, skala: false)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                if (cikgu)
                  Pil(
                    key: const ValueKey('lencana_mod_cikgu'),
                    warna: hijauCikgu,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.school_rounded, color: Colors.white, size: 22),
                        const SizedBox(width: 6),
                        Text('MOD CIKGU · ${k.namaCikgu.isEmpty ? k.emelCikgu : k.namaCikgu}',
                            style: Fon.rumi(18, w: FontWeight.w800, c: Colors.white)),
                      ],
                    ),
                  )
                else
                  Pil(
                    warna: W.kuningPucat,
                    child: Text('Silang Kata Jawi · Tahun 3', style: Fon.rumi(18, w: FontWeight.w700)),
                  ),
                const SizedBox(height: 34),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (cikgu)
                      Timbul(
                        key: const ValueKey('butang_buka_semua'),
                        width: 250,
                        height: 66,
                        radius: 20,
                        bayang: 6,
                        warna: k.modGuru ? W.hijauMuda : Colors.white,
                        onTap: () => k.ubah(() => k.modGuru = !k.modGuru),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(k.modGuru ? Icons.lock_open_rounded : Icons.lock_rounded, size: 28, color: W.dakwat),
                            const SizedBox(width: 8),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Buka Semua', style: Fon.rumi(21, w: FontWeight.w800, h: 1.1)),
                                Text(k.modGuru ? 'Peringkat: DIBUKA' : 'Peringkat: ikut murid',
                                    style: Fon.rumi(13, w: FontWeight.w700, c: k.modGuru ? W.hijau : W.kelabu, h: 1.1)),
                              ],
                            ),
                          ],
                        ),
                      )
                    else
                      Timbul(
                        key: const ValueKey('butang_log_masuk'),
                        width: 210,
                        height: 66,
                        radius: 20,
                        bayang: 6,
                        warna: Colors.white,
                        onTap: () {
                          Bunyi.segerak();
                          pergi(context, const SkrinProfil());
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.person_rounded, size: 28, color: W.dakwat),
                            const SizedBox(width: 8),
                            Text(k.logMasuk ? 'Profil' : 'Log Masuk', style: Fon.rumi(24, w: FontWeight.w800)),
                          ],
                        ),
                      ),
                    const SizedBox(width: 22),
                    Timbul(
                      key: const ValueKey('butang_mula_main'),
                      width: 230,
                      height: 66,
                      radius: 20,
                      bayang: 6,
                      warna: W.kuning,
                      onTap: () {
                        Bunyi.segerak();
                        pergi(context, const SkrinBab());
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.play_arrow_rounded, size: 34, color: W.dakwat),
                          const SizedBox(width: 6),
                          Text('Mula Main', style: Fon.rumi(26, w: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Timbul(
                      key: const ValueKey('butang_multiplayer'),
                      width: 230,
                      height: 54,
                      radius: 18,
                      warna: W.ungu,
                      onTap: () {
                        Bunyi.segerak();
                        pergi(context, const SkrinMultiBilik());
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.groups_rounded, size: 30, color: Colors.white),
                          const SizedBox(width: 8),
                          Text('Multiplayer', style: Fon.rumi(22, w: FontWeight.w800, c: Colors.white)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 22),
                    _butangCara(context),
                  ],
                ),
                if (cikgu) ...[
                  const SizedBox(height: 12),
                  TextButton.icon(
                    key: const ValueKey('butang_log_keluar_cikgu'),
                    onPressed: () => _sahLogKeluar(context, k),
                    icon: const Icon(Icons.logout_rounded, color: Colors.white),
                    label: Text('Log keluar akaun cikgu', style: Fon.rumi(16, c: Colors.white)),
                    style: TextButton.styleFrom(backgroundColor: hijauCikgu.withValues(alpha: 0.85)),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 10,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 3),
                decoration: BoxDecoration(color: W.krim.withValues(alpha: 0.95), borderRadius: BorderRadius.circular(99)),
                child: Text('Rujukan daripada Buku Teks Jawi dan Khat darjah 3 JAKIM.', style: Fon.rumi(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _butangCara(BuildContext context) {
    return Timbul(
      key: const ValueKey('butang_cara_bermain'),
      width: 210,
      height: 54,
      radius: 18,
      warna: W.kuningPucat,
      onTap: () {
        Bunyi.segerak();
        showDialog<void>(context: context, builder: (_) => const _DialogCaraBermain());
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.help_rounded, size: 24, color: W.dakwat),
          const SizedBox(width: 6),
          Text('Cara Bermain', style: Fon.rumi(19, w: FontWeight.w800)),
        ],
      ),
    );
  }

  Future<void> _sahLogKeluar(BuildContext context, Kemajuan k) async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Log keluar akaun cikgu?', style: Fon.rumi(20, w: FontWeight.w800)),
        content: Text('Akaun ${k.emelCikgu} dan PIN akan dibuang daripada peranti ini.', style: Fon.rumi(16)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Batal', style: Fon.rumi(16))),
          TextButton(
            key: const ValueKey('sah_log_keluar_cikgu'),
            onPressed: () => Navigator.pop(c, true),
            child: Text('Log keluar', style: Fon.rumi(16, c: W.merah)),
          ),
        ],
      ),
    );
    if (ya == true) k.logKeluarCikgu();
  }
}

/// Warna utama Mod Cikgu.
const hijauCikgu = Color(0xFF0F4C3A);

/// Suis "Murid | Cikgu" di laman utama. Murid → Cikgu memerlukan PIN atau
/// log masuk Google; Cikgu → Murid terus bertukar.
class _TukarMod extends StatelessWidget {
  const _TukarMod({required this.cikgu});

  final bool cikgu;

  @override
  Widget build(BuildContext context) {
    Widget pilihan(String teks, IconData ikon, bool aktif, Color warna, VoidCallback onTap, Key key) => Semantics(
          button: true,
          selected: aktif,
          label: 'Mod $teks',
          child: InkWell(
            key: key,
            borderRadius: BorderRadius.circular(999),
            onTap: aktif ? null : onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration:
                  BoxDecoration(color: aktif ? warna : Colors.transparent, borderRadius: BorderRadius.circular(999)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(ikon, size: 22, color: aktif ? Colors.white : W.kelabu),
                  const SizedBox(width: 5),
                  Text(teks, style: Fon.rumi(17, w: FontWeight.w800, c: aktif ? Colors.white : W.kelabu)),
                ],
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: kotak(warna: Colors.white, radius: 999, sempadan: 3, bayang: 4),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            pilihan('Murid', Icons.backpack_rounded, !cikgu, W.oren, () => KemajuanScope.baca(context).tukarKeMurid(),
                const ValueKey('mod_murid')),
            pilihan('Cikgu', Icons.school_rounded, cikgu, hijauCikgu, () {
              Bunyi.segerak();
              pergi(context, const SkrinMasukCikgu());
            }, const ValueKey('mod_cikgu')),
          ],
        ),
      ),
    );
  }
}

/// Panduan ringkas cara bermain (dahulu halaman terakhir setiap nota).
class _DialogCaraBermain extends StatelessWidget {
  const _DialogCaraBermain();

  static const _langkah = [
    (Icons.menu_book_rounded, 'Baca nota bab dan selesaikan cabaran untuk kumpul serpihan peta.'),
    (Icons.touch_app_rounded, 'Di peringkat, baca petunjuk Mendatar / Menegak, kemudian ketik petak kosong.'),
    (Icons.keyboard_rounded, 'Tekan huruf Jawi pada papan kekunci (kanan ke kiri), kemudian tekan Semak.'),
    (Icons.favorite_rounded, 'Betul: "Alhamdulillah". Salah: nyawa −1. Ada 3 nyawa setiap peringkat.'),
    (Icons.lightbulb_rounded, 'Petunjuk menambah 15 saat. Jawab lebih cepat untuk mata lebih tinggi!'),
    (Icons.star_rounded, 'Tamat peringkat dapat bintang. Peringkat 15 ialah lawan bos!'),
  ];

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: W.krim,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24), side: const BorderSide(color: W.dakwat, width: 4)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Cara Bermain', style: Fon.rumi(28, w: FontWeight.w800, c: W.coklat)),
              const SizedBox(height: 8),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final (ikon, teks) in _langkah)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Icon(ikon, size: 26, color: W.oren),
                              const SizedBox(width: 12),
                              Expanded(child: Text(teks, style: Fon.rumi(16, w: FontWeight.w600, h: 1.3))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Timbul(
                key: const ValueKey('tutup_cara_bermain'),
                width: 180,
                height: 50,
                radius: 16,
                warna: W.kuning,
                onTap: () => Navigator.of(context).pop(),
                child: Text('Faham!', style: Fon.rumi(20, w: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
