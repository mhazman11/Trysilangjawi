package my.silangjawi.silangjawi

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import android.widget.RemoteViewsService

/** Isi senarai perkataan boleh skrol di sebelah kiri widget Eja Jawi. */
class SenaraiEjaService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory =
        Kilang(applicationContext, intent.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, 0))

    private class Kilang(private val ctx: Context, private val id: Int) : RemoteViewsFactory {
        private var terpilih = ""

        override fun onCreate() {}
        override fun onDestroy() {}

        override fun onDataSetChanged() {
            terpilih = KeadaanEja.muat(ctx, id).kata.rumi
        }

        override fun getCount() = SENARAI_EJA.size

        override fun getViewAt(i: Int): RemoteViews {
            val rumi = SENARAI_EJA.getOrNull(i)?.rumi.orEmpty()
            return RemoteViews(ctx.packageName, R.layout.widget_eja_baris).apply {
                setTextViewText(R.id.eja_baris, listOfNotNull(GAMBAR_KATA[rumi], rumi).joinToString(" "))
                setInt(R.id.eja_baris, "setBackgroundResource", if (rumi == terpilih) R.drawable.widget_pilih else 0)
                setOnClickFillInIntent(R.id.eja_baris, Intent().putExtra(PerkataanWidget.NOMBOR, i))
            }
        }

        override fun getLoadingView(): RemoteViews? = null
        override fun getViewTypeCount() = 1
        override fun getItemId(i: Int) = i.toLong()
        override fun hasStableIds() = true
    }
}
