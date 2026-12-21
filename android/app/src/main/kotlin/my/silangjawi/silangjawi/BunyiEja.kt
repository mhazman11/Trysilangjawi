package my.silangjawi.silangjawi

import android.annotation.TargetApi
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import android.util.Log

/** Bunyi betul/salah widget Eja Jawi, sama seperti dalam permainan (aset Flutter). */
internal object BunyiEja {
    private const val TAG = "EjaWidget"
    private var pemain: MediaPlayer? = null

    /**
     * Android 17 menyenyapkan bunyi aplikasi yang tidak kelihatan di skrin, kecuali
     * ada foreground service yang dimulakan oleh ketikan pada widget.
     */
    fun main(ctx: Context, betul: Boolean) {
        if (Build.VERSION.SDK_INT >= 37) {
            try {
                ctx.startForegroundService(Intent(ctx, BunyiEjaService::class.java).putExtra(BETUL, betul))
                return
            } catch (e: IllegalStateException) {
                Log.w(TAG, "Foreground service tidak dibenarkan", e)
            }
        }
        mainTerus(ctx, betul) {}
    }

    /** [tamat] dipanggil selepas bunyi habis atau gagal (tidak jika dipotong bunyi baharu). */
    fun mainTerus(ctx: Context, betul: Boolean, tamat: () -> Unit) {
        val fail = "flutter_assets/assets/audio/${if (betul) "alhamdulillah" else "astaghfirullah"}.mp3"
        pemain?.release()
        pemain = null
        val p = MediaPlayer()
        try {
            p.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build(),
            )
            ctx.assets.openFd(fail).use { p.setDataSource(it.fileDescriptor, it.startOffset, it.length) }
            p.setOnCompletionListener {
                it.release()
                if (pemain === it) pemain = null
                tamat()
            }
            p.prepare()
            p.start()
            pemain = p
        } catch (e: Exception) {
            Log.w(TAG, "Bunyi tidak dapat dimainkan", e)
            p.release()
            tamat()
        }
    }

    const val BETUL = "betul"
}

/** Hidup selama satu bunyi sahaja (Android 17 ke atas). */
@TargetApi(Build.VERSION_CODES.Q)
class BunyiEjaService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(SALURAN, getString(R.string.widget_eja_nama), NotificationManager.IMPORTANCE_MIN),
        )
        val makluman = Notification.Builder(this, SALURAN)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(getString(R.string.widget_eja_nama))
            .build()
        startForeground(1, makluman, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        // stopSelf(startId) hanya berkesan untuk permintaan terakhir; jawapan baharu yang
        // memotong bunyi lama akan menutup service ini apabila bunyinya sendiri tamat.
        BunyiEja.mainTerus(this, intent?.getBooleanExtra(BunyiEja.BETUL, false) == true) { stopSelf(startId) }
        return START_NOT_STICKY
    }

    private companion object {
        const val SALURAN = "eja_bunyi"
    }
}
