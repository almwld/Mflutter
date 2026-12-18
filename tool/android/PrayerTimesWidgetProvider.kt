package com.mudabbir.mudabbir_al_asrar

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

class PrayerTimesWidgetProvider : AppWidgetProvider() {
    private val prayerNames = linkedMapOf(
        "Fajr" to "الفجر",
        "Dhuhr" to "الظهر",
        "Asr" to "العصر",
        "Maghrib" to "المغرب",
        "Isha" to "العشاء"
    )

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

        val now = Calendar.getInstance()
        var nextName = data.getString("prayer_widget_name", "افتح التطبيق لتحديث المواقيت")
            ?: "افتح التطبيق لتحديث المواقيت"
        var nextTime = data.getString("prayer_widget_time", "--:--") ?: "--:--"
        var nextDate = data.getString("prayer_widget_date", "") ?: ""
        val encodedTimings = data.getString("prayer_widget_timings", null)

        if (!encodedTimings.isNullOrBlank()) {
            try {
                val timings = JSONObject(encodedTimings)
                var nextAt: Calendar? = null
                for ((key, label) in prayerNames) {
                    val raw = timings.optString(key, "").substringBefore(' ')
                    val parsed = parseTime(raw, now)
                    if (parsed != null && parsed.after(Date()) &&
                        (nextAt == null || parsed.before(nextAt!!.time))
                    ) {
                        nextAt = Calendar.getInstance().apply { time = parsed }
                        nextName = label
                    }
                }

                if (nextAt == null) {
                    val tomorrowFajr = data.getString("prayer_widget_tomorrow_fajr", null)
                        ?.substringBefore(' ')
                    val parsed = parseTime(tomorrowFajr.orEmpty(), now, nextDay = true)
                    if (parsed != null) {
                        nextAt = Calendar.getInstance().apply { time = parsed }
                        nextName = "الفجر"
                    }
                }

                if (nextAt != null) {
                    nextTime = SimpleDateFormat("HH:mm", Locale.getDefault())
                        .format(nextAt!!.time)
                    nextDate = SimpleDateFormat("dd/MM/yyyy", Locale.getDefault())
                        .format(nextAt!!.time)
                }
            } catch (_: Exception) {
                // Keep the last valid widget values if cached timing data is malformed.
            }
        }

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.prayer_times_widget)
            views.setTextViewText(R.id.prayer_widget_title, "الصلاة القادمة")
            views.setTextViewText(R.id.prayer_widget_name, nextName)
            views.setTextViewText(R.id.prayer_widget_time, nextTime)
            views.setTextViewText(R.id.prayer_widget_date, nextDate)
            if (openApp != null) {
                views.setOnClickPendingIntent(R.id.prayer_widget_root, openApp)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun parseTime(
        value: String,
        today: Calendar,
        nextDay: Boolean = false
    ): Date? {
        val pieces = value.split(":")
        if (pieces.size < 2) return null
        val hour = pieces[0].toIntOrNull() ?: return null
        val minute = pieces[1].toIntOrNull() ?: return null
        if (hour !in 0..23 || minute !in 0..59) return null
        return Calendar.getInstance().apply {
            timeInMillis = today.timeInMillis
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (nextDay) add(Calendar.DAY_OF_YEAR, 1)
        }.time
    }
}
