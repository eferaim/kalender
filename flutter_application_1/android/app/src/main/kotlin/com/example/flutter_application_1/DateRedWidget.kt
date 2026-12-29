package com.example.flutter_application_1

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class DateRedWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
        val now = Date()
        val idLocale = Locale("id", "ID")
        val month = SimpleDateFormat("MMMM", idLocale).format(now).uppercase()
        val date = SimpleDateFormat("d", idLocale).format(now)
        val day = SimpleDateFormat("EEEE", idLocale).format(now)

        ids.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.widget_date_red).apply {
                setTextViewText(R.id.w_month, month)
                setTextViewText(R.id.w_date, date)
                setTextViewText(R.id.w_day, day)
            }
            manager.updateAppWidget(id, views)
        }
    }
}
