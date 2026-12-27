# Turning this into a real build, free

Everything here runs on GitHub's free tier: GitHub Free includes 2,000 CI/CD minutes a month on private repos (and unlimited minutes on public ones). A web build is about 5 minutes and an APK about 10, so a private repo is comfortably inside the allowance. Nothing in this workflow bills.

## What I need you to do (I have not run any of this)
1. Create a **private** repository called `cupcake-client` under `ziad3zam-alt`, empty (no README, no .gitignore).
2. From the unzipped folder that contains `mobile/`, `server/`, `admin/`, `.github/` and this file:
       git init
       git add .
       git commit -m "Cupcake merged client"
       git branch -M main
       git remote add origin https://github.com/ziad3zam-alt/cupcake-client.git
       git push -u origin main
   Authenticate with the GitHub login already in the vault (it worked on Dec 20 for the APK uploads).
3. Open the repo's Actions tab. The `build` workflow starts on the push (or press "Run workflow").
4. When it finishes, two artifacts are on the run page: `cupcake-web` (the web bundle) and `cupcake-apk` (the Android APK). Both are downloadable for 14 days. The deploy agent can fetch them with the same login.

## What the workflow does
- Checks out the repo.
- Installs Flutter 3.29.3 (pinned; if `flutter pub get` fails on package versions, the pin is the first thing to move - try 3.32.x or 3.35.x).
- `flutter create --platforms=web,android` - this is required because none of the zips he sends contain a `web/` folder or a full `android/` project, only `AndroidManifest.xml`. This step regenerates them without touching `lib/`.
- `flutter build web --release --no-tree-shake-icons` and `flutter build apk --release`.
- Uploads both as artifacts.

## Two things to know before shipping either artifact
- **Do not put the web build on his live address.** The live app is the Arabic RTL version; this build is English on the light theme. It goes to a separate preview address until the Arabic layer is re-applied and he has looked at it.
- The APK builds with Flutter's default debug signing, so it installs and runs but is not Play-ready. A release-signed APK needs his keystore, which is already in the vault ("Cupcake Chat APK signing key v2.1 final").
