package com.example.moto_tracker

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class MotoStatusWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.moto_status_widget).apply {
                val partName = widgetData.getString("part_name", "Moto Tracker") ?: "Moto Tracker"
                val motoName = widgetData.getString("moto_name", "Mi moto") ?: "Mi moto"
                val km = widgetData.getString("km", "0 km") ?: "0 km"
                val percent = widgetData.getInt("percent", 100)
                val remaining = widgetData.getString("remaining", "") ?: ""
                val status = widgetData.getString("status", "-") ?: "-"
                val level = widgetData.getString("level", "full") ?: "full"

                val color = when (level) {
                    "critical" -> Color.parseColor("#D32F2F")
                    "low" -> Color.parseColor("#E64A19")
                    "mid" -> Color.parseColor("#F9A825")
                    "good" -> Color.parseColor("#7CB342")
                    else -> Color.parseColor("#2E7D32")
                }

                setTextViewText(R.id.widget_moto_name, motoName)
                setTextViewText(R.id.widget_part_name, partName)
                setTextViewText(R.id.widget_km, km)
                setTextViewText(R.id.widget_percent, "$percent%")
                setTextViewText(R.id.widget_remaining, remaining)
                setTextViewText(R.id.widget_status, status)
                setTextViewText(R.id.widget_level_bar, buildBar(percent))
                setTextColor(R.id.widget_percent, color)
                setTextColor(R.id.widget_status, color)
                setTextColor(R.id.widget_level_bar, color)
                setInt(R.id.widget_root, "setBackgroundColor", Color.parseColor("#F7FBF8"))
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun buildBar(percent: Int): String {
        val total = 10
        val filled = ((percent.coerceIn(0, 100) / 100.0) * total).toInt()
        val empty = total - filled
        return "[" + "#".repeat(filled) + "-".repeat(empty) + "]"
    }
}
