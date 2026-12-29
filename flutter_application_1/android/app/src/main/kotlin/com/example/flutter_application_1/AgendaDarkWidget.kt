package com.example.flutter_application_1

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class AgendaDarkWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
        val now = Date()
        val header = "HARI INI • " + SimpleDateFormat("EEEE d MMM", Locale("id", "ID")).format(now).uppercase()
        val list = data.getString("events_dark", "Tidak ada acara hari ini") ?: "Tidak ada acara hari ini"

        ids.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.widget_agenda_dark).apply {
                setTextViewText(R.id.w_dark_header, header)
                setTextViewText(R.id.w_dark_events, list)
            }
            manager.updateAppWidget(id, views)
        }
    }
}
