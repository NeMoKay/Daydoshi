# Shilao

Личное некоммерческое приложение для изучения китайских слов на Windows и Mac. Работает без интернета, аккаунта и сервера.

Проект не связан с сервисом «Лаоши»: код, рисунки и тексты здесь свои.

## Что внутри

- 4225 слов, уровни HSK 1–5: 3600 из официального списка HSK 3.0 2025 года и 625 частых слов сверх него. У каждого пиньинь, русский перевод и пример с переводом, слова разложены по темам.
- Коллекции «Наруто», «Ван-Пис» и «Менеджер по продажам»: ещё 188 слов со своими папками и историями. В счёт уровней HSK они не идут.
- Урок из четырёх видов заданий: прочитать, определить тоны, написать, произнести. Повторения подбирает алгоритм FSRS.
- Тоны: слушаешь слово и выбираешь тон каждого слога. Пиньинь раскрашен по тонам, есть памятка со звуком.
- Письмо мышью или пером: сначала по контуру, потом по памяти. Каждая черта проверяется на форму, место и направление. Нажатие на поле показывает следующую черту, второе подряд весь иероглиф.
- Озвучка всех слов и примеров, 3203 слова читают люди. Скорость можно снизить в настройках.
- Вкладка «практика»: пары тонов на слух, сборка фразы из слов, диктант, пропущенное слово, трудные слова и пробный экзамен на 25 вопросов для каждого уровня.
- Разбор иероглифа на карточке слова: из каких частей он состоит, какая несёт смысл, какая подсказывает чтение и где ещё встречается.
- Проверка произношения через микрофон: отдельно звук и отдельно тон каждого слога, с рисунком нужного и услышанного тона. В любой карточке урока и в окне слова она по желанию: кнопка с микрофоном или клавиша V.
- То же для целых предложений: «Скажи фразу» на вкладке практики, микрофон у каждого примера, «Сказать вслух» у любого вставленного текста. Пропущенные слоги тоже видны.
- Свои списки: из поиска, вставкой текста или из файла. Понимает карточки из Anki, Quizlet, Pleco и столбцы из таблиц, пиньинь с цифрами (`ni3 hao3`) и традиционные иероглифы.
- Истории со словами любого списка. Кнопка «Новая история» каждый раз собирает другой текст: всего их 2262, все с озвучкой. Перевод, пиньинь и пробелы между словами включаются отдельно, а плеер помнит, на каком предложении его остановили.
- Разбор предложения: нажимаешь на слово и видишь только его чтение, роль и правило. Пока ничего не нажато, показана грамматика всей фразы. Разобрать можно и свой текст на вкладке «разбор».
- Перевод вставленного текста на русский без интернета.
- Справочник: 13 коротких уроков об основах, 81 правило грамматики с примерами и таблица пиньиня со звуком.
- Предложения и слова копируются кнопкой.
- Прописи в PDF.
- Словарь на 97 тысяч статей: поиск по иероглифам, пиньиню и русскому переводу. Незнакомый иероглиф можно нарисовать мышкой, программа предложит похожие.
- Цель на день, карта плавания по уровням, календарь занятий, прогноз повторений и печати за успехи.
- Перенос прогресса файлом: «настройки» → «Сохранить в файл» и «Загрузить из файла».
- Две темы: мятная и красно-чёрная. На главном экране бумажное море: небо меняется от утра до ночи, а движение можно выключить.
- Всё управляется и мышью, и клавиатурой. Клавиши урока перечислены на главном экране, Esc везде возвращает назад.

Что стоит знать о содержимом:

- Короткие переводы слов и русские переводы примеров составила нейросеть. Переводы слов сверены с Большим китайско-русским словарём. Человек их не проверял.
- Истории, их переводы и уроки справочника тоже написала нейросеть. Сами истории приложение собирает из готовых отрывков, а не сочиняет на ходу.
- Разбор предложений работает по правилам, без нейросети, и в сложных фразах ошибается.
- Вставленный текст переводит небольшая нейросеть на самом компьютере, сначала на английский, потом на русский. Общий смысл обычно верный, но ошибки бывают.
- 3203 слова читают люди. Остальные 1210 слов, все примеры и истории озвучил синтезатор. Тоны слов проверены по высоте голоса, а внутри примеров и историй так не проверялись.
- В записях людей второй слог иногда звучит легче, чем написано в пиньине: 关系, 味道, 态度. Так говорят в жизни, это не ошибка.
- Оценка произношения приблизительная: это помощник, а не экзаменатор.

## Как поставить

Архивы собирает GitHub: они лежат в разделе [Releases](https://github.com/NeMoKay/Daydoshi/releases).

**Windows 10 или 11.** Распаковать `Shilao-windows.zip` и запустить `shilao.exe`. Программа не подписана, поэтому при первом запуске Windows может показать синее окно: «Подробнее» → «Выполнить в любом случае».

**Mac.** Распаковать `Shilao-mac.zip` и перенести Shilao в «Программы». Если macOS не даёт открыть: «Системные настройки» → «Конфиденциальность и безопасность» → «Всё равно открыть».

**Обновление.** Старую папку можно удалить и распаковать новую. Прогресс лежит отдельно, новая версия найдёт его сама.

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

Чтобы в браузере работал и перевод, положи в `build/web/ort` файлы `ort.wasm.min.mjs`, `ort-wasm-simd-threaded.mjs` и `ort-wasm-simd-threaded.wasm` из пакета [onnxruntime-web](https://www.npmjs.com/package/onnxruntime-web) 1.31.1.

При сборке под Mac скрипт `hook/build.dart` один раз скачивает библиотеку ONNX Runtime с GitHub. На Windows она уже есть внутри sherpa-onnx.

Снимки экранов в двух темах сохраняются в `build/screenshots`:

```bash
flutter test tool/screenshots/screens_test.dart tool/screenshots/practice_test.dart tool/screenshots/progress_test.dart tool/screenshots/pages_test.dart tool/screenshots/drawing_test.dart tool/screenshots/signs_test.dart tool/screenshots/speaking_mint_test.dart tool/screenshots/speaking_daydoshi_test.dart tool/screenshots/voice_test.dart tool/screenshots/import_test.dart tool/screenshots/story_test.dart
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
| `hook` | Библиотека для перевода при сборке |
| `tool/content` | Переводы, темы, истории, сборка базы, озвучки, переводчика, шрифтов и иконки |

База, озвучка и шрифт собираются скриптами на Python, исходники скачиваются отдельно. Кодирует звук `afconvert`, поэтому озвучку можно собрать только на Mac.

```bash
python3 -m pip install fonttools numpy onnxruntime pillow praat-parselmouth pypinyin sherpa-onnx
python3 tool/content/complete_words.py --hsk hsk3_words.json --cedict cedict.txt.gz
python3 tool/content/build_content.py --hsk hsk3_words.json --characters hsk3_chars.json --strokes graphics.txt --parts dictionary.txt --cedict cedict.txt.gz --bkrs dabkrs.gz --work-dir build --output assets/data/content.db.gz
python3 tool/content/build_audio.py --hsk hsk3_words.json --voice kokoro-multi-lang-v1_1 --listener sherpa-onnx-zipformer-ctc-small-zh-int8-2025-07-16 --work-dir build/audio --output assets/audio
python3 tool/content/natural_voice.py --hsk hsk3_words.json --voice kokoro-multi-lang-v1_1 --listener sherpa-onnx-zipformer-ctc-small-zh-int8-2025-07-16 --tone-listener assets/speech --work-dir build/audio --output assets/audio/words
python3 tool/content/human_voice.py --hsk hsk3_words.json --recordings audio-cmn --commons lingua-libre --output assets/audio/words
python3 tool/content/clean_starts.py --hsk hsk3_words.json --listener sherpa-onnx-zipformer-ctc-small-zh-int8-2025-07-16 --words assets/audio/words
python3 tool/content/build_stories.py --hsk hsk3_words.json --work-dir build --database assets/data/content.db.gz
gunzip -c assets/data/content.db.gz > content.db
python3 tool/content/build_story_audio.py --hsk hsk3_words.json --database content.db --voice kokoro-multi-lang-v1_1 --listener sherpa-onnx-zipformer-ctc-small-zh-int8-2025-07-16 --work-dir build/audio --output assets/audio/stories
python3 tool/content/build_translator.py --models opus-mt --output assets/translation
python3 tool/content/build_text_font.py --source Geologica.ttf --output assets/fonts
python3 tool/content/build_display_font.py --source DelaGothicOne-Regular.ttf --output assets/fonts/ShilaoDisplay.ttf
python3 tool/content/build_font.py --source LXGWWenKai-Regular.ttf --hsk hsk3_words.json --database assets/data/content.db.gz --output assets/fonts/ShilaoKai-Regular.ttf
```

## Источники

- HSK 3.0 word data: [hsk3-vocabulary](https://hanzidrill.com/open-data) by Yujay, CC BY 4.0. Русские переводы и темы добавлены в этом проекте.
- [Большой китайско-русский словарь](https://bkrs.info): статьи сокращены.
- [CC-CEDICT](https://www.mdbg.net/chinese/dictionary?page=cc-cedict), CC BY-SA 4.0: отбор слов и традиционные формы.
- [Make Me a Hanzi](https://github.com/skishore/makemeahanzi): порядок и форма черт, Arphic Public License; части иероглифов, LGPL 3.0. Названия частей и подсказки по-русски написаны в этом проекте.
- Живая озвучка слов: [Audio-CMN](https://github.com/hugolpz/audio-cmn/) (CC BY-SA 4.0, 2015), Chen Wang, Yue Tan, Nicolas Vion, Hugo Pierre Lopez, и записи Luilui6666 из [Lingua Libre](https://lingualibre.org), CC BY-SA 4.0. Записи обрезаны и выровнены по громкости.
- [Kokoro](https://huggingface.co/hexgrad/Kokoro-82M-v1.1-zh): голос остальных слов, примеров и историй, Apache 2.0.
- [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx) и модель Zipformer: проверка произношения, Apache 2.0.
- Переводчик: [opus-mt-zh-en](https://huggingface.co/Helsinki-NLP/opus-mt-zh-en), CC BY 4.0, и [opus-mt-en-ru](https://huggingface.co/Helsinki-NLP/opus-mt-en-ru), Apache 2.0, авторы Helsinki-NLP. Взяты версии в формате ONNX, сжатые до 8 бит.
- [ONNX Runtime](https://github.com/microsoft/onnxruntime) от Microsoft: запуск переводчика, MIT.
- Шрифты [Geologica](https://github.com/googlefonts/geologica), [Dela Gothic One](https://github.com/syakuzen/DelaGothic) и [LXGW WenKai](https://github.com/lxgw/LxgwWenKai) по лицензии OFL 1.1. К первому добавлены буквы пиньиня, два других сокращены, поэтому они называются Shilao Sans, Shilao Display и Shilao Kai.
- Значки [Phosphor Icons](https://phosphoricons.com), MIT.

Тексты лицензий лежат в `assets/licenses`.
