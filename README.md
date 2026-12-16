# FitnessMate

A local-only Android fitness app:
- Local profile login (name + PIN), stored only on the phone
- Goal selection: Six Pack / Just Fit / General Fitness
- Camera workout screen: front camera + on-device pose detection draws a white
  skeleton line over your body and counts push-up reps automatically
- Walking screen: step counter using the phone's motion sensor
- History: all past sessions, stored only in local app storage
- Gujarati / Hindi / English language switcher

Nothing in this app talks to a server. There is no backend, no analytics, no
upload of any kind — everything (login, goal, history, language) lives only
in the app's local storage on your phone, and clears if you uninstall the app.

## How to get a real .apk from this source (no local Android Studio needed)

This repo includes `.github/workflows/build-apk.yml`, which uses GitHub's
free build servers (GitHub Actions) to compile a real, installable `.apk`
automatically every time this code is pushed.

### One-time setup
1. Create (or use) a GitHub repository — e.g. `FitnessTracker`.
2. Upload **all the files and folders in this package** to that repository,
   keeping the folder structure exactly as given (the `.github`, `android`,
   and `lib` folders, plus `pubspec.yaml`, must all be at the top level of
   the repo).
   - Easiest on a computer: go to the repo on github.com → **Add file → Upload files**,
     then drag the whole extracted folder's contents in.
   - Or, from a terminal: `git init && git add . && git commit -m "Initial commit" && git remote add origin <your-repo-url> && git push -u origin main`
3. Once pushed, open the **Actions** tab on your GitHub repo. A workflow run
   called "Build Android APK" starts automatically.

### Getting the APK
4. Wait a few minutes for the run to finish (green checkmark).
5. Open that run, scroll to **Artifacts**, and download `FitnessMate-apk`.
6. Unzip it — inside is `app-release.apk`. Transfer it to your phone (or
   download directly from your phone's browser) and tap it to install
   (you may need to allow "Install unknown apps" for your browser once).

### If the build fails
Open the failed run and check the red step's log — the most common causes are
a typo'd file that didn't upload correctly, or a package version hiccup.
Paste the error back and it can be fixed and re-pushed; GitHub Actions will
rebuild automatically on every push.
