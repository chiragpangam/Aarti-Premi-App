# Aarti App: setting up the new version

Do the steps in order. If any step shows something different from what is written, stop and send me a screenshot.

## 1. Save your current app (so you can go back)

In the Android Studio Terminal, one line at a time:

```
git add .
git commit -m "My current work"
git checkout -b final-version
```

"nothing to commit" is fine. You are now on a separate copy called `final-version`.

## 2. Copy the new files in

1. Stop the app (red square).
2. In Windows Explorer, right-click `aarti_final.zip` and choose **Extract All...**
3. In the destination box, type your project folder:
   `C:\chirag\flutter_projects\flutter_learninig\flutter_application_1`
4. Click **Extract** and choose **Replace the files in the destination**.

Your Aartis are safe: `lib/data/aarti_data.dart` and `lib/models/` are not in the zip.

## 3. Add one package

```
flutter pub add wakelock_plus
```

It keeps the screen on while an Aarti is open.

## 4. Edit one Android file (needed for the release APK)

Open `android/app/src/main/AndroidManifest.xml`.

- Add this line **just above** the line that starts with `<application`:

```
<uses-permission android:name="android.permission.INTERNET"/>
```

- In the `<application` block, change `android:label="flutter_application_1"` to `android:label="Aarti App"`.

Without the first line, the app works while you develop but the installed APK cannot reach the internet.

## 5. Turn on anonymous sign-ins in Supabase

Check the project is not paused. Then open **Authentication > Sign In / Providers**, switch on **Allow anonymous sign-ins**, and save.

There is no login screen. The app uses this only to remember which phone owns a room.

## 6. Check and run

```
flutter analyze
flutter test
flutter run
```

`flutter analyze` should show no errors (the `print` note from `dart_lesson_1.dart` is fine). `flutter test` should end with "All tests passed".

## 7. Test it

Use the emulator as host and Chrome or a second phone as member.

- [ ] Tap a heart: it turns red, and the Aarti is in **Favorites**.
- [ ] Search (top right) finds an Aarti.
- [ ] **Group Aarti > Create group** opens your host screen with the code.
- [ ] A member joins and sees the same Aarti.
- [ ] Next and Previous move the member too.
- [ ] Start a sequence: the member follows your order.
- [ ] Member presses back: Home shows **Rejoin group**.
- [ ] Host ends the group: the member is sent to Home.
- [ ] Close and reopen the app: favorites and sequences are still there.

## 8. Keep it or go back

**To go back to your old app:**

```
git add .
git commit -m "Trying the final version"
git checkout main
flutter pub get
```

**To keep the new one:**

```
git add .
git commit -m "Final version"
git checkout main
git merge final-version
git push
```

## 9. Protect the database (only after you decide to keep it)

The old app **cannot create rooms** once these rules are on, so do this last.

1. Open `supabase/security.sql`.
2. In Supabase, open **SQL Editor > New query**.
3. Run **STEP A** by itself and save a copy of the result.
4. Run **STEP B** (from `begin;` to `commit;`).
5. Create a new group and test Next and End group again.

Groups created before this cannot be changed any more. Just tap **End group** on them, and delete old rows in the Table Editor.

## 10. Offline mode (test on two real phones)

Emulators cannot reach each other, so this needs real phones.

1. Host: turn on the phone's hotspot (or put everyone on one Wi-Fi router).
2. Members: connect to that Wi-Fi. If the phone says "no internet", stay connected anyway.
3. Host: **Group Aarti > Host offline group**. An address like `192.168.x.x` appears.
4. Members: **Group Aarti**, type that address, then **Join offline group**.

- Keep the app open on the host phone.
- If a member cannot connect, turn off mobile data on that phone.
- Phone hotspots often allow only about 10 devices (it varies). For a bigger group, use a Wi-Fi router. It does not need internet.

## 11. Make the APK to share

```
flutter build apk --release
```

The file is `build\app\outputs\flutter-apk\app-release.apk`. Send it to Android users. Their phone will ask them to allow installing from that app.

This APK is signed with a test key, which is fine for family and friends. The Play Store needs your own key. iPhone needs a Mac (and a line in `ios/Runner/Info.plist` for offline mode): ask me when you get there.

## Adding more Aartis

Open `lib/data/aarti_data.dart`, copy one `Aarti( ... ),` block and change it:

- `id`: new and unique, for example `lavthavati`
- `category`: exactly one of the category names
- `lyrics`: paste between the `'''` marks (Marathi script works)

Then run `flutter test`. It catches a repeated id or a misspelled category.

Your current list has parts of Sukhkarta Dukhharta split into several entries. Replace them with full text from an Aarti book you trust.
