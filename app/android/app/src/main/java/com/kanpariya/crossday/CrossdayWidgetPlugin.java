package com.kanpariya.crossday;

import android.appwidget.AppWidgetManager;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

/** Receives the widget summary from the app and refreshes the home-screen widgets. */
@CapacitorPlugin(name = "CrossdayWidget")
public class CrossdayWidgetPlugin extends Plugin {
    @PluginMethod
    public void update(PluginCall call) {
        String data = call.getString("data", "{}");
        Context ctx = getContext();
        ctx.getSharedPreferences(CrossdayWidgetProvider.PREFS, Context.MODE_PRIVATE)
           .edit().putString(CrossdayWidgetProvider.KEY, data).apply();
        AppWidgetManager mgr = AppWidgetManager.getInstance(ctx);
        int[] ids = mgr.getAppWidgetIds(new ComponentName(ctx, CrossdayWidgetProvider.class));
        if (ids.length > 0) {
            Intent i = new Intent(ctx, CrossdayWidgetProvider.class);
            i.setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE);
            i.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids);
            ctx.sendBroadcast(i);
        }
        call.resolve();
    }
}
