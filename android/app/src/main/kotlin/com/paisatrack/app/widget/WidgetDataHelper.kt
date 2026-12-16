package com.paisatrack.app.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.database.sqlite.SQLiteDatabase
import android.view.View
import android.widget.RemoteViews
import com.paisatrack.app.MainActivity
import com.paisatrack.app.R
import java.text.NumberFormat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.abs

data class WidgetMetrics(
    val yearMonth: String,
    val monthShortLabel: String,
    val monthMediumLabel: String,
    val currencySymbol: String,
    val totalExpenses: Double,
    val totalIncome: Double,
    val totalSavings: Double,
    val budgetLimit: Double?,
    val remainingBudget: Double?
)

object WidgetDataHelper {

    private const val DB_NAME = "paisatrack.db"
    private const val FLUTTER_PREFS = "FlutterSharedPreferences"
    private const val KEY_CURRENCY_SYMBOL = "flutter.currency_symbol"

    private const val ACTION_OPEN_APP = "com.paisatrack.app.ACTION_OPEN_APP"
    private const val ACTION_QUICK_EXPENSE = "com.paisatrack.app.ACTION_QUICK_EXPENSE"
    private const val ACTION_QUICK_INCOME = "com.paisatrack.app.ACTION_QUICK_INCOME"

    fun refreshAllWidgets(context: Context) {
        val manager = AppWidgetManager.getInstance(context)

        val smallIds = manager.getAppWidgetIds(
            ComponentName(context, PaisaTrackSmallWidgetProvider::class.java)
        )
        if (smallIds.isNotEmpty()) {
            val intent = Intent(context, PaisaTrackSmallWidgetProvider::class.java).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, smallIds)
            }
            context.sendBroadcast(intent)
        }

        val mediumIds = manager.getAppWidgetIds(
            ComponentName(context, PaisaTrackMediumWidgetProvider::class.java)
        )
        if (mediumIds.isNotEmpty()) {
            val intent = Intent(context, PaisaTrackMediumWidgetProvider::class.java).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, mediumIds)
            }
            context.sendBroadcast(intent)
        }
    }

    fun loadCurrentMonthMetrics(context: Context): WidgetMetrics {
        val now = Date()
        val ym = SimpleDateFormat("yyyy-MM", Locale.US).format(now)
        val shortLabel = SimpleDateFormat("MMM", Locale.getDefault()).format(now)
        val mediumLabel = SimpleDateFormat("MMM yyyy", Locale.getDefault()).format(now)

        val prefs = context.getSharedPreferences(FLUTTER_PREFS, Context.MODE_PRIVATE)
        val currency = prefs.getString(KEY_CURRENCY_SYMBOL, "₹") ?: "₹"

        var totalExpenses = 0.0
        var totalIncome = 0.0
        var budgetLimit: Double? = null

        val dbFile = context.getDatabasePath(DB_NAME)
        if (dbFile.exists()) {
            var db: SQLiteDatabase? = null
            try {
                db = SQLiteDatabase.openDatabase(
                    dbFile.path,
                    null,
                    SQLiteDatabase.OPEN_READONLY or SQLiteDatabase.NO_LOCALIZED_COLLATORS
                )

                db.rawQuery(
                    """
                    SELECT
                      COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0),
                      COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0)
                    FROM transactions
                    WHERE substr(date, 1, 7) = ?
                    """.trimIndent(),
                    arrayOf(ym)
                ).use { cursor ->
                    if (cursor.moveToFirst()) {
                        totalExpenses = cursor.getDouble(0)
                        totalIncome = cursor.getDouble(1)
                    }
                }

                db.rawQuery(
                    """
                    SELECT limit_amount FROM budgets
                    WHERE category_id IS NULL AND year_month IN (?, 'GLOBAL')
                    ORDER BY CASE WHEN year_month = ? THEN 0 ELSE 1 END
                    LIMIT 1
                    """.trimIndent(),
                    arrayOf(ym, ym)
                ).use { cursor ->
                    if (cursor.moveToFirst()) {
                        budgetLimit = cursor.getDouble(0)
                    }
                }
            } catch (_: Exception) {
                // Keep safe zero defaults if DB is locked or not yet initialized
            } finally {
                db?.close()
            }
        }

        val savings = totalIncome - totalExpenses
        val remaining = if (budgetLimit != null && budgetLimit > 0) {
            budgetLimit - totalExpenses
        } else {
            null
        }

        return WidgetMetrics(
            yearMonth = ym,
            monthShortLabel = shortLabel,
            monthMediumLabel = mediumLabel,
            currencySymbol = currency,
            totalExpenses = totalExpenses,
            totalIncome = totalIncome,
            totalSavings = savings,
            budgetLimit = budgetLimit,
            remainingBudget = remaining
        )
    }

    fun bindSmallWidget(context: Context, views: RemoteViews, metrics: WidgetMetrics) {
        views.setTextViewText(R.id.tv_month_badge, metrics.monthShortLabel)
        views.setTextViewText(
            R.id.tv_expenses,
            formatAmount(metrics.totalExpenses, metrics.currencySymbol)
        )
        views.setTextViewText(
            R.id.tv_savings,
            "Saved: ${formatAmount(metrics.totalSavings, metrics.currencySymbol)}"
        )
        views.setTextColor(
            R.id.tv_savings,
            context.getColor(
                if (metrics.totalSavings >= 0) R.color.widget_income else R.color.widget_expense
            )
        )

        val remainingText = if (metrics.remainingBudget != null) {
            if (metrics.remainingBudget >= 0) {
                "Left: ${formatAmount(metrics.remainingBudget, metrics.currencySymbol)}"
            } else {
                "Over: ${formatAmount(abs(metrics.remainingBudget), metrics.currencySymbol)}"
            }
        } else {
            "Budget: Not set"
        }
        views.setTextViewText(R.id.tv_remaining_budget, remainingText)
        views.setTextColor(
            R.id.tv_remaining_budget,
            context.getColor(
                if (metrics.remainingBudget != null && metrics.remainingBudget < 0) {
                    R.color.widget_expense
                } else {
                    R.color.widget_text_secondary
                }
            )
        )

        attachCommonIntents(context, views)
    }

    fun bindMediumWidget(context: Context, views: RemoteViews, metrics: WidgetMetrics) {
        views.setTextViewText(R.id.tv_month_badge, metrics.monthMediumLabel)
        views.setTextViewText(
            R.id.tv_income,
            formatAmount(metrics.totalIncome, metrics.currencySymbol)
        )
        views.setTextViewText(
            R.id.tv_expenses,
            formatAmount(metrics.totalExpenses, metrics.currencySymbol)
        )
        views.setTextViewText(
            R.id.tv_savings,
            formatAmount(metrics.totalSavings, metrics.currencySymbol)
        )
        views.setTextColor(
            R.id.tv_savings,
            context.getColor(
                if (metrics.totalSavings >= 0) R.color.widget_income else R.color.widget_expense
            )
        )

        if (metrics.budgetLimit != null && metrics.budgetLimit > 0 && metrics.remainingBudget != null) {
            val pct = ((metrics.totalExpenses / metrics.budgetLimit) * 100)
                .toInt()
                .coerceIn(0, 100)
            views.setTextViewText(R.id.tv_budget_summary, "This month · $pct% of budget")
            views.setViewVisibility(R.id.pb_budget, View.VISIBLE)
            views.setProgressBar(R.id.pb_budget, 100, pct, false)
        } else {
            views.setTextViewText(R.id.tv_budget_summary, "Set a budget to track progress")
            views.setViewVisibility(R.id.pb_budget, View.INVISIBLE)
        }

        attachCommonIntents(context, views, includeQuickEntry = true)
    }

    private fun attachCommonIntents(
        context: Context,
        views: RemoteViews,
        includeQuickEntry: Boolean = false
    ) {
        views.setOnClickPendingIntent(
            R.id.widget_root,
            createLaunchIntent(context, ACTION_OPEN_APP, 100, null)
        )
        views.setOnClickPendingIntent(
            R.id.btn_quick_expense,
            createLaunchIntent(context, ACTION_QUICK_EXPENSE, 101, "expense")
        )
        views.setOnClickPendingIntent(
            R.id.btn_quick_income,
            createLaunchIntent(context, ACTION_QUICK_INCOME, 102, "income")
        )
        if (includeQuickEntry) {
            val quickExpense = createLaunchIntent(context, ACTION_QUICK_EXPENSE, 103, "expense")
            views.setOnClickPendingIntent(R.id.btn_quick_add, quickExpense)
            views.setOnClickPendingIntent(R.id.quick_entry_card, quickExpense)
            views.setOnClickPendingIntent(R.id.field_amount, quickExpense)
            views.setOnClickPendingIntent(R.id.field_category, quickExpense)
            views.setOnClickPendingIntent(R.id.field_description, quickExpense)
            views.setOnClickPendingIntent(
                R.id.btn_budget_details,
                createLaunchIntent(context, ACTION_OPEN_APP, 104, null)
            )
        }
    }

    private fun createLaunchIntent(
        context: Context,
        action: String,
        requestCode: Int,
        quickAddType: String?
    ): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            this.action = action
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            if (quickAddType != null) {
                putExtra(MainActivity.EXTRA_QUICK_ADD_TYPE, quickAddType)
            }
        }
        return PendingIntent.getActivity(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun formatAmount(amount: Double, symbol: String): String {
        val isNegative = amount < 0
        val absVal = abs(amount)
        val locale = if (symbol == "₹") Locale("en", "IN") else Locale.US
        val formatter = NumberFormat.getNumberInstance(locale).apply {
            maximumFractionDigits = 0
            minimumFractionDigits = 0
        }
        val formatted = formatter.format(absVal)
        return if (isNegative) "-$symbol$formatted" else "$symbol$formatted"
    }
}
