package com.budget.app;

import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;

import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

import org.json.JSONObject;

@CapacitorPlugin(name = "WidgetBridge")
public class WidgetBridgePlugin extends Plugin {

    private static final String SHARED_PREFS_NAME = "WidgetDataPrefs";

    @PluginMethod
    public void updateWidgetData(PluginCall call) {
        JSObject data = call.getData();
        Context context = getContext();

        try {
            // Save data to SharedPreferences
            SharedPreferences prefs = context.getSharedPreferences(SHARED_PREFS_NAME, Context.MODE_PRIVATE);
            SharedPreferences.Editor editor = prefs.edit();
            editor.putString("widget_json", data.toString());
            editor.apply();

            // Trigger updates for all widgets
            AppWidgetManager appWidgetManager = AppWidgetManager.getInstance(context);

            // Update Small Widget
            int[] smallIds = appWidgetManager.getAppWidgetIds(new ComponentName(context, BudgetWidget.class));
            if (smallIds.length > 0) {
                Intent intent = new Intent(context, BudgetWidget.class);
                intent.setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE);
                intent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, smallIds);
                context.sendBroadcast(intent);
            }

            // Update Medium Widget
            int[] mediumIds = appWidgetManager.getAppWidgetIds(new ComponentName(context, BudgetWidgetMedium.class));
            if (mediumIds.length > 0) {
                Intent intent = new Intent(context, BudgetWidgetMedium.class);
                intent.setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE);
                intent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, mediumIds);
                context.sendBroadcast(intent);
            }
            
            // Update Daily Widget
            int[] dailyIds = appWidgetManager.getAppWidgetIds(new ComponentName(context, BudgetWidgetDaily.class));
            if (dailyIds.length > 0) {
                Intent intent = new Intent(context, BudgetWidgetDaily.class);
                intent.setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE);
                intent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, dailyIds);
                context.sendBroadcast(intent);
            }

            // Update Transactions Widget
            int[] transIds = appWidgetManager.getAppWidgetIds(new ComponentName(context, BudgetWidgetTransactions.class));
            if (transIds.length > 0) {
                Intent intent = new Intent(context, BudgetWidgetTransactions.class);
                intent.setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE);
                intent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, transIds);
                context.sendBroadcast(intent);
            }

            // Update Categories Widget
            int[] catIds = appWidgetManager.getAppWidgetIds(new ComponentName(context, BudgetWidgetCategories.class));
            if (catIds.length > 0) {
                Intent intent = new Intent(context, BudgetWidgetCategories.class);
                intent.setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE);
                intent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, catIds);
                context.sendBroadcast(intent);
            }

            // Update Savings Widget
            int[] savingsIds = appWidgetManager.getAppWidgetIds(new ComponentName(context, BudgetWidgetSavings.class));
            if (savingsIds.length > 0) {
                Intent intent = new Intent(context, BudgetWidgetSavings.class);
                intent.setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE);
                intent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, savingsIds);
                context.sendBroadcast(intent);
            }

            call.resolve();
        } catch (Exception e) {
            call.reject("Failed to update widget data", e);
        }
    }

    @PluginMethod
    public void checkShortcut(PluginCall call) {
        Intent intent = getActivity().getIntent();
        if (intent != null && intent.hasExtra("shortcut")) {
            String shortcut = intent.getStringExtra("shortcut");
            intent.removeExtra("shortcut");
            JSObject ret = new JSObject();
            ret.put("shortcut", shortcut);
            call.resolve(ret);
        } else {
            call.resolve();
        }
    }
}
