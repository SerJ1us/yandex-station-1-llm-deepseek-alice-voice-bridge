# Доступ к Станции 1: как вернуть и что делать

> Подставьте свои значения: IP, MAC, пути и название папки здесь — от нашей колонки.

ТЗ для себя. Написано 30.11.2026, после того как колонку привели в «нормальное» состояние:
мост живёт в `/data`, DNS роутера возвращён на авто, доступ по сети открыт.

---

## 0. Паспорт устройства

| | |
|---|---|
| Модель | YNDX-0001, «Станция 1» (`yandexstation`), плата `tulip-d1` |
| Система | Android 6.0.1, Allwinner R18 |
| Hostname | `tulip-d1` (видно в приглашении телнета) |
| MAC wlan0 | `10:2c:6b:b9:a9:98` |
| IP | `192.168.0.211` (DHCP роутера Archer AX73, на 30.11.2026) |
| Прошивка | `2.376.5.20…`; `boot` пропатчен (`boot-root.img` из `.46`) |
| Что держит root | пропатченный `boot`: `ro.debuggable=1`, `service.adb.tcp.port=5555`, сервис `rootshell` (`telnetd -p 2323`) |

---

## 1. Два канала доступа

| Канал | Порт | Кто | Права |
|---|---|---|---|
| ADB по сети | 5555 | `shell` | `su 0 <cmd>` → `uid=0`, но `CapEff: 0xc0` (нет `CAP_SYS_ADMIN`, `CAP_DAC_OVERRIDE`) |
| Root-телнет | 2323 | `root` | `CapEff: 0x1fffffffff`, **без пароля** |

**Правило:** файлы в `/system` правим только из телнета (remount rw работает только там).
ADB — для `/data`: залить файлы, посмотреть журналы, запустить скрипт.

---

## 2. Найти колонку, если сменился IP

1. Панель роутера: `Дополнительные настройки → Сеть → DHCP-сервер → Список клиентов DHCP`.
   Искать по MAC `10-2c-6b-b9-a9-98`.
2. С ПК: `arp -a | findstr 10-2c-6b`, либо скан портов по подсети:
   ```powershell
   foreach ($i in 1..254) { $ip = "192.168.0.$i"
     if (Test-NetConnection $ip -Port 2323 -InformationLevel Quiet -WarningAction SilentlyContinue) { $ip } }
   ```
   Открытый 2323 — почти наверняка она.
3. Косвенно: телнет отдаёт приглашение `root@tulip-d1:/ #`.
4. Если не находится ничего: проверить, что колонка в сети (спросить голосом «Алиса, привет»),
   посмотреть аренды DHCP и что ПК в той же подсети.

---

## 3. Подключиться

```powershell
# ADB
adb connect 192.168.0.211:5555
adb devices
adb -s 192.168.0.211:5555 shell su 0 id

# Root-телнет (готовый клиент в папке проекта)
cd 'D:\DeepSeek Harness Data\Projects\station1-root'
.\telnet-run.ps1 -Commands @('id', 'ls -l /data/llm')
```

Если ADB пишет `device not found` / `offline`:

1. `adb kill-server; adb start-server; adb connect <IP>:5555`
2. Порт 5555 закрыт → `adbd` не запущен. Через телнет:
   `setprop ctl.start adbd` и `getprop init.svc.adbd` (должно быть `running`).
   На загрузке это делает `/data/llm/start_llm.sh` (добавлено 30.11).
3. Не помогло — см. §6.

---

## 4. Чек-лист после включения, переезда, ребута

```sh
su 0 sh /data/llm/start_llm.sh          # идемпотентно: поднимает adbd, sayd, демон
su 0 tail -3 /data/llm/alog.log         # журнал демона: вопрос/ответ
su 0 tail -3 /data/llm/sayd.log         # cancel sent / vocalize N chars
su 0 tail -3 /data/freeze/freeze.log    # watcher started / froze N
netstat -tln | grep -E '5555|9875'
getprop net.dns1                        # должен быть адрес роутера (192.168.0.1)
```

Ожидаемо: в процессах `llm-alice` и `sh /data/llm/sayd.sh` (проверять по `/proc/*/cmdline`,
`ps` показывает его как `sh`), 9875 слушает, заморозка пишет `froze N`, `updatesd` в состоянии `T`.

---

## 5. Что где лежит

**Колонка, `/data/llm`:**

| Файл | Назначение |
|---|---|
| `llm-alice` | демон (патчи: всегда диалоговая ветка `main.speak`; журнал в `alog.log`) |
| `llm-alice.json` | модель, промпт (экономка), правила маршрутизации, `max_tokens` |
| `sayd.sh` | следит за журналом: на вопрос — `cancel`, на ответ — `vocalize` |
| `frame.awk` | сборка кадров AliceCapability (сверена побайтово с `contrib/alice-say.py`) |
| `start_llm.sh` | автозапуск всего (вызывается из `/system/bin/install-recovery.sh`) |
| `restart_llm.sh` | ручной перезапуск демона |
| `key` (600) | ключ DeepSeek |
| `ca.pem` | CA-бандл (Amazon Root CA 1 для `api.deepseek.com`) |
| `serve.log`, `alog.log`, `sayd.log`, `sayd.pos` | журналы и позиция чтения |
| `llm-alice.upx.bak`, `llm-alice.json.bak`, `.butler` | откат |

**Колонка, остальное:** `/data/freeze/freeze_updatesd.sh` + `freeze.log` (заморозка OTA),
`/system/bin/install-recovery.sh` (хук, оригинал рядом `.real`).

**ПК, папка проекта:** `deploy_bridge.ps1` (восстановление моста), `telnet-run.ps1`,
`llm-alice.patched2` (актуальный бинарник), `llm-alice.json`, `sayd.sh`, `frame.awk`,
`start_llm.sh`, `freeze_updatesd.sh`, `install-recovery.sh` (копия хука), `README.md`,
`boot-root.img` / `boot.img` / `AliceBridge.apk` / `patch_boot.py` — в набор не входят, ссылки: `GET-ROOT.md`.

---

## 6. Если доступ потерян совсем

**Сценарий А. Телнет 2323 открыт, ADB нет.** Root жив. Нужно только поднять сети:
`setprop ctl.start adbd` (телнет) или `deploy_bridge.ps1` (§7).

**Сценарий Б. Ни 2323, ни 5555.** Root потерян (обновление прошивки, сброс, затёртый `boot`).
Восстановление по `README.md` в этой папке: AliceBridge + сервер `78.24.223.83` в DHCP роутера,
заливка `boot-root.img`, затем DNS вернуть на авто. Все файлы (`boot-root.img`, `boot.img`,
`AliceBridge.apk`, `patch_boot.py`) — не в наборе, ссылки: `GET-ROOT.md`.

**Сценарий В. Сброс колонки.** Стирает `/data`: пропадут мост (`/data/llm`), заморозка OTA
(`/data/freeze`) и ключ DeepSeek. Сам `boot` остаётся пропатченным — сброс его не восстанавливает.

> **Важно (проверено 07.12.2026, поправка к прежней версии этого файла).** Когда-то здесь было
> написано «root-телнет и ADB вернутся». На практике после заводского сброса **ADB висит
> `offline`** (вместе с `/data` стёрлись ключи авторизации ADB, а на колонке нет экрана, где
> можно подтвердить новую пару), а **root-телнет 2323 принимает соединение и сразу рвёт**, пока
> станция не пройдёт настройку. Root при этом не потерян — он в `boot`, — но каналы доступа
> восстанавливаются только после привязки станции в приложении, а иногда и повторной заливки
> `boot-root.img`.
>
> **Практический вывод:** не считайте сброс «безопасной кнопкой». Если он нужен — планируйте
> сразу после настройки поставить заморозку (`/data/freeze`) и мост (`deploy_bridge.ps1`),
> иначе станция успеет скачать обновление, которое затрёт `boot` уже насовсем.

---

## 7. Восстановление моста одной командой

```powershell
cd 'D:\DeepSeek Harness Data\Projects\station1-root'
.\deploy_bridge.ps1 -Station 192.168.0.211
```

Скрипт: проверяет доступ, льёт в `/data/llm` бинарник, конфиг, `sayd.sh`, `frame.awk`,
`start_llm.sh`, `freeze_updatesd.sh`, ставит права, проверяет, что хук на месте, запускает
`start_llm.sh` (работающий демон не перезапускает) и печатает состояние.

---

## 8. Грабли (проверено на шкуре)

- `/system` смонтирован `ro`, `su 0` не может remount — только telnet 2323.
- `adb root` не помогает: adbd поднимается как `shell` (`ro.secure=1`).
- **Не перезапускать демон при живом подключении приложения**: после серии `kill` + рестартов
  приложение перестаёт слать запросы. Лучше ребут или пауза в использовании.
- Скрипты класть с **LF**, иначе `sh` их не разбирает; кириллицу не передавать в adb-командах —
  только файлом.
- После ребута `/tmp` отсутствует (rootfs). Поэтому журнал демона перевешен в `/data/llm/alog.log`
  патчем строки в бинарнике; не возвращать обратно.
- `adbd` после загрузки может быть `stopped` — `start_llm.sh` делает `setprop ctl.start adbd`.
- `vins_server_action` (`update_form`) на этой прошивке **не работает**: журнал пишет
  `not picked up, resent`. Озвучка — только через AliceCapability (`START_VOCALIZE`).
- `amixer`/`ShadowMaster` на станции нет и не нужно: её ответ отменяется через `cancelDialog`.
- Правило маршрутизации — поле `rules` в `llm-alice.json` (префиксы фраз). Нет правила — вопрос
  остаётся обычной Алисе.

---

## 9. Типовые сбои

| Симптом | Причина | Действие |
|---|---|---|
| Отвечает обычная Алиса, без шуток | вопрос не попал под правила / демон не запущен | `alog.log`; добавить префикс в `rules`; проверить процесс |
| Долгая тишина, потом ответ | модель/сеть медленные | `alog.log` (время ответа), `ping api.deepseek.com` |
| Её ответ обрывается на полуслове | `cancel` не ушёл вовремя | `sayd.log`: есть ли `cancel sent` |
| Ответ есть в журнале, но не звучит | `sayd` не работает или 9875 не слушает | `netstat`, `sayd.log`, перезапуск `start_llm.sh` |
| `adb device not found` | `adbd` stopped / IP сменился | §2–§3 |
| Кольцо мигает, `Reconnecting to updatesd` | это заморозка, нормально | ничего |
| Прилетело обновление | заморозка не работает | `freeze.log`, состояние `T` у `updatesd` |

---

## 10. Безопасность

- Root-телнет 2323 **без пароля** доступен всей локальной сети. Если это смущает — закрыть
  `iptables` на колонке (в `.context/state.md` это записано как открытый вопрос).
- Ключ DeepSeek: `/data/llm/key`, права `600 root`. Утечка = расход баланса.
- Заморозка OTA — единственное, что защищает root. Не отключать `updatesd`-сторож.

---

## 11. Проверка «живо ли всё» одной строкой (телнет или `adb shell`)

```sh
for p in /proc/[0-9]*; do c=$(tr '\000' ' ' < $p/cmdline 2>/dev/null); case "$c" in *llm-alice*|*sayd*) echo "$p :: $c";; esac; done; netstat -tln | grep -E '5555|9875'; tail -2 /data/llm/sayd.log
```
