# Daydoshi

Личное некоммерческое приложение для изучения китайских слов на Windows и Mac. Работает без интернета, аккаунта и сервера.

Проект не связан с сервисом «Лаоши»: код, рисунки и тексты здесь свои.

## Что уже есть

- Карточки «Учить значение» с интервальными повторениями FSRS.
- 2000 слов HSK 3.0, уровни 1–4 (список 2025 года), с пиньинем и примерами, разложенные по темам.
- Поиск по иероглифам, пиньиню и русскому переводу среди 97 тысяч статей.
- Цель на день, прогресс по уровням, статистика, избранные списки.
- Две темы: мятная и красно-чёрная с картой плавания и плакатом «Разыскивается».

Короткие русские переводы 2000 слов HSK составлены нейросетью и сверены со словарём автоматически. Человек их пока не проверял. Примеры переведены только на английский.

## Как поставить

Готовых архивов пока нет: они появятся после первой сборки на GitHub.

**Windows 10 или 11.** Распаковать `Daydoshi-windows.zip` и запустить `daydoshi.exe`. Программа не подписана, поэтому при первом запуске Windows может показать синее окно: «Подробнее» → «Выполнить в любом случае».

**Mac.** Распаковать `Daydoshi-mac.zip` и перенести Daydoshi в «Программы». Если macOS не даёт открыть: «Системные настройки» → «Конфиденциальность и безопасность» → «Всё равно открыть».

Прогресс лежит на компьютере в файле `progress.db`:

- Windows: `%APPDATA%\com.nemokay\daydoshi`
- Mac: `~/Library/Containers/com.nemokay.daydoshi/Data/Library/Application Support/com.nemokay.daydoshi`

## Разработка

Нужен Flutter 3.50.1. Для сборки под Mac нужен Xcode, под Windows — Visual Studio с C++.

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d macos
```

Посмотреть интерфейс в браузере можно без Xcode:

```bash
flutter build web --release --no-web-resources-cdn -t lib/preview/web_preview.dart
python3 -m http.server 8123 --bind 127.0.0.1 --directory build/web
```

Снимки всех экранов в двух темах сохраняются в `build/screenshots`:

```bash
flutter test tool/screenshots/screens_test.dart
```

| Папка | Что внутри |
|---|---|
| `lib/domain` | Слова, повторения, урок, поиск. Не зависит от интерфейса |
| `lib/data` | Чтение словаря и сохранение прогресса в SQLite |
| `lib/app` | Связь логики с интерфейсом |
| `lib/ui` | Экраны и темы |
| `lib/preview` | Запуск в браузере для просмотра |
| `tool/content` | Переводы, темы и сборка базы, шрифта и иконки |

База собирается так (исходники словарей скачиваются отдельно):

```bash
python3 tool/content/build_content.py --hsk hsk3_words.json --cedict cedict.txt.gz --bkrs dabkrs.gz --work-dir build --output assets/data/content.db.gz
```

## Источники

- HSK 3.0 word data: [hsk3-vocabulary](https://hanzidrill.com/open-data) by Yujay, CC BY 4.0. Русские переводы и темы добавлены в этом проекте.
- [Большой китайско-русский словарь](https://bkrs.info): статьи сокращены.
- [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict), CC BY-SA 4.0: отбор слов и традиционные формы.
- Шрифты [Onest](https://github.com/googlefonts/onest), [Unbounded](https://github.com/googlefonts/unbounded) и [LXGW WenKai](https://github.com/lxgw/LxgwWenKai) по лицензии OFL 1.1. Последний сокращён и поэтому переименован в Daydoshi Kai. Тексты лицензий лежат в `assets/licenses`.
