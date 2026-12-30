package com.kanpariya.crossday;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.Context;
import android.content.Intent;
import android.view.View;
import android.widget.RemoteViews;
import org.json.JSONArray;
import org.json.JSONObject;

/** Home-screen widget: first activity's name, streak, today status and this week. */
public class CrossdayWidgetProvider extends AppWidgetProvider {
    static final String PREFS = "crossday_widget";
    static final String KEY = "widget";
    private static final int[] CELLS = {R.id.w_d0, R.id.w_d1, R.id.w_d2, R.id.w_d3, R.id.w_d4, R.id.w_d5, R.id.w_d6};

    @Override
    public void onUpdate(Context ctx, AppWidgetManager mgr, int[] ids) {
        for (int id : ids) mgr.updateAppWidget(id, build(ctx));
    }

    static RemoteViews build(Context ctx) {
        RemoteViews v = new RemoteViews(ctx.getPackageName(), R.layout.widget_crossday);
        Intent open = new Intent(ctx, MainActivity.class);
        open.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent pi = PendingIntent.getActivity(ctx, 0, open,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        v.setOnClickPendingIntent(R.id.w_root, pi);

        String raw = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null);
        try {
            JSONObject d = raw == null ? null : new JSONObject(raw);
            JSONArray acts = d == null ? null : d.optJSONArray("activities");
            if (d == null || !d.optBoolean("signedIn", false)) {
                empty(v, "Open Crossyear and sign in");
            } else if (acts == null || acts.length() == 0) {
                empty(v, "Add your first activity");
            } else {
                JSONObject a = acts.getJSONObject(0);
                int streak = a.optInt("streak", 0);
                v.setViewVisibility(R.id.w_week, View.VISIBLE);
                v.setViewVisibility(R.id.w_streak_row, View.VISIBLE);
                v.setTextViewText(R.id.w_name, a.optString("name", "Crossyear"));
                v.setTextViewText(R.id.w_streak, String.valueOf(streak));
                v.setTextViewText(R.id.w_streak_label, streak == 1 ? "day streak" : "days streak");
                v.setTextViewText(R.id.w_status, a.optBoolean("today") ? "Crossed off today" : "Not logged yet");
                JSONArray week = a.optJSONArray("week");
                for (int i = 0; i < 7; i++) {
                    int s = week != null && i < week.length() ? week.optInt(i, 0) : 0;
                    v.setImageViewResource(CELLS[i], s == 1 ? R.drawable.w_cell_done
                            : (s == -1 ? R.drawable.w_cell_future : R.drawable.w_cell_empty));
                }
            }
        } catch (Exception e) {
            empty(v, "Open Crossyear");
        }
        return v;
    }

    private static void empty(RemoteViews v, String msg) {
        v.setTextViewText(R.id.w_name, "Crossyear");
        v.setTextViewText(R.id.w_status, msg);
        v.setViewVisibility(R.id.w_streak_row, View.GONE);
        v.setViewVisibility(R.id.w_week, View.GONE);
    }
}
