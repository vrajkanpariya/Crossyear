# Crossyear

A calm year-grid habit tracker: pick what you want to do more, and cross off every day you show up.
Live at **[crossyear.com](https://crossyear.com)**.

## Features

- **Year, Month and Stats views**: a 12-month grid of rounded day cells, an all-activities month view, and a Stats view with a ring of the whole year, monthly bars and a weekday rhythm.
- **Activity types**: done, number (with units like km, mi, kg, pages), duration and time.
- **Streaks** per activity, with a small red flame and milestone messages.
- **Targets** like "30 days by 31 Jan" or "100 km by summer", with what's left and the pace needed.
- **Honest logging**: today, or yesterday if you forgot. Older days are locked (enforced in the database).
- **AI coach** (Claude Haiku): describe a goal and get a suggested activity you can add in one tap.
- **Unit conversion** between km/mi, kg/lb, m/ft, L/ml, g/oz for already-logged entries.
- Welcome tour, year in review, undo, in-app feedback, reminders, CSV export, light and dark themes, offline outbox, sync across devices.

## Structure

```
web/                     The whole web app (single-file HTML/CSS/JS) and static pages
  index.html             The app
  support.html           Help & FAQ
  privacy.html           Privacy policy
  dashboard.html         Owner-only usage dashboard (data via owner-only RPC)
app/                     iPhone and Android app (Capacitor), bundle id com.kanpariya.crossyear
  www/                   The web app copied in for the phone builds
  ios/, android/         Native projects, including the home-screen widgets
  GUIDE.md               How to build, sign and publish the phone apps
supabase/
  migrations/            Database schema, row-level security, triggers and RPCs
  functions/coach/       Edge Function for the AI coach (calls the Anthropic API)
```

## Running it

- **Web:** it's static. Serve `web/` with any static host. Production runs on Cloudflare Pages (project `crossday`) with the custom domains `crossyear.com` and `www.crossyear.com`.
- **Phone apps:** in `app/`, run `npm install`, then `npx cap sync` and open `ios/App/App.xcworkspace` in Xcode or `android/` in Android Studio. See `app/GUIDE.md`.
- **Backend:** Supabase (auth, Postgres with row-level security, realtime, edge functions). Apply `supabase/migrations` in order.
- **AI coach:** deploy `supabase/functions/coach` and set the Edge Function secret `ANTHROPIC_API_KEY`. Each user gets 20 messages a day.

The Supabase key in `web/` is the publishable (browser) key; all data is protected by row-level security.
