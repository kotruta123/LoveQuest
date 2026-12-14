package app.hugshuffle.couples

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class CoupleWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
        val views = RemoteViews(context.packageName, R.layout.couple)
        views.setTextViewText(R.id.detail, data.getString("widgetDetail", "Time for two"))
        views.setOnClickPendingIntent(R.id.card, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
        manager.updateAppWidget(ids, views)
    }
}
