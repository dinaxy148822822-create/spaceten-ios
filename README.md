# Spaceten iOS

Неофициальное iOS-приложение для [spaceten](https://144.31.192.138) — порт сайта
spaceten (https://144.31.192.138) на iPhone.

Веб-слой приложения — это интерфейс самого сайта spaceten: то же ядро (`core.js`,
`frame.js`, `site.js`, `panel.js`, `mood.js`, `theme.js`), та же логика, тот же
адрес https://144.31.192.138, что и на компьютере. Приложение не переписывает сайт,
а открывает его внутри iPhone через WKWebView и подменяет только канал связи
`window.ipc.postMessage` одной строкой вставки в Swift — весь JavaScript сайта
остаётся как есть.

## Как это работает

1. Сайт spaceten отдаёт свой интерфейс по адресу https://144.31.192.138.
2. Приложение загружает его в WKWebView (App/WebViewController.swift).
3. Всё, что сайт посылает в `window.ipc.postMessage`, приложение принимает через
   мост App/Bridge.swift и выполняет нативно — так же, как это делает Rust-хост
   в настольной версии [spaceten-web-desktop](https://github.com/fucksynth/spaceten-web-desktop).
4. Файлы сайта (`web/*.js`) берутся напрямую из апстрима v0.6.2 и не изменяются.

## Что внутри

```
App/                 Swift: оболочка, мост, уведомления, тосты, свои страницы
scripts/fetch-upstream.sh   берёт web/ и extras/ из апстрима на теге v0.6.2
project.yml          проект Xcode через XcodeGen (сам .xcodeproj не хранится)
.github/workflows/ios.yml   сборка .ipa на macOS-раннере GitHub
FIDELITY.md          что совпадает с десктопом, что нет и почему
```

## Сборка .ipa

Mac не нужен. GitHub Actions собирает .ipa сам (ветка main, workflow `ipa`).
Через ~10 минут после пуша артефакт `Spaceten-unsigned-ipa` появится во вкладке Actions.

По умолчанию приложение открывает https://144.31.192.138, идентификатор —
`com.example.spaceten`. Меняются в `Settings → Secrets and variables → Actions →
Variables` (`SPACETEN_SITE`, `SPACETEN_BUNDLE_ID`) или в `project.yml`.

## Поставить на iPhone

1. Скачайте артефакт `Spaceten-unsigned-ipa`, внутри `Spaceten-unsigned.ipa`.
2. Поставьте на Windows [Sideloadly](https://sideloadly.io) (или AltStore PAL).
3. Подключите iPhone кабелем, перетащите `.ipa` в Sideloadly, введите Apple ID.
4. На iPhone: `Настройки → Основные → VPN и управление устройством` → доверьте профилю.

Цена бесплатного Apple ID: подпись живёт 7 дней, потом повторить.
С аккаунтом разработчика ($99/год) — TestFlight на 90 дней без кабеля.

## Статус

Код ни разу не компилировался: в песочнице нет Swift и Xcode. Сборка проверит всё
сразу. Первый запуск workflow может потребовать правок в коде или в project.yml.

## Лицензия

Апстрим MIT. Условие MIT (сохранить копирайт автора) выполняет файл
`Resources/UPSTREAM-LICENSE`, который кладёт `fetch-upstream.sh`. Этот порт — MIT,
см. [LICENSE](LICENSE).

---

**this is not an official spaceten app**

**this is not an official spaceten app**
