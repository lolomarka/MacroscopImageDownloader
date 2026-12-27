# MacroscopImageDownloader

Ветка `librewpf` запускает один и тот же интерфейс WPF на Windows и Linux. В окне **Three Image Loader** расположены 30 ячеек (5 × 6). В каждой можно указать URL изображения, запустить загрузку кнопкой **Start** и остановить её кнопкой **Stop**. **Download All** запускает все доступные загрузки.

Проверено открытие окна на Windows и в Debian 13 x86-64 под WSL 2 с WSLg. В WSL окно размером 1280 × 800 отобразилось через X11 с программным рендерером Mesa Lavapipe. Загрузку изображений по сети, аппаратное ускорение и запуск на отдельной Linux-машине не проверяли.

## Получение проекта

Для сборки нужны Git, .NET SDK 10 или совместимый более новый SDK с поддержкой .NET 10 и доступ к NuGet. На машине проверки установлены SDK 10.0.116 и 11.0.101. Команды ниже выполняются из корня репозитория.

```sh
git clone --branch librewpf https://github.com/lolomarka/MacroscopImageDownloader.git
cd MacroscopImageDownloader
dotnet --list-sdks
```

Проект использует [LibreWPF.Sdk 0.1.0-preview.74](https://github.com/wieslawsoltes/LibreWPF) и Magick.NET-Q8-AnyCPU 14.17.2. Целевая платформа `net10.0-windows` сохраняет контракт WPF. Для Linux оставьте её без изменений и укажите `-r linux-x64` при публикации. SDK и пакеты восстанавливаются при сборке.

## Windows

В PowerShell выполните

```powershell
dotnet run --project MacroscopImageDownloader -c Release
```

После сборки приложение можно открыть напрямую

```powershell
.\MacroscopImageDownloader\bin\Release\net10.0-windows\MacroscopImageDownloader.exe
```

Для режима с дополнительной панелью **Fill All** запустите `dotnet run --project MacroscopImageDownloader -c Debug`. В этой конфигурации для AnyCPU задан символ `TEST`. Панель позволяет заполнить все ячейки одним адресом.

## Linux x64 и WSL 2

### 1. Соберите автономную Linux-версию

Это можно сделать в PowerShell на Windows, даже если в WSL нет SDK или доступа к NuGet.

```sh
dotnet publish MacroscopImageDownloader -c Release -r linux-x64 --self-contained true
```

Результат находится в `MacroscopImageDownloader/bin/Release/net10.0-windows/linux-x64/publish/`. В папку включена среда выполнения .NET. Для переноса на другую машину скопируйте **всю папку publish**. Графические библиотеки и шрифты предоставляет Linux.

### 2. Проверьте графическую среду

Для WSL выполните в PowerShell

```powershell
wsl --list --verbose
wsl --version
wsl -d Debian
```

У дистрибутива должна быть версия WSL 2, а в выводе версий должна присутствовать WSLg. Если дистрибутив называется иначе, подставьте его имя вместо `Debian`. На обычном Linux откройте терминал в графическом сеансе с X11 или XWayland.

В Linux проверьте дисплей и текущий каталог

```bash
echo "$DISPLAY"
ls /tmp/.X11-unix
pwd
```

На тестовой машине значения были `:0` и `X0`. Если WSL открылся в домашней папке, перейдите в каталог клона через `cd "/mnt/c/путь/к/MacroscopImageDownloader"`.

### 3. Установите зависимости в Debian 13

Для нового окружения с доступом к сети используйте системные пакеты. Этот вариант предполагает права sudo.

```bash
sudo apt update
sudo apt install libicu76 libssl3t64 libx11-6 libx11-xcb1 libxrandr2 libxi6 \
  libxinerama1 libxcursor1 libxkbcommon0 xkb-data libfontconfig1 fonts-dejavu-core \
  libvulkan1 mesa-vulkan-drivers x11-utils
```

### 4. Запустите приложение из Linux

Из корня клона выполните

```bash
cd MacroscopImageDownloader/bin/Release/net10.0-windows/linux-x64/publish
chmod +x ./MacroscopImageDownloader
./MacroscopImageDownloader
```

Если подходящий GPU недоступен, выберите программный Vulkan-драйвер Lavapipe для одного запуска из той же папки

```bash
icd=$(find /usr/share/vulkan/icd.d -name 'lvp*.json' -print -quit)
test -n "$icd" && VK_DRIVER_FILES="$icd" ./MacroscopImageDownloader
```

Если файл не найден, проверьте установку `mesa-vulkan-drivers`. Программная отрисовка использует CPU и может заметно увеличить нагрузку.

## Повторный запуск в подготовленном WSL без сети

На машине проверки WSL не смог включить сеть в режиме Mirrored (ошибка `0x8007054f`). Поэтому пакеты Debian загрузили через Windows, сверили SHA-256 с индексом APT и распаковали локально. Системные настройки WSL не меняли.

Для этого окружения после публикации достаточно выполнить из корня репозитория в PowerShell

```powershell
.\Run-WSL.cmd
```

[Run-WSL.cmd](Run-WSL.cmd) открывает Debian и вызывает [run-wsl.sh](run-wsl.sh). Из Debian тот же сценарий запускается командой `bash ./run-wsl.sh`. Он ожидает каталог `~/.local/share/macroscop-wsl` со следующими файлами

| Путь относительно каталога | Назначение |
| --- | --- |
| `usr/lib/x86_64-linux-gnu/` | Локальные библиотеки, включая `libvulkan_lvp.so` |
| `usr/share/fonts/` и `fonts.conf` | Шрифты и конфигурация Fontconfig |
| `usr/share/X11/xkb/` | Данные клавиатуры |
| `lvp.json` | Описание драйвера Lavapipe для Vulkan |

Эти файлы и результаты публикации в Git не входят. **На новой машине с системными пакетами используйте прямой запуск из шага 4.** Сценарий задаёт пути к локальным библиотекам и принудительно выбирает Lavapipe.

Чтобы повторить локальную настройку, подготовьте на машине с сетью каталог с пакетами `.deb` для Debian 13 amd64 из шага 3 и всеми недостающими зависимостями целевой системы. В Debian из каталога с проверенными пакетами выполните

```bash
r="$HOME/.local/share/macroscop-wsl"
mkdir -p "$r"
for f in ./*.deb; do dpkg-deb -x "$f" "$r" || exit 1; done
echo "<fontconfig><dir>$r/usr/share/fonts</dir><cachedir>$r/cache</cachedir></fontconfig>" > "$r/fonts.conf"
sed "s|/usr/lib/|$r/usr/lib/|g" "$r"/usr/share/vulkan/icd.d/lvp*.json > "$r/lvp.json"
LD_LIBRARY_PATH="$r/usr/lib/x86_64-linux-gnu" ldd "$r/usr/lib/x86_64-linux-gnu/libvulkan_lvp.so"
```

Если `ldd` выводит `not found`, добавьте пакеты с указанными библиотеками. После этого вернитесь в корень клона и запустите `bash ./run-wsl.sh`.

## Проверка и диагностика

- **Окно открылось.** В другом терминале того же сеанса выполните `xwininfo -name "Three Image Loader"`. Значение `Map State: IsViewable` подтверждает, что окно отображается. Для локальной установки выполните `LD_LIBRARY_PATH="$HOME/.local/share/macroscop-wsl/usr/lib/x86_64-linux-gnu" "$HOME/.local/share/macroscop-wsl/usr/bin/xwininfo" -name "Three Image Loader"`.
- **Ошибка при создании окна в wgpuInstanceCreateSurface.** На тестовой машине помогли установка библиотек Vulkan и явный выбор Lavapipe. Проверьте также `DISPLAY` и наличие сокета X11.
- **Нет исполняемого файла.** Повторите публикацию с `-r linux-x64`. Для Linux запускайте файл без расширения `.exe`.
- **Кнопка Start недоступна.** Вставьте прямой HTTP(S)-адрес изображения. Путь должен заканчиваться на `.jpg`, `.jpeg`, `.png`, `.gif`, `.bmp`, `.wmp`, `.tiff`, `.tif`, `.ico`, `.heic` или `.heif`. Это список расширений из проверки URL. Возможность декодирования зависит от формата и платформы.
- **Окно есть, но изображения не загружаются.** Проверьте доступ к серверу именно из Linux. Команды `ip route` и `getent hosts имя-сервера` помогут проверить маршрут и DNS. При переходе WSL в режим `None` графический интерфейс может работать без доступа в интернет.
