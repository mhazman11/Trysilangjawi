package my.silangjawi.silangjawi

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.View
import android.widget.RemoteViews

/**
 * Widget skrin utama "Eja Jawi": lihat gambar, ketik huruf untuk mengisi kotak
 * (kanan ke kiri), atau pilih perkataan daripada senarai boleh skrol di kiri.
 * Betul atau salah diberitahu dengan bunyi sahaja.
 *
 * Android tidak menyokong seretan dalam widget skrin utama, jadi huruf diketik.
 * Nama kelas dikekalkan supaya widget yang sudah dipasang murid bertukar terus.
 */
class PerkataanWidget : AppWidgetProvider() {

    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) {
        ids.forEach { id ->
            val k = KeadaanEja.muat(ctx, id)
            k.pulangkanSilap(ctx, id)
            lukis(ctx, id, k)
        }
    }

    override fun onDeleted(ctx: Context, ids: IntArray) = ids.forEach { KeadaanEja.padam(ctx, it) }

    override fun onReceive(ctx: Context, intent: Intent) {
        super.onReceive(ctx, intent)
        val id = intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
        if (id == AppWidgetManager.INVALID_APPWIDGET_ID) return
        val n = intent.getIntExtra(NOMBOR, -1)
        when (intent.action) {
            HURUF -> ubah(ctx, id) { it.letak(n) }
            KOTAK -> ubah(ctx, id) { it.buang(n) }
            RAWAK -> tukar(ctx, id, KeadaanEja.gambarRawak(KeadaanEja.muat(ctx, id).kata))
            SETERUSNYA -> {
                val k = KeadaanEja.muat(ctx, id)
                tukar(
                    ctx, id,
                    if (k.latihan) {
                        KeadaanEja.baharu(SENARAI_EJA[(SENARAI_EJA.indexOf(k.kata) + 1) % SENARAI_EJA.size], latihan = true)
                    } else {
                        KeadaanEja.gambarRawak(k.kata)
                    },
                )
            }
            // Dipilih dengan jari: senarai sudah di tempat yang betul, jangan skrol.
            PILIH -> SENARAI_EJA.getOrNull(n)?.let { tukar(ctx, id, KeadaanEja.baharu(it, latihan = true), skrol = false) }
        }
    }

    private fun ubah(ctx: Context, id: Int, tindakan: (KeadaanEja) -> Boolean) {
        val k = KeadaanEja.muat(ctx, id)
        // Ketikan baharu sebelum huruf silap sempat dipulangkan.
        k.pulangkanSilap(ctx, id)
        val berubah = tindakan(k)
        if (berubah) k.simpan(ctx, id)
        // Lukis walaupun tiada perubahan: mungkin paparan yang diketik murid sudah lapuk.
        lukisSelepasKetik(ctx, id)
        if (!berubah || !k.penuh) return
        BunyiEja.main(ctx, k.betul)
        if (k.betul) return
        // Biar murid nampak jawapannya seketika, kemudian pulangkan huruf yang silap.
        val app = ctx.applicationContext
        jam.postDelayed({
            KeadaanEja.muat(app, id).pulangkanSilap(app, id)
            lukisSelepasKetik(app, id)
        }, 900)
    }

    private fun KeadaanEja.pulangkanSilap(ctx: Context, id: Int) {
        if (!penuh || betul) return
        pulangkanSilap()
        simpan(ctx, id)
    }

    private fun tukar(ctx: Context, id: Int, k: KeadaanEja, skrol: Boolean = true) {
        k.simpan(ctx, id)
        lukis(ctx, id, k, skrol)
        // Alihkan sorotan dalam senarai.
        @Suppress("DEPRECATION")
        AppWidgetManager.getInstance(ctx).notifyAppWidgetViewDataChanged(id, R.id.eja_senarai)
        lukisSelepasKetik(ctx, id)
    }

    /**
     * Sesetengah launcher (cth. OPPO, Android 17) menahan kemas kini yang tiba sejurus
     * selepas jari diangkat sehingga skrin disentuh lagi, jadi paparan sentiasa lewat satu
     * ketikan. Hantar semula keadaan terkini beberapa kali untuk melepaskannya.
     */
    private fun lukisSelepasKetik(ctx: Context, id: Int) {
        val app = ctx.applicationContext
        lukisIsi(app, id, KeadaanEja.muat(app, id))
        ulang.removeCallbacksAndMessages(null)
        for (ms in ULANG_MS) ulang.postDelayed({ lukisIsi(app, id, KeadaanEja.muat(app, id)) }, ms)
    }

    companion object {
        private const val ASAS = "my.silangjawi.silangjawi.eja"
        private const val HURUF = "$ASAS.HURUF"
        private const val KOTAK = "$ASAS.KOTAK"
        private const val RAWAK = "$ASAS.RAWAK"
        private const val SETERUSNYA = "$ASAS.SETERUSNYA"
        private const val PILIH = "$ASAS.PILIH"
        internal const val NOMBOR = "nombor"

        private val ULANG_MS = longArrayOf(120, 350, 800, 1500)
        private val ulang = Handler(Looper.getMainLooper())
        private val jam = Handler(Looper.getMainLooper())

        /** Lajur minimum sebaris, supaya petak perkataan pendek tidak terlalu lebar. */
        private const val LAJUR = 6

        private val PETAK_KOTAK = intArrayOf(R.id.eja_kotak_0, R.id.eja_kotak_1, R.id.eja_kotak_2, R.id.eja_kotak_3, R.id.eja_kotak_4,
            R.id.eja_kotak_5, R.id.eja_kotak_6, R.id.eja_kotak_7, R.id.eja_kotak_8, R.id.eja_kotak_9)
        private val PETAK_HURUF = intArrayOf(R.id.eja_huruf_0, R.id.eja_huruf_1, R.id.eja_huruf_2, R.id.eja_huruf_3, R.id.eja_huruf_4, R.id.eja_huruf_5,
            R.id.eja_huruf_6, R.id.eja_huruf_7, R.id.eja_huruf_8, R.id.eja_huruf_9, R.id.eja_huruf_10, R.id.eja_huruf_11)

        /** Ruang kosong kiri dan kanan setiap baris, selebar 1/2, 1 dan 2 petak. */
        private val RUANG_KOTAK = arrayOf(
            intArrayOf(R.id.eja_kotak_kiri_0, R.id.eja_kotak_kiri_1, R.id.eja_kotak_kiri_2),
            intArrayOf(R.id.eja_kotak_kanan_0, R.id.eja_kotak_kanan_1, R.id.eja_kotak_kanan_2))
        private val RUANG_DULANG_1 = arrayOf(
            intArrayOf(R.id.eja_dulang1_kiri_0, R.id.eja_dulang1_kiri_1, R.id.eja_dulang1_kiri_2),
            intArrayOf(R.id.eja_dulang1_kanan_0, R.id.eja_dulang1_kanan_1, R.id.eja_dulang1_kanan_2))
        private val RUANG_DULANG_2 = arrayOf(
            intArrayOf(R.id.eja_dulang2_kiri_0, R.id.eja_dulang2_kiri_1, R.id.eja_dulang2_kiri_2),
            intArrayOf(R.id.eja_dulang2_kanan_0, R.id.eja_dulang2_kanan_1, R.id.eja_dulang2_kanan_2))

        private fun niat(ctx: Context, id: Int, tindakan: String, n: Int, boleh: Int): PendingIntent {
            val i = Intent(ctx, PerkataanWidget::class.java)
                .setAction(tindakan)
                .setData(Uri.parse("eja://$id/$n")) // supaya setiap petak ada PendingIntent sendiri
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
            if (tindakan != PILIH) i.putExtra(NOMBOR, n)
            return PendingIntent.getBroadcast(ctx, 0, i, PendingIntent.FLAG_UPDATE_CURRENT or boleh)
        }

        private fun ketik(ctx: Context, id: Int, tindakan: String, n: Int = 0) =
            niat(ctx, id, tindakan, n, PendingIntent.FLAG_IMMUTABLE)

        /** Lukis semuanya, termasuk senarai dan butang. */
        private fun lukis(ctx: Context, id: Int, k: KeadaanEja, skrol: Boolean = false) {
            val v = isi(ctx, id, k)

            // Senarai perkataan boleh skrol.
            val senarai = Intent(ctx, SenaraiEjaService::class.java)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, id)
                .setData(Uri.parse("eja://senarai/$id"))
            @Suppress("DEPRECATION")
            v.setRemoteAdapter(R.id.eja_senarai, senarai)
            val boleh = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
            v.setPendingIntentTemplate(R.id.eja_senarai, niat(ctx, id, PILIH, 0, boleh))
            if (skrol) v.setScrollPosition(R.id.eja_senarai, SENARAI_EJA.indexOf(k.kata))

            for (i in PETAK_KOTAK.indices) v.setOnClickPendingIntent(PETAK_KOTAK[i], ketik(ctx, id, KOTAK, i))
            v.setOnClickPendingIntent(R.id.eja_rawak, ketik(ctx, id, RAWAK))
            v.setOnClickPendingIntent(R.id.eja_seterusnya, ketik(ctx, id, SETERUSNYA))
            ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
                v.setOnClickPendingIntent(
                    R.id.eja_main,
                    PendingIntent.getActivity(ctx, 0, it, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE),
                )
            }

            AppWidgetManager.getInstance(ctx).updateAppWidget(id, v)
        }

        /** Lukis gambar dan petak sahaja; senarai tidak disentuh. */
        private fun lukisIsi(ctx: Context, id: Int, k: KeadaanEja) =
            AppWidgetManager.getInstance(ctx).partiallyUpdateAppWidget(id, isi(ctx, id, k))

        private fun isi(ctx: Context, id: Int, k: KeadaanEja) = RemoteViews(ctx.packageName, R.layout.widget_eja).apply {
            fun papar(view: Int, ya: Boolean) = setViewVisibility(view, if (ya) View.VISIBLE else View.GONE)

            val gambar = GAMBAR_KATA[k.kata.rumi]
            setTextViewText(R.id.eja_gambar, gambar.orEmpty())
            papar(R.id.eja_gambar, gambar != null)
            setTextViewText(R.id.eja_ayat, k.kata.ayat)
            papar(R.id.eja_ayat, gambar == null)
            setTextViewText(R.id.eja_rumi, k.kata.rumi)

            // Kotak dan dulang diganti dengan perkataan bercantum apabila betul.
            setTextViewText(R.id.eja_cantum, k.kata.jawi)
            papar(R.id.eja_cantum, k.betul)
            papar(R.id.eja_seterusnya, k.betul)
            papar(R.id.eja_kotak, !k.betul)
            papar(R.id.eja_dulang, !k.betul)

            for (i in PETAK_KOTAK.indices) {
                val ada = i < k.jumlahKotak
                papar(PETAK_KOTAK[i], ada)
                val h = if (ada) k.dalamKotak(i) else null
                setTextViewText(PETAK_KOTAK[i], h?.toString().orEmpty())
                setInt(PETAK_KOTAK[i], "setBackgroundResource", if (h == null) R.drawable.widget_kotak else R.drawable.widget_huruf)
            }
            tengahkan(RUANG_KOTAK, k.jumlahKotak)

            // Huruf dibahagi dua baris jika melebihi satu baris.
            val jumlah = k.huruf.length
            val baris1 = if (jumlah <= LAJUR) jumlah else (jumlah + 1) / 2
            papar(R.id.eja_dulang_2, jumlah > LAJUR)
            for (p in PETAK_HURUF.indices) {
                val lajur = p % LAJUR
                val h = if (p < LAJUR) lajur.takeIf { it < baris1 } else (baris1 + lajur).takeIf { it < jumlah }
                if (h == null) {
                    papar(PETAK_HURUF[p], false)
                    continue
                }
                setTextViewText(PETAK_HURUF[p], k.huruf[h].toString())
                // Tempat huruf yang sudah diambil kekal kosong supaya yang lain tidak beralih.
                setViewVisibility(PETAK_HURUF[p], if (k.sudahDiambil(h)) View.INVISIBLE else View.VISIBLE)
                setOnClickPendingIntent(PETAK_HURUF[p], ketik(ctx, id, HURUF, h))
            }
            tengahkan(RUANG_DULANG_1, baris1)
            tengahkan(RUANG_DULANG_2, jumlah - baris1)
        }

        /** Separuh daripada lajur yang berbaki di setiap sisi, dicampur daripada ruang 1/2, 1 dan 2. */
        private fun RemoteViews.tengahkan(ruang: Array<IntArray>, isi: Int) {
            val baki = (LAJUR - isi).coerceAtLeast(0)
            for (sisi in ruang) for (bit in sisi.indices) {
                setViewVisibility(sisi[bit], if (baki shr bit and 1 == 1) View.INVISIBLE else View.GONE)
            }
        }
    }
}
