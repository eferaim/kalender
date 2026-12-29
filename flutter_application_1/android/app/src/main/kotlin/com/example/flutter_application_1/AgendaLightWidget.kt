package com.example.flutter_application_1

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class AgendaLightWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
        val now = Date()
        val header = SimpleDateFormat("EEE d MMM", Locale("id", "ID")).format(now).uppercase()
        val e1 = data.getString("event_1", "Tidak ada acara") ?: "Tidak ada acara"
        val e2 = data.getString("event_2", "") ?: ""
        val e3 = data.getString("event_3", "") ?: ""

        ids.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.widget_agenda_light).apply {
                setTextViewText(R.id.w_header, header)
                setTextViewText(R.id.w_event_1, e1)
                setTextViewText(R.id.w_event_2, e2)
                setTextViewText(R.id.w_event_3, e3)
            }
            manager.updateAppWidget(id, views)
        }
    }
}
