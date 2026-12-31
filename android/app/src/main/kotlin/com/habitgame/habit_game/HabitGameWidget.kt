package com.habitgame.habit_game

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import java.util.Locale

class HabitGameWidget : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_layout)

            val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)

            val completed = prefs.getInt("completed_habits", 0)
            val total = prefs.getInt("total_habits", 0)
            val streak = prefs.getInt("max_streak", 0)
            val waterMl = prefs.getInt("water_ml", 0)
            val waterGoal = prefs.getInt("water_goal", 2500)

            // Same rule as the app: its own language setting, else the phone's,
            // with Arabic for anything other than English.
            val language = prefs.getString("language", null) ?: Locale.getDefault().language
            val isArabic = language != "en"
            val ml = if (isArabic) "مل" else "ml"

            views.setTextViewText(R.id.habits_label, if (isArabic) "العادات" else "Habits")
            views.setTextViewText(R.id.water_label, if (isArabic) "الماء" else "Water")
            views.setTextViewText(R.id.habits_progress, "$completed/$total")
            views.setTextViewText(R.id.streak_text, if (streak <= 0) "" else if (isArabic) "أطول سلسلة: $streak" else "Best streak: $streak")
            views.setTextViewText(R.id.water_progress, "$waterMl $ml")
            views.setTextViewText(R.id.water_goal_text, if (isArabic) "الهدف: $waterGoal $ml" else "Goal: $waterGoal $ml")

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
