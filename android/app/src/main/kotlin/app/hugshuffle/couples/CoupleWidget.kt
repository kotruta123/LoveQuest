package app.hugshuffle.couples

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class CoupleWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val data = context.getSharedPreferences("couple_widget", Context.MODE_PRIVATE)
        val views = RemoteViews(context.packageName, R.layout.couple)
        views.setTextViewText(R.id.detail, data.getString("detail", "Time for two"))
        val open = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        views.setOnClickPendingIntent(
            R.id.card,
            PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_IMMUTABLE)
        )
        manager.updateAppWidget(ids, views)
    }
}
