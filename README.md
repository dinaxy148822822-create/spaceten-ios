# spaceten на iPhone

iOS-оболочка для [spaceten-web-desktop](https://github.com/fucksynth/spaceten-web-desktop) v0.6.2.
Веб-слой (`web/*.js`) берётся из апстрима как есть и не правится: весь мост
`window.ipc.postMessage` подменён одной строкой вставки в Swift.

Собирать на Mac не нужно. Mac даёт GitHub Actions, подпись потом.

## Что сделать (3 шага, ~10 минут)

1. Залейте эту папку в свой репозиторий на GitHub (можно приватный).
2. В `Settings → Actions → General` разрешите workflows, во вкладке `Actions` нажмите
   `ipa → Run workflow`.
3. Через ~10 минут скачайте артефакт `Spaceten-unsigned-ipa`, внутри `Spaceten-unsigned.ipa`.

Перед запуском поправьте в `Settings → Secrets and variables → Actions → Variables`:

| Переменная | Зачем | Пример |
|---|---|---|
| `SPACETEN_SITE` | адрес сайта, который открывает приложение | `https://spaceten.example` |
| `SPACETEN_BUNDLE_ID` | идентификатор приложения, должен быть свободен | `com.sabnar.spaceten` |

По умолчанию стоит `https://144.31.192.138` и `com.example.spaceten`.

**Если апстрим-репозиторий приватный.** Шаг «взять веб-слой» на раннере GitHub
скачивает `fucksynth/spaceten-web-desktop` анонимно и у приватного репозитория
получит отказ. Любой из вариантов:

1. Сделать апстрим публичным (README у него уже рассчитан на публичность).
2. Добавить секрет `UPSTREAM_TOKEN` (GitHub PAT с правом чтения этого репозитория):
   `Settings → Secrets and variables → Actions → New repository secret`.
3. Положить `web/*.js` прямо в этот репозиторий в `Resources/Web/` и убрать
   `Resources/Web/` из `.gitignore` — скрипт тогда просто пропустит скачивание.


## Как поставить на iPhone с Windows

Готовый `.ipa` ставится без Mac и без $99:

1. Поставьте на Windows [Sideloadly](https://sideloadly.io) (или AltStore PAL).
2. Подключите iPhone кабелем, перетащите `.ipa` в Sideloadly, введите Apple ID.
3. На iPhone: `Настройки → Основные → VPN и управление устройством` → доверьте профилю.

Цена бесплатного Apple ID: подпись живёт 7 дней, потом повторить. С аккаунтом
разработчика ($99/год) то же самое даёт TestFlight на 90 дней без кабеля.

## Подпись и TestFlight через CI

В workflow есть второй job `signed`. Он выключен, пока не заданы:

- Variables: `ENABLE_SIGNING=true`, при желании `UPLOAD_TESTFLIGHT=true`
- Secrets: `TEAM_ID`, `DIST_CERT_P12`, `DIST_CERT_PASSWORD`, `PROVISION_PROFILE`,
  `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` (все в base64, где это файлы)

## Что внутри

```
App/                 Swift: оболочка, мост, уведомления, тосты, свои страницы
scripts/fetch-upstream.sh   берёт web/ и extras/ из апстрима на теге v0.6.2
project.yml          проект Xcode через XcodeGen (сам .xcodeproj не хранится)
.github/workflows/ios.yml   сборка .ipa на macOS-раннере GitHub
FIDELITY.md          что совпадает с десктопом, что нет и почему
```

## Честно о статусе

Код ни разу не компилировался: в песочнице нет Swift и Xcode. Сборка проверит всё сразу.
Первый запуск workflow может потребовать правок в коде или в project.yml.
Пришлите лог упавшей сборки, доделаю.

## Лицензия

Апстрим MIT. Условие MIT (сохранить копирайт автора) выполняет файл
`Resources/UPSTREAM-LICENSE`, который кладёт `fetch-upstream.sh`.


---

**this is not an official spaceten app**
