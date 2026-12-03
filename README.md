# Office App (بدون دعايات)

تطبيق أندرويد بيفتح ويعدّل Word وExcel وPowerPoint وODF وغيرها، بنفس الأدوات لكل الأنواع.
مبني على [Collabora Office](https://www.collaboraoffice.org/) (محرك LibreOffice)، رخصة MPL 2.0.

## البناء على GitHub (بدون كمبيوتر Linux)
1. روح على تبويب **Actions** ← **Build APK** ← **Run workflow**.
2. اكتب اسم التطبيق واختار المعمارية (`arm64-v8a` لمعظم الموبايلات).
3. بس يخلص (ممكن ياخد ساعات)، نزّل الـ APK من قسم **Artifacts** بأسفل صفحة التشغيل.

## البناء على جهازك (Linux / macOS / WSL2)
```bash
chmod +x build-office-app.sh
APP_NAME="My Office" ./build-office-app.sh
```

## الرخصة
الكود الأصلي من Collabora/LibreOffice تحت MPL 2.0. إذا عدّلت عليه ونشرت التطبيق، لازم تنشر الكود المعدّل.
