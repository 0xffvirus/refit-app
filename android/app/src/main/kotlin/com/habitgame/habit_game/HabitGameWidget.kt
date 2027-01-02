package com.habitgame.habit_game

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.util.Locale
import org.json.JSONArray
import org.json.JSONObject

/**
 * Water and habits of the day, as `dayForWidgets` in
 * lib/services/widget_service.dart writes them. A tap opens the app.
 */
class HabitGameWidget : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val day = try {
            JSONObject(prefs.getString("day", null) ?: "{}")
        } catch (e: org.json.JSONException) {
            JSONObject()
        }
        // Same rule as the app: its own language, else the phone's, with Arabic
        // for anything other than English.
        val isArabic = day.optString("lang", Locale.getDefault().language) != "en"
        fun t(ar: String, en: String) = if (isArabic) ar else en
        fun number(value: Int) = String.format(Locale.ENGLISH, "%,d", value)

        // Yesterday's numbers are not today's.
        val isToday = System.currentTimeMillis() < day.optLong("until")
        val water = day.optJSONObject("water") ?: JSONObject()
        val all = day.optJSONArray("habits") ?: JSONArray()
        val habits = (0 until all.length()).map { all.getJSONObject(it) }
            .filter { it.optBoolean("today") }
        val next = habits.firstOrNull { !isToday || !it.optBoolean("done") }
        val done = if (isToday) habits.count { it.optBoolean("done") } else 0

        val views = RemoteViews(context.packageName, R.layout.widget_layout)
        views.setTextViewText(
            R.id.water_progress, number(if (isToday) water.optInt("ml") else 0)
        )
        val goal = number(water.optInt("goal", 2500))
        views.setTextViewText(R.id.water_goal_text, t("من $goal مل", "of $goal ml"))
        views.setTextViewText(
            R.id.habits_progress,
            next?.optString("ask")
                ?: if (habits.isEmpty()) t("دبس", "Dibs") else t("تم كل شيء", "All done")
        )
        views.setTextViewText(
            R.id.habits_label,
            if (habits.isEmpty()) ""
            else t("$done من ${habits.size} تمت اليوم", "$done of ${habits.size} done today")
        )
        context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
            views.setOnClickPendingIntent(
                R.id.widget_root,
                PendingIntent.getActivity(
                    context, 0, it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    PendingIntent.FLAG_IMMUTABLE
                )
            )
        }
        for (id in appWidgetIds) appWidgetManager.updateAppWidget(id, views)
    }
}
