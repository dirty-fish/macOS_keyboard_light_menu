# KeyboardLightMenu

Маленькая macOS-утилита в menu bar для управления подсветкой клавиатуры.

KeyboardLightMenu добавляет иконку клавиатуры в верхнюю строку меню macOS. По клику открывается компактное окно со слайдером яркости, переключателем `Auto` и кнопкой выхода. Никаких аккаунтов, аналитики, лишних окон и тяжелого фонового сервиса.

## Зачем

На некоторых Mac управление подсветкой клавиатуры спрятано не там, где удобно, или зависит от системных настроек. Эта утилита делает одну вещь: кладет управление подсветкой в один клик.

Что умеет:

- вручную менять яркость подсветки клавиатуры;
- возвращать автоматический режим macOS;
- жить только в menu bar, без иконки в Dock;
- восстанавливать автоматический режим при выходе.

Это персональная утилита, а не App Store-продукт. Цель простая: сделать одну маленькую macOS-задачу быстрой и приятной.

## Возможности

- Приложение только в menu bar через `LSUIElement`.
- Нативный Cocoa UI на Objective-C.
- Слайдер ручной яркости подсветки.
- Переключатель `Auto` для автоматической яркости macOS.
- Плавное обновление слайдера, когда включен auto mode.
- Возврат автоматического режима при выходе и при `SIGTERM`.
- Без внешних зависимостей и package manager.
- Иконка приложения генерируется во время сборки.
- Есть сборка drag-to-Applications DMG.

## Совместимость

KeyboardLightMenu рассчитан на macOS 12.0 и новее.

Важный момент: Apple не дает публичного стабильного API для управления подсветкой клавиатуры. Поэтому приложение динамически загружает приватный `CoreBrightness.framework` и использует Objective-C API `KeyboardBrightnessClient`.

Из-за этого:

- приложение предназначено для личного использования;
- оно не подходит для App Store;
- оно может перестать работать на будущих версиях macOS;
- оно может не работать на некоторых Mac, внешних клавиатурах или конфигурациях железа;
- macOS может показывать предупреждения безопасности для неподписанной или ad-hoc signed сборки.

## Установка из DMG

Если у вас уже есть `build/KeyboardLightMenu.dmg`:

1. Откройте DMG.
2. Перетащите `KeyboardLightMenu.app` в `Applications`.
3. Откройте `Applications`.
4. Нажмите Control-click по `KeyboardLightMenu.app` и выберите `Open`.
5. Если macOS скажет, что разработчик не проверен, подтвердите запуск через `Open`.

Если macOS полностью блокирует запуск, откройте:

```text
System Settings -> Privacy & Security
```

Затем нажмите `Open Anyway` для `KeyboardLightMenu` и запустите приложение снова.

## Сборка из исходников

Требования:

- macOS 12.0+
- Xcode Command Line Tools
- `make`
- `clang`
- `iconutil`
- `codesign`
- `hdiutil`, если нужно собрать DMG

Установить Xcode Command Line Tools:

```sh
xcode-select --install
```

Собрать приложение:

```sh
make
```

Собрать и запустить:

```sh
make run
```

Или открыть app bundle напрямую:

```sh
open build/KeyboardLightMenu.app
```

Установить в пользовательскую папку Applications:

```sh
make install-user
```

Собрать DMG:

```sh
make dmg
```

Очистить generated files:

```sh
make clean
```

## Структура проекта

```text
.
|-- Info.plist
|-- Makefile
|-- Packaging/
|   `-- README - Install.txt
|-- Sources/
|   |-- main.m
|   |-- MenuBarAppDelegate.h
|   |-- MenuBarAppDelegate.m
|   |-- KeyboardBacklightController.h
|   `-- KeyboardBacklightController.m
`-- Tools/
    `-- IconMaker.m
```

Папка `build/` генерируется при сборке. В ней лежат собранное приложение, iconset, helper binary и DMG, если запускался `make dmg`.

## Как это работает

Приложение запускается как обычное Cocoa-приложение, но в `Info.plist` включено:

```text
LSUIElement = 1
```

Поэтому оно не появляется в Dock и работает как menu bar utility.

При запуске `MenuBarAppDelegate` создает:

- `NSStatusItem` с системной иконкой `keyboard.fill`;
- `NSPopover` со слайдером, чекбоксом `Auto` и кнопкой выхода;
- `KeyboardBacklightController`, который общается с macOS API подсветки клавиатуры.

`KeyboardBacklightController` динамически загружает:

```text
/System/Library/PrivateFrameworks/CoreBrightness.framework
```

Затем использует приватные selectors:

- `copyKeyboardBacklightIDs`
- `brightnessForKeyboard:`
- `setBrightness:fadeSpeed:commit:forKeyboard:`
- `setBrightness:forKeyboard:`
- `isAutoBrightnessEnabledForKeyboard:`
- `enableAutoBrightness:forKeyboard:`

Когда пользователь двигает слайдер, приложение сначала выключает auto mode, а затем выставляет яркость. Когда auto mode включается обратно, controller отпускает private client, чтобы macOS снова сама управляла автоматической подсветкой.

## Make targets

| Target | Что делает |
| --- | --- |
| `make` | Собирает `build/KeyboardLightMenu.app` и генерирует `AppIcon.icns`. |
| `make run` | Собирает и открывает приложение. |
| `make install-user` | Копирует приложение в `~/Applications` и регистрирует его в Launch Services. |
| `make dmg` | Создает `build/KeyboardLightMenu.dmg` с приложением и ссылкой на Applications. |
| `make clean` | Удаляет `build/`. |

## Диагностика

### Иконка не появилась в menu bar

Проверьте, запущено ли приложение:

```sh
pgrep -fl KeyboardLightMenu
```

Если приложение запущено, но иконки не видно, возможно, в menu bar слишком много элементов. Попробуйте закрыть часть menu bar apps или освободить место в верхней строке.

### macOS не дает открыть приложение

Для локальной или ad-hoc signed сборки используйте Control-click -> `Open`, либо разрешите запуск в:

```text
System Settings -> Privacy & Security
```

### Яркость не меняется

Текущий Mac, клавиатура или версия macOS могут не отдавать управляемое устройство подсветки через `CoreBrightness.framework`.

Откройте Console.app и поищите сообщения от `KeyboardLightMenu`. Такое сообщение означает, что приватный API недоступен:

```text
KeyboardBrightnessClient is unavailable on this macOS build.
```

### Auto mode ведет себя странно

Автоматическая подсветка управляется macOS и зависит от датчиков, системных настроек и конкретной клавиатуры. Попробуйте выключить и снова включить `Auto`, затем выйти из приложения, чтобы оно восстановило автоматический режим.

## Ограничения

- Используются приватные macOS API.
- Нет notarization и Developer ID signing.
- Нет окна настроек.
- Нет launch-at-login helper.
- Нет глобальных shortcuts.
- Нет гарантии работы на будущих версиях macOS.

## Заметки для разработки

В проекте специально нет полноценного Xcode project. Приложение собирается напрямую через `clang` из `Makefile`:

```sh
clang -fobjc-arc -Wall -Wextra -Wno-unused-parameter \
  -framework Cocoa \
  -o build/KeyboardLightMenu.app/Contents/MacOS/KeyboardLightMenu \
  Sources/*.m
```

App bundle подписывается ad-hoc подписью:

```sh
codesign --force --sign - build/KeyboardLightMenu.app
```

Для публичного распространения стоит заменить ad-hoc signing на Developer ID signing и notarization.

## Что можно улучшить

- Автозапуск при входе в систему.
- Опциональный процент рядом со слайдером.
- Горячие клавиши для увеличения/уменьшения яркости.
- Более понятное состояние, когда устройство подсветки недоступно.
- Developer ID signing и notarized DMG.
- `.gitignore` для generated build artifacts, если репозиторий будет source-only.

## Лицензия

Файл лицензии пока не добавлен. Перед публикацией репозитория лучше добавить лицензию, если предполагается, что другие люди смогут использовать, менять или распространять код.
