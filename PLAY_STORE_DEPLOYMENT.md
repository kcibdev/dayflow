# Google Play Store Deployment Guide for DayFlow

This guide contains everything you need to build, sign, and publish **DayFlow** (`com.kcib.dayflow`) to the Google Play Store.

---

## 📋 Table of Contents
1. [Step 1: Generate Release Keystore](#step-1-generate-release-keystore)
2. [Step 2: Configure `key.properties`](#step-2-configure-keyproperties)
3. [Step 3: Build Release Android App Bundle (.aab)](#step-3-build-release-android-app-bundle-aab)
4. [Step 4: Google Play Store Listing Copy](#step-4-google-play-store-listing-copy)
5. [Step 5: Google Play Console - Data Safety Questionnaire](#step-5-google-play-console---data-safety-questionnaire)
6. [Step 6: Google Play Console - Content Rating (IARC)](#step-6-google-play-console---content-rating-iarc)
7. [Step 7: Privacy Policy URL Requirement](#step-7-privacy-policy-url-requirement)
8. [Step 8: Upload & Release](#step-8-upload--release)

---

## Step 1: Generate Release Keystore

Run the following command in your terminal to generate an upload keystore. You can run this from anywhere (such as inside the `android/` directory or your user home directory):

```bash
keytool -genkey -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

You will be prompted for:
- A keystore password (choose a strong password and save it in your password manager)
- Your name, organization, city, state, country code
- Key password confirmation (press Enter to use the same password)

> [!CAUTION]
> **Backup your keystore and passwords**: If you lose your keystore file or passwords, you cannot update your app on the Google Play Store without contacting Google Play Developer Support. Keep `upload-keystore.jks` in a secure backup location.

---

## Step 2: Configure `key.properties`

Create a file named `android/key.properties` (or copy from `android/key.properties.example`):

```properties
storePassword=YOUR_KEYSTORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```

> [!NOTE]
> - If `upload-keystore.jks` is placed directly in the `android/` folder, set `storeFile=upload-keystore.jks`.
> - If placed in `android/app/`, set `storeFile=app/upload-keystore.jks`.
> - You can also specify an absolute path (e.g. `storeFile=/Users/kelechi/keystores/upload-keystore.jks`).
> - `key.properties` and `*.jks` are already added to `.gitignore` to prevent accidental commits.

---

## Step 3: Build Release Android App Bundle (.aab)

Google Play Store requires an **Android App Bundle (.aab)** for new applications.

Run the following command in the project root:

```bash
flutter build appbundle --release
```

Or with code obfuscation and debug symbol generation (recommended for production):

```bash
flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols
```

The resulting release bundle will be located at:
```
build/app/outputs/bundle/release/app-release.aab
```

---

## Step 4: Google Play Store Listing Copy

### 🏷️ App Title (Max 30 characters)
```
DayFlow: Daily Routine Planner
```

### 📝 Short Description (Max 80 characters)
```
Minimalist, offline-first daily routine & task planner with smart statistics.
```

### 📄 Full Description (Formatted for Google Play)
```
Plan your day, see it flow.

DayFlow is a minimalist, privacy-first daily routine and task planner designed to help you stay organized, build consistent habits, and track your daily productivity without noise or clutter.

Whether you're organizing work goals, personal routines, fitness habits, or daily errands, DayFlow gives you clarity and structure from morning to evening.

✨ KEY FEATURES:

📅 Intuitive Daily Timeline
• View and organize your day with an elegant, color-coded interface.
• Categorize tasks (Work, Health, Personal, Learning, and Custom categories).
• Set start and end times to visualize your day effortlessly.

📊 Smart Productivity Insights & Streaks
• Track completion percentages and build daily momentum.
• Measure your productivity score based on consistency and on-time completions.
• Analyze weekly trends with dynamic completion and category distribution charts.

🔒 100% Offline & Private
• All your data stays strictly on your device in a secure local database.
• No account registration, logins, or cloud tracking.
• Zero telemetry, zero analytics tracking, and zero ads.

🔄 Complete Data Control (Backup & Restore)
• Export your full schedule and categories to a JSON backup at any time.
• Import and merge previous backups seamlessly whenever you switch devices.

🎨 Modern & Accessible Design
• Adaptive Dark and Light themes with dynamic system switching.
• High-contrast accessible color options for optimal readability.
• Distraction-free interface designed for daily focus and peace of mind.

Start planning with intention. Download DayFlow today and take control of your day!
```

---

## Step 5: Google Play Console - Data Safety Questionnaire

When filling out the **Data Safety** section in Google Play Console, use the following answers:

| Question | Answer |
| :--- | :--- |
| **Does your app collect or share any of the required user data types?** | **No** |
| **Is all user data collected by your app encrypted in transit?** | **N/A** (No data collected or transmitted) |
| **Do you provide a way for users to request that their data is deleted?** | **Yes** (Users can delete tasks/categories in-app or clear app data / uninstall the app) |

---

## Step 6: Google Play Console - Content Rating (IARC)

Fill out the IARC questionnaire in Google Play Console:

| Category | Answer |
| :--- | :--- |
| **App Category** | Utility, Productivity, or Other |
| **Violence, Sexual Content, Profanity** | No |
| **Controlled Substances (Alcohol, Drugs, Tobacco)** | No |
| **User Interaction / Chat / Social Features** | No |
| **Shares Physical Location** | No |
| **Purchases Digital Goods** | No |

**Expected Rating**: **Everyone / PEGI 3** (suitable for all audiences).

---

## Step 7: Privacy Policy URL Requirement

Google Play requires a public URL for your Privacy Policy.

1. You can host the provided [PRIVACY_POLICY.md](file:///Users/kelechi/Developer/Flutter/dayflow/PRIVACY_POLICY.md) on:
   - **GitHub Pages** (free): `https://<your-username>.github.io/dayflow/privacy`
   - **GitHub Gist / Repository Raw**: `https://raw.githubusercontent.com/.../PRIVACY_POLICY.md`
   - **Notion Public Page** or your personal website.
2. Enter the URL in Google Play Console under:
   `App content > Privacy policy > Privacy Policy URL`.

---

## Step 8: Upload & Release

1. Go to [Google Play Console](https://play.google.com/console).
2. Create a new app:
   - App Name: `DayFlow: Daily Routine Planner`
   - Default Language: `English (United States)`
   - App or game: `App`
   - Free or paid: `Free`
3. Complete the **Set up your app** tasks:
   - Privacy Policy URL
   - App Access: `All functionality is available without special access`
   - Ads: `No, my app does not contain ads`
   - Content Rating questionnaire
   - Target Audience: `18 and over` (or `13+`)
   - Data Safety questionnaire
4. Set up your **Store Listing**:
   - Add App Title, Short Description, and Full Description (from Step 4).
   - **App Icon**: `assets/icon/app_icon.png` (512x512 PNG).
   - **Feature Graphic**: `assets/feature_graphic.png` (1024x500 PNG).
   - **Phone Screenshots (Option A - Showcase Marketing Slides)**:
     - `assets/playstore_slide_1.png` (1080x1920, 9:16)
     - `assets/playstore_slide_2.png` (1080x1920, 9:16)
     - `assets/playstore_slide_3.png` (1080x1920, 9:16)
     - `assets/playstore_slide_4.png` (1080x1920, 9:16)
   - **Phone Screenshots (Option B - Clean Direct App Screens)**:
     - `assets/Screenshot_1788172595.png` (1080x1920, 9:16)
     - `assets/Screenshot_1788172600.png` (1080x1920, 9:16)
     - `assets/Screenshot_1788172609.png` (1080x1920, 9:16)
     - `assets/Screenshot_1788172616.png` (1080x1920, 9:16)
5. Create a release under **Testing > Internal testing** (or Production):
   - Upload `build/app/outputs/bundle/release/app-release.aab`.
   - Add Release notes (e.g. `Initial release of DayFlow - Smart Daily Planner`).
   - Review and rollout!
