# LUXORA – Real Estate App (Flutter + Firebase)

LUXORA is a real-estate mobile/web application built with **Flutter**.
It contains two applications in one project:

| Side | Who uses it | How to open it |
|------|-------------|----------------|
| **Customer app** | Buyers / renters | Opens by default |
| **Admin app** | Agency administrator | Type the **admin username** (not an email) on the Login page |

**Customer features:** browse and search properties, filters and sorting, favorites (swipe to remove), property details with image/video, book a visit, my bookings, messages to the agency, notifications, edit profile, register / login / continue as guest.

**Admin features:** dashboard with statistics and charts, add / edit / delete properties (photo upload), manage bookings (confirm / cancel), chat with customers, customers list and details, admin profile, settings.

**Cloud services used** (already configured in the code, nothing to set up):
- **Firebase Cloud Firestore** – database (project `luxora-116ce`)
- **Cloudinary** – property photo upload (cloud `vsggtx0j`)

> ⚠️ **An internet connection is required** to run the app.

---

## 1. Requirements

| Tool | Version |
|------|---------|
| Flutter SDK | 3.x stable (Dart 3 or newer) – check with `flutter --version` |
| A device to run on | **Google Chrome** (easiest), or an Android emulator / phone |
| Internet | Required (Firebase + Cloudinary) |

Tested with: **Flutter ____ / Dart ____** *(student: write the output of `flutter --version` here)*

Check that your computer is ready:

```bash
flutter doctor
```

---

## 2. Run the app (full project folder)

If you received the **complete project folder** (it contains `pubspec.yaml`, `assets/`, `lib/`):

```bash
# 1. open a terminal inside the project folder
cd luxora

# 2. download the packages
flutter pub get

# 3. run in Chrome (recommended)
flutter run -d chrome
```

To run on an Android emulator or phone instead:

```bash
flutter devices          # shows the available devices
flutter run -d <device-id>
```

---

## 3. Run the app (only the `lib` folder was received)

If the submission contains only the `lib/` folder, build the project around it:

**Step 1 – Create an empty Flutter project**

```bash
flutter create luxora
cd luxora
```

**Step 2 – Replace the `lib` folder**

Delete the generated `luxora/lib` folder and copy the submitted `lib` folder in its place.
(Folder layout must be: `lib/main.dart`, `lib/admin/`, `lib/core/`, `lib/model/`, `lib/pages/`, `lib/services/`, `lib/tabs/`, `lib/firebase_options.dart`.)

**Step 3 – Add the required packages**

```bash
flutter pub add firebase_core cloud_firestore crypto video_player shared_preferences image_picker http
```

**Step 4 – Add the assets**

Copy the `assets` folder (with the images and videos) into the project root, so you have:

```
luxora/
├── assets/
│   ├── Images/   a1.jpg a2.jpg a3.jpg a4.jpg  logowb.jpg  photo.jpg  pic5.png
│   │             features1.png features2.png features3.png  (and any property pictures)
│   └── Videos/   v1.mp4  vid2.mp4  vid4.mp4
├── lib/
└── pubspec.yaml
```

Then open `pubspec.yaml` and declare the assets inside the `flutter:` section
(keep the indentation exactly like this – two spaces):

```yaml
flutter:
  uses-material-design: true

  assets:
    - assets/Images/
    - assets/Videos/
```

**Step 5 – Get packages and run**

```bash
flutter pub get
flutter run -d chrome
```

---

## 4. Login details

### Admin
On the **Login** page type the admin **username** in the first field (the one labeled for email) and the password in the second:

| Username | Password |
|----------|----------|
| `admin` | `123456` |

- The username must **not** contain `@`, otherwise the app treats it as a customer email.
- The first time the app runs, this admin account is **created automatically** in the database if none exists.
- After logging in, the admin dashboard opens. Use **Logout** in the sidebar to return.

### Customer
Press **Create Account** on the Login page and register with any name, email, phone and password (5 fields), then log in with that email and password.
You can also press **Continue as Guest** to browse without an account (booking, favorites and messages ask the guest to log in).

---

## 5. Quick test walkthrough (about 5 minutes)

1. **Admin:** log in as `admin` / `123456` → open **Properties** → press **Add Property** → fill the form, upload a photo, save.
2. Press **Logout** (admin sidebar).
3. **Customer:** register a new account and log in.
4. Open **Home** or **Discover** → the property added by the admin appears → tap it.
5. Press **Favorite** (heart) → see it under the **Favorites** tab.
6. Press **Book a Visit** → choose a date and time → **Book Visit**.
7. Press **Contact** (Home → contact button) and send a message.
8. Log out, log in as `admin` again → **Bookings** (confirm or cancel the visit) and **Messages** (reply to the customer in real time).

---

## 6. Troubleshooting

| Problem | Solution |
|---------|----------|
| `flutter: command not found` | Install Flutter from https://docs.flutter.dev/get-started/install and restart the terminal |
| Errors about missing packages | Run `flutter pub get` (and the `flutter pub add ...` command from Step 3 if `pubspec.yaml` was created fresh) |
| Images or videos do not show / "Unable to load asset" | Check that the `assets/Images/` and `assets/Videos/` folders exist and are declared in `pubspec.yaml`, then stop the app and run it again (a hot reload is not enough) |
| App shows no data / "permission-denied" | Check the internet connection. Firestore rules for project `luxora-116ce` must allow read/write (see the note below) |
| Admin login does not work | Use the username `admin` (no `@`), password `123456`. Make sure the device is online |
| Android build fails with a `minSdkVersion` error | In `android/app/build.gradle` (or `build.gradle.kts`) set `minSdk = 23` (or `minSdkVersion 23`) |
| Build is slow the first time | Normal – the first Android/Web build downloads many files; later runs are fast |
| Running on Linux desktop | Not supported (Firebase is configured for Web, Android, iOS, macOS and Windows). Use Chrome |
| Strange errors after changing Flutter version | Run `flutter clean`, then `flutter pub get`, then run again |

> **Note about the database:** the app connects to the student's Firebase project (`luxora-116ce`). If the database rules were set to *test mode*, they stop allowing access after the test period ends. If data does not load, the student can renew the rules in the Firebase Console → Firestore Database → Rules.

---

## 7. Project structure

```
lib/
├── main.dart                     App entry point, MaterialApp, AppShell (4 tabs + bottom navigation)
├── firebase_options.dart         Firebase configuration (generated by FlutterFire)
├── core/
│   ├── app_state.dart            Customer state (login, favorites, bookings, notifications)
│   └── core.dart                 Colors, shared widgets, image / video helpers
├── model/
│   └── models.dart               Customer-side data models
├── services/
│   └── firestore_service.dart    All Firestore code of the customer app
├── tabs/
│   ├── home_tab.dart             Home tab
│   ├── browse_tabs.dart          Discover and Favorites tabs
│   └── account_tab.dart          Account tab, Edit Profile, Notifications, My Messages
├── pages/
│   ├── auth_pages.dart           Login and Register (also opens the admin app)
│   ├── property_pages.dart       Property cards, property details, contact form
│   └── booking_pages.dart        Book a visit and My Bookings
└── admin/
    ├── shell.dart                Admin layout: sidebar, top bar, page switcher
    ├── store.dart                Admin state
    ├── services.dart             Firestore + Cloudinary code of the admin app
    ├── models.dart               Admin-side data models
    ├── core.dart                 Admin shared widgets and colors
    ├── dashboard_page.dart       Statistics and charts
    ├── properties_page.dart      Manage properties + add / edit form
    ├── bookings_page.dart        Manage visit requests
    ├── messages_page.dart        Chat with customers
    ├── customers_page.dart       Customers list and details
    └── account_pages.dart        Admin profile and settings
```


## Google Sign-In

The Login and Register pages have a **Continue with Google** button. It uses Firebase Authentication (Google provider is enabled in the project).

**How to test it (recommended: Chrome)**

```bash
flutter run -d chrome
```

1. Open **Account → Log In** (or **Create Account**).
2. Press **Continue with Google** and choose any Google account in the pop-up.
3. You are logged in as a customer. A customer account is created automatically the first time, using the name and email of the Google account.

**Android note (SHA fingerprint)**

On Android, Google sign-in only works on computers whose **SHA-1 / SHA-256 fingerprint** is registered in the Firebase project (Firebase Console → Project settings → Your apps → Android app → *Add fingerprint*). The project has the student's fingerprint only, so on a different computer the Google button may show an error such as `Google sign-in failed (...)`.

- **Easiest:** test Google sign-in in **Chrome** (no fingerprint needed), or use the normal **email + password** login, which works on every device.
- **To use Google sign-in on your own Android emulator/phone:** get your fingerprint with the command below and send the `SHA1` and `SHA256` lines to the student, who adds them in Firebase.

Windows (Command Prompt):

```bash
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

Mac / Linux:

```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
```

**Google sign-in troubleshooting**

| Problem | Solution |
|---------|----------|
| Message "Google sign-in was cancelled." | The pop-up was closed. Press the button again |
| Pop-up is blocked in Chrome | Allow pop-ups for `localhost`, then try again |
| Error mentioning an unauthorized domain | Firebase Console → Authentication → Settings → Authorized domains → make sure `localhost` is listed |
| Error on Android only | The fingerprint of this computer is not registered (see the Android note above). Use Chrome or email login |

**Firestore collections used:** `admins`, `users`, `properties`, `bookings`, `conversations`, `messages`, `notifications`.

**Main packages:** `firebase_core`, `cloud_firestore`, `crypto` (salted SHA-256 password hashing), `shared_preferences` (remember me), `video_player`, `image_picker`, `http` (Cloudinary upload).

---

Made by: **Salwa Akmabruk Mansour **   | Supervisor: **Dr.Nasrin alshgi**
