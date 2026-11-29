# GeoTag Capture — SSW3401 Lab Task 1

A Flutter mobile application demonstrating **responsive UI design**, **Camera & GPS hardware integration with graceful permission handling**, **offline-ready local caching via `SharedPreferences`**, and an **automated CI/CD pipeline deploying Android APKs to Firebase App Distribution via GitHub Actions**.

## Architecture (Layered MVVM)
- `lib/models/geo_photo_record.dart`: Immutable model for photo path, GPS coordinates, accuracy, timestamp, location status, and cloud-sync status.
- `lib/services/local_cache_service.dart`: Copies captured camera images to persistent storage (`path_provider`) and caches metadata in `SharedPreferences`.
- `lib/services/location_service.dart`: Wraps `geolocator` with explicit permission checks (`serviceDisabled`, `denied`, `deniedForever`), timeout handling, and offline/indoor `getLastKnownPosition()` fallback.
- `lib/viewmodels/geo_capture_view_model.dart`: Coordinates camera capture, GPS tagging, live tracking streams (`StreamSubscription` cleaned up in `dispose()`), and startup cache restoration.
- `lib/screens/geo_capture_home_page.dart` & `lib/widgets/`: Responsive layout (`Row`, `Column`, `Container`, `Image`, `ElevatedButton`, `LayoutBuilder`) with zero overflow errors across compact phones and wide screens.

---

## CI/CD Setup Guide (GitHub Actions → Firebase App Distribution)

### Step 1: Configure Firebase App Distribution
1. Go to [Firebase Console](https://console.firebase.google.com/) and create (or select) a project.
2. Click **Add app → Android** and enter the exact Android package name:
   ```
   com.upm.ssw3401.ssw3401_lab1_geotag
   ```
3. Copy your **Firebase App ID** from **Project Settings → Your apps → App ID** (format: `1:1234567890:android:abcdef1234567890`).
4. In the left menu, open **Release & Monitor → App Distribution** and click **Get started**.
5. Open the **Testers & Groups** tab, create a group named **`testers`**, and add your email address.

### Step 2: Create a Service Account Credential (DevSecOps)
1. In Firebase Console, go to **Project Settings → Service accounts**.
2. Click **Manage service account permissions** (opens Google Cloud IAM) or **Generate new private key** to download a JSON credential file.
3. Ensure the service account has the **`Firebase App Distribution Admin`** role in Google Cloud IAM.
4. **Never commit this JSON file to Git** (already excluded in `.gitignore`).

### Step 3: Add GitHub Repository Secrets
1. Create a new GitHub repository and open **Settings → Secrets and variables → Actions → New repository secret**.
2. Add these two secrets:
   - `FIREBASE_APP_ID`: your Android App ID from Step 1.
   - `FIREBASE_CREDENTIAL_FILE_CONTENT`: paste the **entire contents** of the Service Account JSON file from Step 2.

### Step 4: Push to `main` Branch
```bash
git remote add origin https://github.com/<your-username>/<your-repo-name>.git
git branch -M main
git push -u origin main
```
Every push to `main` automatically runs:
`flutter pub get` → `flutter analyze` → `flutter test` → `flutter build apk --release` → **Firebase App Distribution** upload to the `testers` group.

---

## Verification Checklist
1. **UI**: Responsive layout using `Row`, `Column`, `Container`, `Image`, and `Button` widgets with zero RenderFlex overflow errors.
2. **Sensors & Permissions**: Requests Camera and Location permissions; denying location permission does not crash the app, displays clear recovery buttons (`Retry Permission` / `Open App Settings`), and still safely caches the captured photo.
3. **Local Caching (Offline Test)**: Turn off device internet, capture a photo, force-close the app completely, and reopen it — the last captured photo and GPS coordinates automatically reload from `SharedPreferences`.
4. **CI/CD**: Push a commit to `main`, verify the green GitHub Actions run, and confirm the new APK appears in the Firebase App Distribution dashboard.
