package com.example.flutter_application_1

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.BackgroundColorSpan
import android.text.style.ForegroundColorSpan
import android.text.style.StyleSpan
import android.graphics.Typeface
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

class MonthWideWidget : HomeWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
        val now = Date()
        val idLocale = Locale("id", "ID")
        val monthText = SimpleDateFormat("MMMM", idLocale).format(now).uppercase()
        val dayText = SimpleDateFormat("EEEE", idLocale).format(now)
        val dateText = SimpleDateFormat("d", idLocale).format(now)

        val gridText = buildMiniCalendar()

        ids.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.widget_month_wide).apply {
                setTextViewText(R.id.wm_month, monthText)
                setTextViewText(R.id.wm_day, dayText)
                setTextViewText(R.id.wm_date, dateText)
                setTextViewText(R.id.wm_grid, gridText)
            }
            manager.updateAppWidget(id, views)
        }
    }

    private fun buildMiniCalendar(): SpannableStringBuilder {
        val cal = Calendar.getInstance()
        val today = cal.get(Calendar.DAY_OF_MONTH)
        val maxDay = cal.getActualMaximum(Calendar.DAY_OF_MONTH)
        cal.set(Calendar.DAY_OF_MONTH, 1)
        val firstDayOffset = (cal.get(Calendar.DAY_OF_WEEK) + 5) % 7 // Senin = 0

        val ssb = SpannableStringBuilder()
        val header = " M  S  S  R  K  J  S\n"
        ssb.append(header)
        ssb.setSpan(ForegroundColorSpan(Color.parseColor("#8E8E93")), 0, header.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        ssb.setSpan(StyleSpan(Typeface.BOLD), 0, header.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)

        for (i in 0 until firstDayOffset) {
            ssb.append("   ")
        }

        for (d in 1..maxDay) {
            val label = String.format("%2d", d)
            val start = ssb.length
            ssb.append(label)
            val end = ssb.length

            if (d == today) {
                ssb.setSpan(BackgroundColorSpan(Color.parseColor("#007AFF")), start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                ssb.setSpan(ForegroundColorSpan(Color.WHITE), start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
                ssb.setSpan(StyleSpan(Typeface.BOLD), start, end, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            }

            if ((firstDayOffset + d) % 7 == 0 && d != maxDay) {
                ssb.append("\n")
            } else if (d != maxDay) {
                ssb.append(" ")
            }
        }
        return ssb
    }
}
