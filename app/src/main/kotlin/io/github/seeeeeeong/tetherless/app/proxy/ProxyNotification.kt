package io.github.seeeeeeong.tetherless.app.proxy

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import androidx.core.app.NotificationCompat
import io.github.seeeeeeong.tetherless.app.BuildConfig
import io.github.seeeeeeong.tetherless.app.R

internal object ProxyNotification {
    const val ID = 1
    private const val CHANNEL_ID = "proxy"
    private const val OPEN_REQUEST = 0
    private const val STOP_REQUEST = 1

    fun build(context: Context): Notification {
        ensureChannel(context)
        return NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle(context.getString(R.string.notification_title))
            .setContentText(context.getString(R.string.notification_text, BuildConfig.PROXY_PORT))
            .setOngoing(true)
            .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
            .setContentIntent(openApp(context))
            .addAction(0, context.getString(R.string.action_stop), stopProxy(context))
            .build()
    }

    private fun ensureChannel(context: Context) {
        val channel =
            NotificationChannel(
                CHANNEL_ID,
                context.getString(R.string.notification_channel),
                NotificationManager.IMPORTANCE_LOW,
            )
        context.getSystemService(NotificationManager::class.java).createNotificationChannel(channel)
    }

    private fun openApp(context: Context): PendingIntent? =
        context.packageManager.getLaunchIntentForPackage(context.packageName)?.let { launch ->
            PendingIntent.getActivity(context, OPEN_REQUEST, launch, PendingIntent.FLAG_IMMUTABLE)
        }

    private fun stopProxy(context: Context): PendingIntent =
        PendingIntent.getService(context, STOP_REQUEST, ProxyService.stopIntent(context), PendingIntent.FLAG_IMMUTABLE)
}
