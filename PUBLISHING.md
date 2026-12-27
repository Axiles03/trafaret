# Публикация «Трафарет» в Google Play

Всё нужное для Play уже лежит в папке `store/`:

| Что | Файл |
|---|---|
| Иконка 512×512 | `store/graphics/play_icon_512.png` |
| Графика для страницы 1024×500 | `store/graphics/play_feature_graphic_1024x500.png` |
| Скриншоты 1080×1920 (5 шт.) | `store/screenshots/` |
| Название и описания | `store/listing_ru.md`, `store/listing_en.md` |
| Политика конфиденциальности | `store/privacy_policy.html` |

ID приложения: **`com.tojiksoft.trafaret`** — после первой загрузки в Play его поменять нельзя.

---

## 1. Один раз: подготовить компьютер

```bash
# Android Studio → Settings → Languages & Frameworks → Android SDK →
# вкладка "SDK Tools" → отметить "Android SDK Command-line Tools" → Apply.
flutter doctor --android-licenses   # принять лицензии
flutter doctor                      # Android toolchain должен быть без ✗
```
Без command-line tools сборка выдаёт «failed to strip debug symbols». Сам файл .aab при этом собирается правильно (библиотеки проверены — они уже очищены), но лучше убрать предупреждение.

## 2. Один раз: создать ключ загрузки (upload key)

```bash
mkdir -p ~/keys
keytool -genkey -v -keystore ~/keys/trafaret-upload.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```
Придумайте надёжный пароль. Затем создайте `android/key.properties` (пример — `android/key.properties.example`):

```properties
storePassword=ВАШ_ПАРОЛЬ
keyPassword=ВАШ_ПАРОЛЬ
keyAlias=upload
storeFile=/Users/developer/keys/trafaret-upload.jks
```

⚠️ Сохраните `.jks` и пароль в надёжном месте (например, в менеджере паролей и на флешке). Не публикуйте их и не добавляйте в git — `key.properties` и `*.jks` уже в `.gitignore`.
Если ключ потеряется, его можно сбросить через поддержку Play (при включённой Play App Signing — она включается по умолчанию).

## 3. Собрать App Bundle

```bash
flutter clean
flutter build appbundle --release
```
Файл: `build/app/outputs/bundle/release/app-release.aab`.
Если `key.properties` нет — сборка будет подписана debug-ключом, и Play её **не примет**.

## 4. Google Play Console

1. **Создать приложение**: название «Трафарет — номер для такси», язык по умолчанию — русский, «Приложение», «Бесплатное».
2. **Политика конфиденциальности**: замените `[EMAIL]` в `store/privacy_policy.html` на ваш email и разместите файл по публичной ссылке (GitHub Pages, Google Sites, сайт TojikSoft). Ссылку вставьте в Console.
3. **Раздел «Контент приложения»** — ответы:
   - Доступ к приложению: все функции доступны без входа.
   - Реклама: **нет**.
   - Рейтинг контента: категория «Утилиты / инструменты», на все вопросы — «нет».
   - Целевая аудитория: **18+** (приложение для водителей).
   - Безопасность данных: приложение **не собирает и не передаёт данные** (нет интернета, нет аналитики; данные хранятся только на устройстве).
   - Новостное приложение — нет; государственное — нет; финансовые функции — нет; здоровье — нет.
4. **Страница в магазине**: тексты из `store/listing_ru.md`, иконка, графика, скриншоты. Категория — «Автомобили и транспорт». При желании добавьте английский перевод из `store/listing_en.md`.
5. **Тестирование**: если аккаунт разработчика **личный** и создан после ноября 2023, Google требует закрытое тестирование: **не меньше 12 тестировщиков в течение 14 дней** до выпуска в «Рабочую версию». Для аккаунта **организации** (TojikSoft с D-U-N-S номером) это требование не действует.
6. **Выпуск**: «Рабочая версия» → «Создать выпуск» → загрузить `app-release.aab` → примечания к выпуску → отправить на проверку (обычно от нескольких часов до нескольких дней).

## 5. Обновления

1. В `pubspec.yaml` увеличьте версию: `version: 1.0.1+2` (число после `+` должно расти каждый раз).
2. В `lib/ui/settings/settings_screen.dart` обновите `appVersion`.
3. `flutter build appbundle --release` и загрузите новый выпуск.

## Перегенерация графики

```bash
flutter test tool/brand/generate_brand_test.dart   # логотип, иконки-исходники, графика Play
dart run flutter_launcher_icons                    # иконки Android/iOS
flutter test tool/brand/screenshots_test.dart      # скриншоты для Play
```
Скриншоты рендерятся из настоящих экранов приложения; шрифт интерфейса в них заменён на Arial (на телефоне — Roboto). Можно в любой момент заменить их снимками с телефона.
