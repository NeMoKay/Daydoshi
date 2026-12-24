# Shilao

Личное некоммерческое приложение для изучения китайских слов на Windows и Mac. Работает без интернета, аккаунта и сервера.

Проект не связан с сервисом «Лаоши»: код, рисунки и тексты здесь свои.

## Что внутри

- 2000 слов HSK 3.0, уровни 1–4 (список 2025 года): пиньинь, русский перевод, пример с переводом, разбивка по темам.
- Урок из четырёх видов заданий: прочитать, определить тоны, написать, произнести. Повторения подбирает алгоритм FSRS.
- Тоны: слушаешь слово и выбираешь тон каждого слога. Пиньинь раскрашен по тонам, есть памятка со звуком.
- Письмо мышью или пером: сначала по контуру, потом по памяти. Каждая черта проверяется на форму, место и направление.
- Озвучка всех слов и примеров.
- Проверка произношения через микрофон: отдельно звук и отдельно тон каждого слога, с рисунком нужного и услышанного тона.
- Свои списки: из поиска, вставкой текста или из файла.
- Истории со словами любого списка: 93 готовых текста, у каждого озвучка. Перевод, пиньинь и пробелы между словами включаются отдельно.
- Разбор предложения: у каждого слова часть речи, роль и объяснение, дальше порядок слов и конструкции с примерами. Разобрать можно и свой текст, если вставить его на вкладке «разбор».
- Прописи в PDF.
- Словарь на 97 тысяч статей: поиск по иероглифам, пиньиню и русскому переводу.
- Цель на день, прогресс по уровням, статистика.
- Перенос прогресса файлом: «настройки» → «Сохранить в файл» и «Загрузить из файла».
- Две темы: мятная и красно-чёрная с картой плавания и плакатом «Разыскивается».

Что стоит знать о содержимом:

- Короткие переводы слов и русские переводы примеров составила нейросеть. Переводы слов сверены с Большим китайско-русским словарём. Человек их не проверял.
- Истории и их переводы тоже написала нейросеть.
- Разбор предложений работает по правилам, без нейросети, и в сложных фразах ошибается. Для своего текста без перевода показан только дословный.
- Голос синтезированный, а не диктор. Тон каждого слова проверен по высоте голоса, почти все неверные исправлены. Тоны внутри примеров и историй так не проверялись.
- Оценка произношения приблизительная: это помощник, а не экзаменатор.

## Как поставить

Готовых архивов пока нет: они появятся после первой сборки на GitHub.

**Windows 10 или 11.** Распаковать `Shilao-windows.zip` и запустить `shilao.exe`. Программа не подписана, поэтому при первом запуске Windows может показать синее окно: «Подробнее» → «Выполнить в любом случае».

**Mac.** Распаковать `Shilao-mac.zip` и перенести Shilao в «Программы». Если macOS не даёт открыть: «Системные настройки» → «Конфиденциальность и безопасность» → «Всё равно открыть».

При первой проверке произношения система спросит доступ к микрофону. Запись остаётся на компьютере.

Прогресс лежит на компьютере в файле `progress.db`:

- Windows: `%APPDATA%\com.nemokay\shilao`
- Mac: `~/Library/Containers/com.nemokay.shilao/Data/Library/Application Support/com.nemokay.shilao`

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
| `lib/domain` | Слова, повторения, урок, поиск, разбор предложений. Не зависит от интерфейса |
| `lib/data` | Чтение словаря и сохранение прогресса в SQLite |
| `lib/app` | Связь логики с интерфейсом |
| `lib/platform` | Звук, микрофон, оценка речи, файлы |
| `lib/documents` | Прописи в PDF |
| `lib/ui` | Экраны и темы |
| `lib/preview` | Запуск в браузере для просмотра, без микрофона |
| `tool/content` | Переводы, темы, истории, сборка базы, озвучки, шрифтов и иконки |

База, озвучка и шрифт собираются так (исходники скачиваются отдельно):

```bash
python3 tool/content/build_content.py --hsk hsk3_words.json --characters hsk3_chars.json --strokes graphics.txt --cedict cedict.txt.gz --bkrs dabkrs.gz --work-dir build --output assets/data/content.db.gz
python3 tool/content/build_audio.py --hsk hsk3_words.json --voice kokoro-multi-lang-v1_1 --listener sherpa-onnx-zipformer-ctc-small-zh-int8-2025-07-16 --work-dir build/audio --output assets/audio
python3 tool/content/fix_tones.py --hsk hsk3_words.json --voice kokoro-multi-lang-v1_1 --listener sherpa-onnx-zipformer-ctc-small-zh-int8-2025-07-16 --tone-listener assets/speech --work-dir build/audio --source assets/audio/words --output assets/audio/words
python3 tool/content/build_stories.py --hsk hsk3_words.json --work-dir build --database assets/data/content.db.gz
gunzip -c assets/data/content.db.gz > content.db
python3 tool/content/build_story_audio.py --hsk hsk3_words.json --database content.db --voice kokoro-multi-lang-v1_1 --listener sherpa-onnx-zipformer-ctc-small-zh-int8-2025-07-16 --work-dir build/audio --output assets/audio/stories
python3 tool/content/build_text_font.py --source Geologica.ttf --output assets/fonts
```

## Источники

- HSK 3.0 word data: [hsk3-vocabulary](https://hanzidrill.com/open-data) by Yujay, CC BY 4.0. Русские переводы и темы добавлены в этом проекте.
- [Большой китайско-русский словарь](https://bkrs.info): статьи сокращены.
- [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict), CC BY-SA 4.0: отбор слов и традиционные формы.
- [Make Me a Hanzi](https://github.com/skishore/makemeahanzi): порядок и форма черт, Arphic Public License.
- [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M-v1.1-zh): голос озвучки, Apache 2.0.
- [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) и модель Zipformer: проверка произношения, Apache 2.0.
- Шрифты [Geologica](https://github.com/googlefonts/geologica), [Unbounded](https://github.com/googlefonts/unbounded) и [LXGW WenKai](https://github.com/lxgw/LxgwWenKai) по лицензии OFL 1.1. К первому добавлены буквы пиньиня, последний сокращён, поэтому они называются Shilao Sans и Shilao Kai.
- Значки [Phosphor Icons](https://phosphoricons.com), MIT.

Тексты лицензий лежат в `assets/licenses`.
