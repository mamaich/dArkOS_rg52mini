#!/bin/bash
#
# Install OldBits Hub (Options -> Tools): OldBits Hub, from its makers' server, into Ports.
# The owner, 2026-12-28: like Install PortMaster, for those who want it; its games run well here.
#
# OldBits Hub (https://oldbits.net) is a store of PC, Xbox and PS2 games rebuilt to run natively on
# ARM handhelds; the Hub itself is free, and its games download inside it. It is closed and not ours
# to hand on (its NOTICE.txt: not licensed for redistribution), so the image carries only this
# installer, and the Hub comes from oldbits.net when the user asks for it. The site's instructions
# are to unpack the package right inside ports: "OldBits Hub.sh" beside an "oldbits-hub" folder.
# The Hub makes the folder for its games, roms/oldbits, on its first start, and updates itself.
#
# What to download comes from the server's catalog, /api/v1/catalog?kind=web, which the site's own
# download button reads: the package's address, size and SHA-256. The download must match that
# SHA-256, and the package may hold only those two names. Nothing of the device is sent.
#  - Not installed: what it is, then Install or Exit.
#  - Installed (either name in ports): Install again (over it; whatever the Hub keeps in its folder
#    stays, its games in roms/oldbits too) or Exit.
# Then EmulationStation restarts, so that Ports lists it.
# English, or Russian when ES's language is "ru".
#
# For testing, from the environment only: OLDBITS_LANG=en|ru, OLDBITS_PORTS=<dir> in place of
# /roms/ports, OLDBITS_NORESTART=1 (no ES restart at the end).

# sbin for systemctl from an ssh session.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH

ME=oldbits-hub-install.sh
API="https://oldbits.net/api/v1/catalog?kind=web"
PORTS=${OLDBITS_PORTS:-/roms/ports}
LAUNCHER="OldBits Hub.sh"
FOLDER=oldbits-hub
W=76
TMP=

LNG=${OLDBITS_LANG:-}
if [ -z "$LNG" ]; then
  LNG=en
  grep -q '<string name="Language" value="ru"' /home/ark/.emulationstation/es_settings.cfg 2>/dev/null && LNG=ru
fi

# The messages. Those with values take them from the variables set when they are shown.
m() {
  case "$LNG:$1" in
  en:back) echo "Install OldBits Hub" ;;
  ru:back) echo "Установка OldBits Hub" ;;
  en:title) echo "OldBits Hub" ;;
  ru:title) echo "OldBits Hub" ;;
  en:start) echo "Starting Install OldBits Hub.  Please wait..." ;;
  ru:start) echo "Запуск установки OldBits Hub. Подождите..." ;;
  en:ok) echo "OK" ;;
  ru:ok) echo "OK" ;;
  en:install) echo "Install" ;;
  ru:install) echo "Установить" ;;
  en:again) echo "Install again" ;;
  ru:again) echo "Установить заново" ;;
  en:exit) echo "Exit" ;;
  ru:exit) echo "Выход" ;;

  en:intro) echo "OldBits Hub is a store of PC, Xbox and PS2 games rebuilt by OldBits (oldbits.net) to run natively on ARM handhelds. The Hub is free; its games are downloaded inside it.\n\nIt is not part of dArkOS: a closed program of a third party, downloaded now from oldbits.net and put into Ports. It needs Wi-Fi.\n\nInstall it?" ;;
  ru:intro) echo "OldBits Hub — магазин игр для ПК, Xbox и PS2, которые OldBits (oldbits.net) пересобрали для работы прямо на ARM-консолях. Сам Hub бесплатный, игры скачиваются в нём.\n\nЭто не часть dArkOS: закрытая программа сторонних авторов. Она будет скачана с oldbits.net и установлена в Ports. Нужен Wi-Fi.\n\nУстановить?" ;;
  en:installed) echo "OldBits Hub is installed already: Ports -> OldBits Hub. It updates itself.\n\nInstall it again over the present one? Its games and saves stay." ;;
  ru:installed) echo "OldBits Hub уже установлен: Ports -> OldBits Hub. Он обновляется сам.\n\nУстановить его заново поверх? Игры и сохранения останутся." ;;
  en:connecting) echo "\nAsking oldbits.net for the current OldBits Hub..." ;;
  ru:connecting) echo "\nУзнаю у oldbits.net текущую версию OldBits Hub..." ;;
  en:downloading) echo "\nDownloading OldBits Hub $VER ($MB MB)..." ;;
  ru:downloading) echo "\nСкачиваю OldBits Hub $VER ($MB МБ)..." ;;
  en:unpacking) echo "\nPutting OldBits Hub into Ports..." ;;
  ru:unpacking) echo "\nУстанавливаю OldBits Hub в Ports..." ;;
  en:no_net) echo "oldbits.net could not be reached.\n\nConnect to Wi-Fi (Options -> Wi-Fi) and run Install OldBits Hub again." ;;
  ru:no_net) echo "Не удалось связаться с oldbits.net.\n\nПодключитесь к Wi-Fi (Options -> Wi-Fi) и запустите установку ещё раз." ;;
  en:bad_answer) echo "oldbits.net's answer did not name a package this installer can use. Perhaps the site has changed.\n\nNothing has been changed." ;;
  ru:bad_answer) echo "В ответе oldbits.net нет пакета, который этот установщик может взять. Возможно, сайт изменился.\n\nНичего не изменено." ;;
  en:no_space) echo "There is not enough free space for OldBits Hub on the card: it needs $NEED MB.\n\nNothing has been changed." ;;
  ru:no_space) echo "На карте не хватает места для OldBits Hub: нужно $NEED МБ.\n\nНичего не изменено." ;;
  en:dl_failed) echo "The download failed.\n\nCheck Wi-Fi and run Install OldBits Hub again. Nothing has been changed." ;;
  ru:dl_failed) echo "Скачать не удалось.\n\nПроверьте Wi-Fi и запустите установку ещё раз. Ничего не изменено." ;;
  en:bad_sum) echo "The downloaded file is not the one oldbits.net named (its SHA-256 differs).\n\nRun Install OldBits Hub again. Nothing has been changed." ;;
  ru:bad_sum) echo "Скачанный файл не совпадает с тем, что назвал oldbits.net (другая SHA-256).\n\nЗапустите установку ещё раз. Ничего не изменено." ;;
  en:bad_pkg) echo "The package does not look like OldBits Hub's (it should hold \"OldBits Hub.sh\" and the \"oldbits-hub\" folder only).\n\nNothing has been changed." ;;
  ru:bad_pkg) echo "Пакет не похож на OldBits Hub (в нём должны быть только \"OldBits Hub.sh\" и папка \"oldbits-hub\").\n\nНичего не изменено." ;;
  en:copy_failed) echo "OldBits Hub could not be put into $PORTS.\n\nRun Install OldBits Hub again." ;;
  ru:copy_failed) echo "Не удалось записать OldBits Hub в $PORTS.\n\nЗапустите установку ещё раз." ;;
  en:done) echo "OldBits Hub $VER is installed: Ports -> OldBits Hub.\n\nOn its first start it makes the folder for its games, roms/oldbits.\n\nEmulationStation restarts now, so that Ports lists it." ;;
  ru:done) echo "OldBits Hub $VER установлен: Ports -> OldBits Hub.\n\nПри первом запуске он создаст папку для игр, roms/oldbits.\n\nСейчас EmulationStation перезапустится, чтобы OldBits Hub появился в Ports." ;;
  *) echo "$1" ;;
  esac
}

# The height a box needs for the text $1 at width $W, with $2 lines of its own (frame, buttons):
# its lines wrapped word by word as dialog does, a little narrower (as in ddr928-tool.sh).
hgt() {
  local - t p word len n=0 w=$((W - 6))
  set -f
  t=$(printf '%b' "$1")
  while IFS= read -r p; do
    len=0
    n=$((n + 1))
    for word in $p; do
      if [ $len -eq 0 ]; then
        len=${#word}
      elif [ $((len + 1 + ${#word})) -le $w ]; then
        len=$((len + 1 + ${#word}))
      else
        n=$((n + 1)); len=${#word}
      fi
    done
  done <<< "$t"
  n=$((n + $2))
  [ $n -gt 30 ] && n=30
  echo $n
}

info() { dialog --backtitle "$(m back)" --title "$(m title)" --infobox "$1" "$(hgt "$1" 2)" $W > /dev/tty1; }
msg() { dialog --backtitle "$(m back)" --title "$(m title)" --no-collapse --ok-label "$(m ok)" --msgbox "$1" "$(hgt "$1" 6)" $W > /dev/tty1; }
ask() {   # $1 text, $2 yes label, $3 no label
  dialog --backtitle "$(m back)" --title "$(m title)" --no-collapse --yes-label "$2" --no-label "$3" \
    --yesno "$1" "$(hgt "$1" 6)" $W > /dev/tty1
}

pad_off() { pgrep -f gptokeyb | sudo xargs -r kill -9 2>/dev/null; }
pad_on() {
  pad_off
  sudo chmod 666 /dev/uinput
  export SDL_GAMECONTROLLERCONFIG_FILE="/opt/inttools/gamecontrollerdb.txt"
  /opt/inttools/gptokeyb -1 "$ME" -c "/opt/inttools/keys.gptk" > /dev/null 2>&1 &
  disown   # no "Killed" from bash when pad_off ends it
}

ExitMenu() {
  trap - EXIT
  [ -n "$TMP" ] && rm -rf "$TMP"
  printf "\033c" > /dev/tty1
  pad_off
  sudo setfont /usr/share/consolefonts/Lat7-Terminus20x10.psf.gz
  exit 0
}

fail() { msg "$(m "$1")"; ExitMenu; }

# URL, SHA, SIZE, VER from the catalog's "hub"; a non-zero return when any is missing or odd.
read_catalog() {
  local json try
  # The catalog is some 290 KB, and the site may take its time over it (2026-12-31: 23 to 78 s
  # for the plain answer, 5 to 17 s for the gzip one, and a transfer that stops halfway now and
  # then; the 30 s there were at first failed more often than not). So: compressed, an attempt
  # given up when it stands still for 20 s or lasts over 60, and three attempts.
  json=
  for try in 1 2 3; do
    json=$(curl -fsS --compressed --connect-timeout 15 --speed-limit 500 --speed-time 20 \
                --max-time 60 "$API" 2>/dev/null) && [ -n "$json" ] && break
    json=
    sleep 1
  done
  [ -n "$json" ] || return 2
  eval "$(printf '%s' "$json" | python3 -c '
import json, re, shlex, sys
try:
    h = json.load(sys.stdin)["hub"]
    url, sha, size, ver = h["url"], h["sha256"], int(h["size"]), str(h["version"])
except Exception:
    sys.exit(1)
if not url.startswith("https://oldbits.net/") or not re.fullmatch(r"[0-9a-f]{64}", sha):
    sys.exit(1)
if not 0 < size < 1 << 30 or not re.fullmatch(r"[0-9A-Za-z._-]{1,40}", ver):
    sys.exit(1)
for k, v in (("URL", url), ("SHA", sha), ("SIZE", size), ("VER", ver)):
    print("%s=%s" % (k, shlex.quote(str(v))))
' 2>/dev/null)" && [ -n "$URL" ] && [ -n "$SHA" ] || return 1
}

install_hub() {
  local avail list
  URL=; SHA=; SIZE=; VER=
  info "$(m connecting)"
  read_catalog
  case $? in
    0) ;;
    2) fail no_net ;;
    *) fail bad_answer ;;
  esac
  MB=$(( (SIZE + 999999) / 1000000 ))
  # The package, what it unpacks to, and room to spare.
  NEED=$(( MB * 4 + 50 ))
  avail=$(df -Pm "$PORTS" 2>/dev/null | awk 'NR == 2 { print $4 }')
  [ -n "$avail" ] && [ "$avail" -ge "$NEED" ] || fail no_space

  # On the card itself, so that the folder can be moved into place.
  TMP=$(mktemp -d "$PORTS/.oldbits-install.XXXXXX") || fail copy_failed
  info "$(m downloading)"
  curl -fsSL --max-time 900 -o "$TMP/hub.tar.gz" "$URL" 2>/dev/null || fail dl_failed
  [ "$(sha256sum "$TMP/hub.tar.gz" | cut -c1-64)" = "$SHA" ] || fail bad_sum

  info "$(m unpacking)"
  # Only "OldBits Hub.sh" and what is under "oldbits-hub/"; no absolute names, no "..".
  list=$(tar -tzf "$TMP/hub.tar.gz" 2>/dev/null) || fail bad_pkg
  printf '%s\n' "$list" | grep -q -x -F "$LAUNCHER" || fail bad_pkg
  printf '%s\n' "$list" | grep -v -x -F "$LAUNCHER" | grep -q -v -E "^$FOLDER/" && fail bad_pkg
  printf '%s\n' "$list" | grep -q -E '(^|/)\.\.(/|$)' && fail bad_pkg
  mkdir "$TMP/x" && tar -xzf "$TMP/hub.tar.gz" -C "$TMP/x" --no-same-owner 2>/dev/null || fail bad_pkg
  [ -f "$TMP/x/$LAUNCHER" ] && [ -d "$TMP/x/$FOLDER" ] || fail bad_pkg

  # Over an install there: its files replaced, whatever else the Hub keeps in its folder left.
  if [ -d "$PORTS/$FOLDER" ]; then
    cp -rf "$TMP/x/$FOLDER/." "$PORTS/$FOLDER/" || fail copy_failed
  else
    mv "$TMP/x/$FOLDER" "$PORTS/$FOLDER" || fail copy_failed
  fi
  cp -f "$TMP/x/$LAUNCHER" "$PORTS/$LAUNCHER" || fail copy_failed
  # Writable for the group too, as what else is in ports: on a dual-boot card /roms is Android's
  # ext4 (ark:media_rw, group-writable), where tar's 755 would keep Android's side out. On exFAT
  # the mount decides, and this fails quietly.
  chmod 775 "$PORTS/$LAUNCHER" 2>/dev/null
  chmod -R u+rwX,g+rwX "$PORTS/$FOLDER" 2>/dev/null
  rm -rf "$TMP"
  TMP=
  sync

  msg "$(m done)"
  if [ -z "${OLDBITS_NORESTART:-}" ]; then
    printf "\033c" > /dev/tty1
    pad_off
    sudo setfont /usr/share/consolefonts/Lat7-Terminus20x10.psf.gz
    trap - EXIT
    sudo systemctl restart emulationstation
    exit 0
  fi
  ExitMenu
}

MainMenu() {
  if [ -e "$PORTS/$LAUNCHER" ] || [ -e "$PORTS/$FOLDER" ]; then
    ask "$(m installed)" "$(m again)" "$(m exit)" || ExitMenu
  else
    ask "$(m intro)" "$(m install)" "$(m exit)" || ExitMenu
  fi
  install_hub
}

sudo chmod 666 /dev/tty1
printf "\033c" > /dev/tty1
printf "\033%%G" > /dev/tty1      # the console in UTF-8, for the Russian text
printf "\e[?25l" > /dev/tty1      # no cursor
export TERM=linux
export LC_ALL=C.UTF-8
export XDG_RUNTIME_DIR=/run/user/$UID/
# Terminus Bold 22x11 like Wifi.sh's, in the Uni2 set: it has Cyrillic.
sudo setfont /usr/share/consolefonts/Uni2-TerminusBold22x11.psf.gz
dialog --clear
printf "%s" "$(m start)" > /dev/tty1

trap ExitMenu EXIT
trap 'exit 0' TERM INT HUP
pad_on
MainMenu
