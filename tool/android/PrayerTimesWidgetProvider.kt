package com.mudabbir.mudabbir_al_asrar

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin

class PrayerTimesWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val data = HomeWidgetPlugin.getData(context)
        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val openApp = launchIntent?.let {
            PendingIntent.getActivity(
                context,
                7301,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.prayer_times_widget)
            views.setTextViewText(
                R.id.prayer_widget_title,
                data.getString("prayer_widget_title", "الصلاة القادمة") ?: "الصلاة القادمة"
            )
            views.setTextViewText(
                R.id.prayer_widget_name,
                data.getString("prayer_widget_name", "افتح التطبيق لتحديث المواقيت") ?: "افتح التطبيق لتحديث المواقيت"
            )
            views.setTextViewText(
                R.id.prayer_widget_time,
                data.getString("prayer_widget_time", "--:--") ?: "--:--"
            )
            views.setTextViewText(
                R.id.prayer_widget_date,
                data.getString("prayer_widget_date", "") ?: ""
            )
            if (openApp != null) {
                views.setOnClickPendingIntent(R.id.prayer_widget_root, openApp)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
