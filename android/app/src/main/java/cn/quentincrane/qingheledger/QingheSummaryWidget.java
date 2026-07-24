package cn.quentincrane.qingheledger;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.widget.RemoteViews;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.text.NumberFormat;
import java.util.Calendar;
import java.util.Locale;
import org.json.JSONArray;
import org.json.JSONObject;

/** Native, dependency-free home-screen summary widget. */
public final class QingheSummaryWidget extends AppWidgetProvider {
    @Override
    public void onUpdate(Context context, AppWidgetManager manager, int[] appWidgetIds) {
        for (int appWidgetId : appWidgetIds) {
            update(context, manager, appWidgetId);
        }
    }

    static void updateAll(Context context) {
        AppWidgetManager manager = AppWidgetManager.getInstance(context);
        ComponentName component = new ComponentName(context, QingheSummaryWidget.class);
        int[] ids = manager.getAppWidgetIds(component);
        for (int id : ids) update(context, manager, id);
    }

    private static void update(Context context, AppWidgetManager manager, int appWidgetId) {
        RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.qinghe_summary_widget);
        Summary summary = readSummary(context);
        views.setTextViewText(R.id.widget_balance, money(summary.balance));
        views.setTextViewText(R.id.widget_expense, "本月净支出 " + money(summary.expense));
        views.setTextViewText(R.id.widget_income, "本月收入 " + money(summary.income));

        Intent intent = new Intent(context, MainActivity.class);
        intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent pendingIntent = PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );
        views.setOnClickPendingIntent(R.id.widget_root, pendingIntent);
        manager.updateAppWidget(appWidgetId, views);
    }

    private static Summary readSummary(Context context) {
        File file = new File(context.getFilesDir(), "qinghe_ledger.json");
        if (!file.exists()) return new Summary(0, 0, 0);
        try (InputStream input = new FileInputStream(file)) {
            ByteArrayOutputStream output = new ByteArrayOutputStream();
            byte[] buffer = new byte[8192];
            int count;
            while ((count = input.read(buffer)) != -1) output.write(buffer, 0, count);
            JSONObject root = new JSONObject(output.toString(StandardCharsets.UTF_8.name()));
            long balance = 0;
            JSONArray wallets = root.optJSONArray("wallets");
            if (wallets != null) {
                for (int i = 0; i < wallets.length(); i++) {
                    balance += Math.round(wallets.optJSONObject(i).optDouble("balance", 0));
                }
            }

            long grossExpense = 0;
            long ordinaryIncome = 0;
            long reimbursement = 0;
            long platformRefund = 0;
            Calendar now = Calendar.getInstance();
            String month = String.format(Locale.US, "%04d-%02d",
                now.get(Calendar.YEAR), now.get(Calendar.MONTH) + 1);
            JSONArray entries = root.optJSONArray("expenses");
            if (entries == null) entries = root.optJSONArray("entries");
            if (entries != null) {
                for (int i = 0; i < entries.length(); i++) {
                    JSONObject entry = entries.optJSONObject(i);
                    if (entry == null) continue;
                    String date = entry.optString("expense_date", entry.optString("date", ""));
                    if (!date.startsWith(month)) continue;
                    if (entry.optBoolean("exclude_from_analytics", false)) continue;
                    long amount = Math.round(entry.optDouble("amount", 0));
                    if ("income".equals(entry.optString("type"))) {
                        if (entry.optBoolean("is_refund", false)) platformRefund += amount;
                        else ordinaryIncome += amount;
                    } else {
                        grossExpense += amount;
                        reimbursement += Math.round(
                            entry.optDouble("reimbursed_amount", 0)
                        );
                    }
                }
            }
            long netExpense = Math.max(
                0,
                grossExpense - reimbursement - platformRefund
            );
            return new Summary(balance, netExpense, ordinaryIncome);
        } catch (Exception ignored) {
            return new Summary(0, 0, 0);
        }
    }

    private static String money(long cents) {
        NumberFormat format = NumberFormat.getCurrencyInstance(Locale.CHINA);
        return format.format(cents / 100.0);
    }

    private static final class Summary {
        final long balance;
        final long expense;
        final long income;
        Summary(long balance, long expense, long income) {
            this.balance = balance;
            this.expense = expense;
            this.income = income;
        }
    }
}
