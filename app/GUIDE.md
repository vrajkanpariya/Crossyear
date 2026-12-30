# Crossyear: from this folder to the App Store and Google Play

Everything in this folder is ready to build. The steps below are the only parts that must happen on your Mac, in your own Apple and Google accounts.

## 0. One-time setup on your Mac (about 30 minutes)

1. Install **Xcode** from the Mac App Store. Open it once and accept the extra components.
2. Install **Android Studio** from developer.android.com/studio.
3. Install **Node.js LTS** from nodejs.org.
4. Unzip this folder, open Terminal in it, and run:
   ```
   npm install
   npx cap sync
   ```

## 1. Developer accounts

| Store | Cost | Notes |
|---|---|---|
| Apple Developer Program | $99 per year | developer.apple.com/programs. Approval takes 1–2 days. |
| Google Play Console | $25 one-time | play.google.com/console. A new personal account must run a closed test with **12 testers for 14 days** before it can publish publicly. |

## 2. Update the website first (Cloudflare)

The website now has the same improvements, plus `privacy.html` and `support.html`, which both stores require.

1. Open the Cloudflare dashboard and go to **Workers & Pages → crossday → Create deployment**.
2. Upload `crossday-web-v2.zip`.
3. Check that https://crossyear.com/privacy.html and https://crossyear.com/support.html open.

**Before you upload:** open `support.html` and replace `SUPPORT_EMAIL` with the email address you want users to write to. A separate address such as crossday.help@gmail.com works well. Do the same in `www/support.html`.

## 3. iPhone (Xcode)

1. Run `npx cap open ios`.
2. Click **App** in the left sidebar, then the **App** target, then **Signing & Capabilities**:
   - Under **Team**, choose your Apple Developer account.
   - The Bundle Identifier must stay `com.kanpariya.crossyear`.
   - Click **+ Capability**, choose **App Groups**, and tick `group.com.kanpariya.crossyear`. Click **+** if it isn't listed yet.
3. **Add the home-screen widget:**
   1. Choose **File → New → Target → Widget Extension**.
   2. Name it `CrossdayWidget`. Untick "Include Live Activity" and "Include Configuration App Intent". Click Finish, then **Activate**.
   3. Xcode creates a `CrossdayWidget` folder. Delete the Swift files inside it, then drag in `ios/CrossdayWidget/CrossdayWidget.swift` from this folder. Tick only the **CrossdayWidgetExtension** target.
   4. Select the **CrossdayWidgetExtension** target → Signing & Capabilities. Set the same Team, add **App Groups**, and tick `group.com.kanpariya.crossyear`.
   5. Under **General**, set Minimum Deployments to **iOS 15.0**.
4. **Test on your phone:**
   1. Plug in your iPhone and pick it at the top of Xcode.
   2. Press ▶.
   3. On the phone, turn on Settings → Privacy & Security → Developer Mode if asked.
5. **Upload to the App Store:**
   1. Choose **Product → Archive**.
   2. In the Organizer, choose **Distribute App → App Store Connect → Upload**.
6. **Set up the listing** in appstoreconnect.apple.com:
   - Choose **My Apps → + → New App**.
   - Name: **Crossyear**. Bundle ID: com.kanpariya.crossyear. SKU: crossday1.
   - Fill in the listing using the text below.
   - App Privacy: choose **Data collected: Email address, User content**. Both are *linked to the user* and used *for app functionality* only, with *no tracking*.
   - Screenshots: run the app in the iPhone 16 Pro Max simulator and press ⌘S on each screen. You need at least 3. Good choices are the Year grid, the Month view and Settings.
   - Choose your build and click **Submit for Review**.

## 4. Android (Android Studio)

1. Run `npx cap open android` and wait for Gradle to finish.
2. **Test:** plug in your phone with USB debugging on, then press ▶. To add the widget, long-press the home screen, tap Widgets and find Crossyear.
3. **Build the release:**
   1. Choose **Build → Generate Signed App Bundle / APK → Android App Bundle**.
   2. Create a new keystore.
   3. **Back up the keystore file and its password somewhere safe.** You can never update the app without it.
   4. Choose **release**. This creates `app-release.aab`.
4. **Set up the listing** in the Play Console:
   1. Choose **Create app**, name it Crossyear, and pick "App" and "Free".
   2. Upload the `.aab` under **Testing → Closed testing** first, with your 12 testers.
   3. Fill in the store listing using the text below. You also need the 512×512 icon (`assets/icon-only.png`) and a 1024×500 feature graphic (`store/feature-graphic.png`).
   4. Data safety: you collect email and user content, it's encrypted in transit, and users can request deletion in the app.
   5. Privacy policy URL: https://crossyear.com/privacy.html

## 5. Store listing text

- **Name:** Crossyear
- **Subtitle (iOS, 30 characters max):** Cross off the days you show up
- **Short description (Play, 80 characters max):** A minimal year-grid journal. Log a habit, cross off the day, watch the year fill.
- **Description:**

  > Crossyear turns your year into one simple grid. Every time you run, read, train or practise, cross off the day and watch the year fill in red.
  >
  > • A whole year on one screen, with every activity in its own grid
  > • A month calendar for each activity, plus streaks
  > • Log in one tap; press and hold to rename or edit
  > • Daily reminder at your time, which stays quiet once you've logged
  > • Home-screen and lock-screen widgets
  > • Works offline and syncs across iPhone, Android and the web
  > • Light and dark themes, with your own signature colour
  > • Export everything to CSV, or delete your account at any time
  >
  > No ads. No tracking. Just show up and cross it off.

- **Keywords (iOS):** habit,tracker,journal,streak,year,grid,routine,goals,bullet journal,daily
- **Category:** Health & Fitness (secondary category: Productivity)
- **Support URL:** https://crossyear.com/support.html
- **Privacy URL:** https://crossyear.com/privacy.html
- **Age rating:** 4+ / Everyone

## 6. Releasing an update later

1. Edit `www/index.html`.
2. Run `npx cap sync`.
3. Raise the version number:
   - Xcode: General → Version / Build
   - Android: `android/app/build.gradle` → `versionCode` + `versionName`
4. Archive and upload the new build as before.
5. Copy `www/index.html` into the website folder and redeploy it.

## What's in the app

- **Sync and offline:**
  - Your account syncs live between phone, web and tablet.
  - The app opens instantly from the copy saved on the device.
  - It works fully offline, and changes sync automatically once you're back online.
- **Reminders, widgets and feedback:**
  - Daily reminder notifications at the time you choose. They skip a day once everything is logged, and tapping one opens Today.
  - Home-screen widgets on iOS and Android, plus lock-screen widgets on iOS. They show your streak, today's status, and the week or month, and tapping one opens the app.
  - Haptic feedback when you log a day.
- **Phone fit:**
  - Supports notched phones and safe areas.
  - The status bar matches the theme.
  - The Android back button works as expected.
  - The app is locked to portrait.
- **Data and account:**
  - CSV export through the share sheet.
  - Delete account inside the app, as both stores require. It removes the account and all its data on the server.
- **Store requirements already handled:**
  - Privacy manifest (iOS) and the encryption declaration.
  - App icons, splash screens and the notification icon.
