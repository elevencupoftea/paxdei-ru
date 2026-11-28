#!/usr/bin/env bash
# Pax Dei RU — установка фанатского русского перевода (Linux / Steam Deck, Proton).
# Использование: ./install-linux.sh [путь к .../steamapps/common/PaxDei]
set -euo pipefail
BASE="$(cd "$(dirname "$0")" && pwd)"

GAME="${1:-}"
if [ -z "$GAME" ]; then
  for p in \
    "$HOME/.local/share/Steam/steamapps/common/PaxDei" \
    "$HOME/.steam/steam/steamapps/common/PaxDei" \
    "$HOME/.var/app/com.valvesoftware.Steam/data/Steam/steamapps/common/PaxDei"; do
    [ -d "$p/PaxDei/Content" ] && GAME="$p" && break
  done
fi
if [ -z "$GAME" ]; then
  read -rp "Папка игры не найдена. Введи путь к .../steamapps/common/PaxDei: " GAME
fi
[ -d "$GAME/PaxDei/Content" ] || { echo "Путь неверный."; exit 1; }

# 1. Файл перевода
cp -r "$BASE/PaxDei/." "$GAME/PaxDei/"
echo "Файл перевода: $GAME/PaxDei/Content/Localization/PaxDei/ru/"

# 2. Язык: Culture=ru в конфиге Proton-префикса (оригинал сохраняется рядом как .bak)
PREFIX="${PAXDEI_PREFIX:-$HOME/.local/share/Steam/steamapps/compatdata/1995520/pfx}"
INI=""
for p in \
  "$PREFIX/drive_c/users/steamuser/AppData/Local/PaxDei/Saved/Config/WindowsClient/Engine.ini" \
  "$HOME/.steam/steam/steamapps/compatdata/1995520/pfx/drive_c/users/steamuser/AppData/Local/PaxDei/Saved/Config/WindowsClient/Engine.ini" \
  "$HOME/.var/app/com.valvesoftware.Steam/data/Steam/steamapps/compatdata/1995520/pfx/drive_c/users/steamuser/AppData/Local/PaxDei/Saved/Config/WindowsClient/Engine.ini"; do
  [ -f "$p" ] && INI="$p" && break
done

if [ -z "$INI" ]; then
  echo "Engine.ini не найден. Запусти игру один раз и повтори установку,"
  echo "или добавь '-culture=ru' в параметры запуска Steam (свойства Pax Dei)."
  exit 0
fi

# Если игра ведёт конфиг в UTF-16 — не рискуем испортить файл, советуем параметр запуска.
if head -c 2 "$INI" | od -An -tx1 | grep -qi 'ff fe'; then
  echo "Engine.ini в UTF-16. Язык проще включить параметром запуска Steam:"
  echo "добавь -culture=ru в параметры запуска Pax Dei в Steam."
  exit 0
fi

[ -f "$INI.bak-paxdei-ru" ] || cp "$INI" "$INI.bak-paxdei-ru"
grep -q '^[[:space:]]*Culture[[:space:]]*=[[:space:]]*ru[[:space:]]*$' "$INI" \
  || printf '\n[Internationalization]\nCulture=ru\n' >> "$INI"

# Предупреждение, если перевод собран под другой build игры
GV="$BASE/game-version.json"; BI="$GAME/build_info.json"
if [ -f "$GV" ] && [ -f "$BI" ]; then
  want=$(grep -o '"game_build_id"[^,}]*' "$GV" | grep -o '[0-9]\+' | head -n1)
  have=$(grep -o '"build_id"[^,}]*' "$BI" | grep -o '[0-9]\+' | head -n1)
  if [ -n "$want" ] && [ -n "$have" ] && [ "$want" != "$have" ]; then
    echo ""
    echo "Внимание: перевод собран для build $want, у тебя build $have."
    echo "Часть текста может остаться английской. Проверь, не вышло ли обновление перевода."
  fi
fi

echo "Готово. Запускай игру — язык будет русский."
