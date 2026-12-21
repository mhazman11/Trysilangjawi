package my.silangjawi.silangjawi

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Typeface
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.StyleSpan
import android.widget.RemoteViews
import java.util.TimeZone

/** Widget skrin utama: satu perkataan Jawi setiap hari, ketik ⟳ untuk perkataan lain. */
class PerkataanWidget : AppWidgetProvider() {

    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) {
        ids.forEach { kemasKini(ctx, mgr, it) }
    }

    override fun onReceive(ctx: Context, intent: Intent) {
        super.onReceive(ctx, intent)
        if (intent.action == SETERUSNYA) {
            val sp = ctx.getSharedPreferences(PREF, Context.MODE_PRIVATE)
            sp.edit().putInt(KUNCI_ANJAKAN, sp.getInt(KUNCI_ANJAKAN, 0) + 1).apply()
            val mgr = AppWidgetManager.getInstance(ctx)
            mgr.getAppWidgetIds(ComponentName(ctx, PerkataanWidget::class.java))
                .forEach { kemasKini(ctx, mgr, it) }
        }
    }

    companion object {
        private const val SETERUSNYA = "my.silangjawi.silangjawi.PERKATAAN_SETERUSNYA"
        private const val PREF = "widget_perkataan"
        private const val KUNCI_ANJAKAN = "anjakan"
        private const val EMAS = 0xFFF5C542.toInt()

        /** Nombor hari tempatan, supaya perkataan bertukar tepat pada tengah malam. */
        private fun hariIni(): Long {
            val kini = System.currentTimeMillis()
            return (kini + TimeZone.getDefault().getOffset(kini)) / 86_400_000L
        }

        fun kemasKini(ctx: Context, mgr: AppWidgetManager, id: Int) {
            val anjakan = ctx.getSharedPreferences(PREF, Context.MODE_PRIVATE).getInt(KUNCI_ANJAKAN, 0)
            val n = SENARAI_PERKATAAN.size
            val p = SENARAI_PERKATAAN[(((hariIni() * 7 + anjakan) % n + n) % n).toInt()]

            // Ayat contoh dengan perkataan Rumi ditebalkan dan diwarnakan emas.
            val mula = p.ayat.indexOf("___")
            val ayat = SpannableString(p.ayat.replace("___", p.rumi)).apply {
                if (mula >= 0) {
                    val akhir = mula + p.rumi.length
                    setSpan(StyleSpan(Typeface.BOLD), mula, akhir, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                    setSpan(ForegroundColorSpan(EMAS), mula, akhir, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                }
            }

            val v = RemoteViews(ctx.packageName, R.layout.widget_perkataan).apply {
                setTextViewText(R.id.wp_jawi, p.jawi)
                setTextViewText(R.id.wp_rumi, p.rumi)
                setTextViewText(R.id.wp_pecahan, p.pecahan)
                setTextViewText(R.id.wp_ayat, ayat)
            }

            val bendera = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let { buka ->
                buka.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                val pi = PendingIntent.getActivity(ctx, 0, buka, bendera)
                v.setOnClickPendingIntent(R.id.wp_main, pi)
                v.setOnClickPendingIntent(R.id.wp_jawi, pi)
            }
            val seterusnya = Intent(ctx, PerkataanWidget::class.java).setAction(SETERUSNYA)
            v.setOnClickPendingIntent(R.id.wp_lagi, PendingIntent.getBroadcast(ctx, 1, seterusnya, bendera))

            mgr.updateAppWidget(id, v)
        }
    }
}
