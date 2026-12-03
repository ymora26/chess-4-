# Сборка игры

Нужны шаблоны экспорта Godot 4.7.2 (уже установлены в `%APPDATA%\Godot\export_templates\4.7.2.stable`).
Настройки сборок лежат в `export_presets.cfg`, готовые файлы — в папке `build/` (её нет в git).

## Из редактора Godot
Project → Export… → выбрать «Windows Desktop» или «Web» → Export Project → снять галочку «Export With Debug».

## Из командной строки (из папки проекта)
```powershell
& "C:\Users\MAIBEN\Desktop\Новая папка\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --export-release "Windows Desktop" build/windows/ChessBalatro.exe
```
```powershell
& "C:\Users\MAIBEN\Desktop\Новая папка\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --export-release "Web" build/web/index.html
```
Перед сборкой создайте папки `build/windows` и `build/web`, если их нет.

## Windows
`build/windows/ChessBalatro.exe` — один файл (данные игры внутри), его можно просто отправить или загрузить.

## Веб
- Версия без потоков: в браузере не нужны особые заголовки сервера, работает на itch.io как есть. ИИ считает по кусочкам в основном потоке.
- Открыть `index.html` двойным щелчком нельзя — браузер не загрузит игру с диска. Проверить локально:
  ```powershell
  python -m http.server 8060 --directory build/web
  ```
  и открыть http://localhost:8060.
- На itch.io: заархивировать **содержимое** `build/web` (не саму папку) в zip, загрузить, отметить «This file will be played in the browser». Размер окна — 1280×720.
- Звук в браузере включается после первого клика (так устроены браузеры).
- В браузере нет системных шрифтов: символы, которых нет во встроенном шрифте Godot (например стрелки →), будут квадратиками. Проверено: сейчас таких в игре нет.