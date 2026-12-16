package com.paisatrack.app.widget

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import com.paisatrack.app.R

class PaisaTrackSmallWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val metrics = WidgetDataHelper.loadCurrentMonthMetrics(context)
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_paisatrack_small)
            WidgetDataHelper.bindSmallWidget(context, views, metrics)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
        WidgetDateChangeReceiver.scheduleMidnightRefresh(context)
    }

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        WidgetDateChangeReceiver.scheduleMidnightRefresh(context)
    }
}
