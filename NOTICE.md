# Сторонние компоненты и лицензии

> Полный юридический разбор — в [THIRD-PARTY.md](THIRD-PARTY.md): что можно публиковать,
> что мы намеренно не распространяем и почему.

Этот репозиторий содержит наши тексты и скрипты (MIT, см. LICENSE) и опирается на
чужие открытые проекты. Ниже — кто авторы и на каких условиях распространяются их части.

## llm-alice (демон)

- Автор: **lemeshovich**, проект
  [jbl-link-portable-hackalice](https://github.com/lemeshovich/jbl-link-portable-hackalice),
  файл `llm-alice/`, документация `docs/ru/14-llm-alice.md`.
- Назначение: читает события `aliced`, отменяет ответ Алисы, спрашивает LLM по
  OpenAI-совместимому API.
- Лицензия: **MIT** (проверено в файле `LICENSE` репозитория автора). MIT разрешает
  распространять программу и её производные, в том числе бинарником, при сохранении текста
  лицензии и уведомления об авторских правах.
- В репозитории лежит `tools/patch_llm_alice.py` — наш патч (две правки). Сам бинарник
  `llm-alice.patched2` кладётся только в архив релиза, рядом с ним — `LICENSES/llm-alice-MIT.txt`
  с текстом лицензии автора и описанием изменений.

## Рецепт озвучки (AliceCapability) и заморозка обновлений

- **Вики hackalice.me**, разделы [«Свои звуки»](https://hackalice.me/recipes/sounds/) и
  [«Отключение обновлений (Станция 1)»](https://hackalice.me/recipes/station1-disable-updates/).
- Репозиторий вики: [Marker284/yandex-station-extended](https://github.com/Marker284/yandex-station-extended),
  файл `contrib/alice-say.py` — по нему сверены кадры `START_VOCALIZE` (наш `frame.awk`
  побайтово совпадает с эталоном).
- Лицензия вики: **CC BY 4.0** — атрибуция в [THIRD-PARTY.md](THIRD-PARTY.md).

## AliceBridge (получение root)

- Приложение сообщества hackalice для root на Android-станциях.
- Инструкция: <https://hackalice.me/start/root-android/>.
- В репозиторий не входит; ссылка — в GUIDE.md. Права принадлежат авторам приложения.

## quasar-protos

- [v3rt3p/quasar-protos](https://github.com/v3rt3p/quasar-protos) — схемы `.proto`
  для протоколов квазара.
- Лицензия: «All rights reserved» (Яндекс), файлы **не распространяются**; мы используем
  только номера полей как факты.

## Android, quasar, Алиса

- Android — Google, Android Open Source Project.
- Прошивка квазара, приложение «Алиса», голосовой синтез — ООО «Яндекс».
- Этот репозиторий не связан с Яндексом, не содержит их кода и не призывает нарушать
  условия использования. Всё делается на своём оборудовании.

## Непричастность Яндексу

«Яндекс», «Алиса», «Станция» — товарные знаки ООО «Яндекс». Использованы описательно.
Репозиторий не связан с Яндексом, кода Яндекса не содержит.

## Что принадлежит нам

`GUIDE.md`, `ACCESS.md`, `README.md`, `NOTICE.md`, `THIRD-PARTY.md`, `LICENSE`,
`files/sayd.sh`, `files/frame.awk`, `files/start_llm.sh`, `files/restart_llm.sh`,
`files/install-recovery.sh`, `tools/check_state.sh`, `tools/deploy_bridge.ps1`,
`tools/telnet-run.ps1`, `tools/patch_llm_alice.py`, `tools/make-release.ps1` — MIT.

`files/llm-alice.json` — наш конфиг (промпт, правила), MIT. Сам формат конфига — из llm-alice.

`files/ca-bundle.pem` — набор публичных корневых сертификатов (системные Android + Amazon
Root CA 1/S24 + Starfield G2), собранный скриптом; сами сертификаты — публичные.
