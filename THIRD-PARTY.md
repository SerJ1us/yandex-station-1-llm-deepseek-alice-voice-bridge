# Права, лицензии и что мы намеренно НЕ публикуем

Этот файл — ответ на вопрос «не нарушаем ли мы чьи-то права». Коротко: **не нарушаем**, потому
что чужие бинарники, прошивки и схемы мы не перепубликуем, а используем только открыто
лицензированные компоненты и общеизвестные факты. Ниже — по каждому.

## 1. llm-alice (демон) — MIT, можно распространять

- Автор: **lemeshovich**
- Репозиторий: <https://github.com/lemeshovich/jbl-link-portable-hackalice>
- Документация: `docs/ru/14-llm-alice.md` в том же репозитории.
- Лицензия: **MIT** (проверено в файле `LICENSE` репозитория).

MIT разрешает использовать, изменять и **распространять** программу и её производные, в том
числе в виде бинарника, при двух условиях: сохранить текст лицензии и уведомление об авторских
правах. Поэтому:

- в репозитории лежит `tools/patch_llm_alice.py` — наш патч (две правки), а не чужой код;
- в архиве релиза рядом с `llm-alice.patched2` лежит `LICENSES/llm-alice-MIT.txt` — полный
  текст MIT с копирайтом автора;
- в описании релиза указано, что это модифицированная сборка, и что изменено.

Полный текст лицензии (как требуется):

```
MIT License

Copyright (c) 2026 lemeshovich

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## 2. Вики hackalice / yandex-station-extended — CC BY 4.0

- Автор: **Марк Писаренко (hackalice)**, проект Yandex Station Extended
- Репозиторий: <https://github.com/Marker284/yandex-station-extended>
- Лицензия: **Attribution 4.0 International (CC BY 4.0)** (файл `LICENSE` репозитория).
- Что использовано: рецепт озвучки через `AliceCapability` (`contrib/alice-say.py`),
  рецепт отключения обновлений на Станции 1, общие сведения о root.
- Как соблюдена атрибуция: ссылки и указание автора — в этом файле, в `NOTICE.md`, в `README.md`
  и в шапке `files/frame.awk`. Текст инструкции `GUIDE.md` — наш, написан по своему опыту,
  а не скопирован из вики.
- CC BY 4.0 разрешает переработку и распространение с указанием автора — мы это делаем.

## 3. quasar-protos — НЕ распространяем

- Репозиторий: <https://github.com/v3rt3p/quasar-protos>
- В файле `LICENSE` прямо сказано: «Copyright (c) Yandex LLC and its affiliates. All rights
  reserved. The .proto files were extracted or reconstructed from Yandex software binaries».
- Поэтому **ни одного `.proto` файла из этого репозитория мы не публикуем**. Мы использовали
  только номера полей протокола (это факты о формате данных, а не объекты авторского права) и
  проверили их на живом устройстве.

## 4. AliceBridge (получение root) — НЕ распространяем

- Приложение сообщества hackalice, распространяется авторами; собственной открытой лицензии у
  APK нет.
- Поэтому `AliceBridge-1.0.21.apk` **не входит ни в репозиторий, ни в архивы релиза**.
  В `GUIDE.md` и `ACCESS.md` — только ссылка: <https://hackalice.me/start/root-android/>.

## 5. boot-root.img и boot.img — НЕ распространяем

- Это модифицированная загрузка, собранная из прошивки Яндекса (ядро и ramdisk из OTA `.46`).
  Такие файлы — производные от проприетарной прошивки, и перепубликовывать их мы не вправе.
- Поэтому образов **нет ни в git, ни в релизе**. Вместо них:
  - `tools/patch_llm_alice.py` — патч программы, а не прошивки;
  - `GUIDE.md`, часть 1.5 и часть 6 — как проверить версию и где брать образ;
  - `patch_boot.py` — официальный патчер для сборки своего образа из своей же прошивки
    (в релиз не кладём; лежит в наборе `lite-kit` и упомянут на `hackalice.me/start/root-android/`).

## 6. Сертификаты (`ca-bundle.pem`)

- Это набор **публичных корневых сертификатов** (системные Android + Amazon Root CA 1/S24 +
  Starfield G2). Сами сертификаты — общедоступные данные (открытые ключи и подписи), их
  распространение не является использованием чужого произведения.
- Файл нужен, потому что в Android 6 нет корневого сертификата Amazon, через который идёт
  `api.deepseek.com`.

## 7. Товарные знаки и непричастность

- «Яндекс», «Алиса», «Станция» — товарные знаки ООО «Яндекс». Они используются здесь
  **описательно** (чтобы было понятно, о каком устройстве речь), без логотипов и без намёка на
  партнёрство.
- Этот репозиторий **не связан с Яндексом**, не содержит кода Яндекса и не призывает нарушать
  условия использования сервисов. Всё делается на своём устройстве.
- Код прошивки и приложение «Алиса» остаются собственностью Яндекса; мы их не модифицируем и не
  распространяем — только управляем своим устройством через его же локальный интерфейс.

## 8. Наши файлы

- Тексты и скрипты, написанные нами: MIT (см. `LICENSE`).
- Это `GUIDE.md`, `ACCESS.md`, `README.md`, `NOTICE.md`, `THIRD-PARTY.md`, `GET-ROOT.md`,
  `files/sayd.sh`, `files/frame.awk`, `files/start_llm.sh`, `files/restart_llm.sh`,
  `files/install-recovery.sh`, `tools/check_state.sh`, `tools/deploy_bridge.ps1`,
  `tools/telnet-run.ps1`, `tools/patch_llm_alice.py`, `tools/make-release.ps1`,
  конфиг `files/llm-alice.json`.

## 9. Риски для пользователя (не юридические)

- Запись в раздел `boot` — операция, которая при ошибке превращает колонку в кирпич.
  Обязательно сверяйте SHA-256 и версию прошивки (GUIDE.md, части 1.5 и 6).
- Root-телнет на 2323 работает без пароля в локальной сети — это ослабляет безопасность.
- Ключ LLM хранится на колонке; утечка = расход вашего баланса.

## 10. Если вы автор и против

Напишите в Issues — спорный файл будет убран в тот же день. Мы уважаем чужой труд: всё, что
можно не публиковать, не опубликовано.
