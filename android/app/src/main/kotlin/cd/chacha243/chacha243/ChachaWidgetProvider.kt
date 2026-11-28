package cd.chacha243.chacha243

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

// Le widget de l'écran d'accueil : l'année où en est le pilote, la part du voyage déjà faite,
// et un bouton qui rouvre le jeu sur la reprise du vol. Le jeu écrit ces valeurs à chaque point de reprise.
class ChachaWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val year = widgetData.getString("year", null)
        val percent = widgetData.getString("percent", null)?.toIntOrNull() ?: 0
        val line = widgetData.getString("line", null) ?: "Décolle le 30 juin 1960"
        val open = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("chacha243://continuer"))
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.chacha_widget).apply {
                setTextViewText(R.id.widget_year, year ?: "1960")
                setProgressBar(R.id.widget_progress, 100, percent, false)
                setTextViewText(R.id.widget_line, line)
                setTextViewText(R.id.widget_button, if (year == null) "▶ Jouer" else "▶ Reprendre")
                setOnClickPendingIntent(R.id.widget_root, open)
                setOnClickPendingIntent(R.id.widget_button, open)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
