package my.silangjawi.silangjawi

import android.content.Context

/**
 * Keadaan ejaan bagi satu widget, disimpan supaya kekal walaupun aplikasi ditutup.
 *
 * [huruf] ialah semua huruf dalam dulang (huruf perkataan + umpan, sudah dikocok).
 * [kotak] menyimpan indeks huruf dalam setiap kotak; -1 = kosong. Kotak 0 paling kanan.
 */
internal class KeadaanEja private constructor(
    val kata: P,
    val huruf: String,
    private val kotak: IntArray,
    /** Dipilih daripada senarai: "Seterusnya" ikut senarai, bukan gambar rawak. */
    val latihan: Boolean,
) {
    val jumlahKotak get() = kotak.size
    val penuh get() = kotak.none { it < 0 }
    val betul get() = penuh && kotak.indices.all { huruf[kotak[it]] == kata.jawi[it] }

    fun dalamKotak(i: Int): Char? = kotak[i].takeIf { it >= 0 }?.let { huruf[it] }

    fun sudahDiambil(h: Int) = h in kotak

    /** Letak huruf dalam kotak kosong pertama. Benar jika ada perubahan. */
    fun letak(h: Int): Boolean {
        val i = kotak.indexOf(-1)
        if (i < 0 || h !in huruf.indices || sudahDiambil(h)) return false
        kotak[i] = h
        return true
    }

    fun buang(i: Int): Boolean {
        if (betul || i !in kotak.indices || kotak[i] < 0) return false
        kotak[i] = -1
        return true
    }

    /** Selepas jawapan salah: kosongkan kotak yang tersilap sahaja. */
    fun pulangkanSilap() {
        if (!penuh) return
        for (i in kotak.indices) if (huruf[kotak[i]] != kata.jawi[i]) kotak[i] = -1
    }

    fun simpan(ctx: Context, id: Int) {
        pref(ctx).edit()
            .putString("$id.kata", kata.rumi)
            .putString("$id.huruf", huruf)
            .putString("$id.kotak", kotak.joinToString(","))
            .putBoolean("$id.latihan", latihan)
            .apply()
    }

    companion object {
        private const val UMPAN = "ابتدرسکلمنوهيڤجڠ"

        private fun pref(ctx: Context) = ctx.getSharedPreferences("widget_eja", Context.MODE_PRIVATE)

        fun baharu(kata: P, latihan: Boolean): KeadaanEja {
            val umpan = UMPAN.filter { it !in kata.jawi }.toList().shuffled().take(2)
            val huruf = (kata.jawi.toList() + umpan).shuffled().joinToString("")
            return KeadaanEja(kata, huruf, IntArray(kata.jawi.length) { -1 }, latihan)
        }

        /** Perkataan bergambar secara rawak, berbeza daripada [kini]. */
        fun gambarRawak(kini: P? = null) =
            baharu(SENARAI_EJA.filter { it.rumi in GAMBAR_KATA && it != kini }.random(), latihan = false)

        /** Baca keadaan tersimpan; mula dengan gambar rawak jika tiada atau tidak sah. */
        fun muat(ctx: Context, id: Int): KeadaanEja {
            val sp = pref(ctx)
            val kata = SENARAI_EJA.find { it.rumi == sp.getString("$id.kata", null) }
            val huruf = sp.getString("$id.huruf", null)
            val kotak = sp.getString("$id.kotak", null)?.split(",")?.mapNotNull { it.toIntOrNull() }
            if (kata != null && huruf != null && kotak?.size == kata.jawi.length && kotak.all { it < huruf.length }) {
                return KeadaanEja(kata, huruf, kotak.toIntArray(), sp.getBoolean("$id.latihan", false))
            }
            return gambarRawak().also { it.simpan(ctx, id) }
        }

        fun padam(ctx: Context, id: Int) {
            pref(ctx).edit().remove("$id.kata").remove("$id.huruf").remove("$id.kotak").remove("$id.latihan").apply()
        }
    }
}
