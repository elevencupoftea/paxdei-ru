#!/usr/bin/env bash
# Pax Dei RU — удаление русского перевода (Linux / Steam Deck, Proton).
# Использование: ./uninstall-linux.sh [путь к .../steamapps/common/PaxDei]
set -euo pipefail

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

RU="$GAME/PaxDei/Content/Localization/PaxDei/ru"
if [ -d "$RU" ]; then rm -rf "$RU"; echo "Перевод удалён."; else echo "Перевод не найден."; fi

PREFIX="${PAXDEI_PREFIX:-$HOME/.local/share/Steam/steamapps/compatdata/1995520/pfx}"
INI=""
for p in \
  "$PREFIX/drive_c/users/steamuser/AppData/Local/PaxDei/Saved/Config/WindowsClient/Engine.ini" \
  "$HOME/.steam/steam/steamapps/compatdata/1995520/pfx/drive_c/users/steamuser/AppData/Local/PaxDei/Saved/Config/WindowsClient/Engine.ini" \
  "$HOME/.var/app/com.valvesoftware.Steam/data/Steam/steamapps/compatdata/1995520/pfx/drive_c/users/steamuser/AppData/Local/PaxDei/Saved/Config/WindowsClient/Engine.ini"; do
  [ -f "$p" ] && INI="$p" && break
done

if [ -n "$INI" ] && ! head -c 2 "$INI" | od -An -tx1 | grep -qi 'ff fe'; then
  if [ -f "$INI.bak-paxdei-ru" ]; then
    mv "$INI.bak-paxdei-ru" "$INI"
    echo "Конфиг восстановлен из бэкапа."
  else
    sed -i '/^[[:space:]]*Culture[[:space:]]*=[[:space:]]*ru[[:space:]]*$/d' "$INI"
    echo "Culture=ru убрана из конфига."
  fi
fi
