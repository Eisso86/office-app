# Android release source and notices

Eisso Office is an independent Android build based on [Collabora Online and the bundled LibreOffice engine](https://github.com/CollaboraOnline/online.mirror/tree/4293cb6f7926977a33e7a2130111c2c03422fccc). This is the exact upstream revision used by the build. The Android About screen links to that revision and this project's exact build commit on GitHub Actions.

This repository contains the build and modification sources: `build-office-app.sh`, `patches/android_pdf_share.py` and `patches/android_release_branding.py`. The app retains the upstream License and Notice accessible from About. The release overlay includes the changed source for Android UI and resources. The Mozilla Public License applies to the relevant files; third-party components retain their own licenses and notices.
