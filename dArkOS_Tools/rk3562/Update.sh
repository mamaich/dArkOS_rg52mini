#!/bin/bash
# Update.sh (RG52 Mini): over-the-air updates of dArkOS with darkos-ota.
# Replaces the generic Update.sh, which fetches upstream dArkOS updates built
# for other chipsets. A package found in /roms/update is offered first, so
# that an update can also be copied to the card by hand.

sudo chmod 666 /dev/tty1
reset
printf "\e[?25l" > /dev/tty1
export TERM=linux
export XDG_RUNTIME_DIR=/run/user/$UID/
sudo setfont /usr/share/consolefonts/Lat7-TerminusBold22x11.psf.gz
height="15"
width="60"

ExitMenu() {
  printf "\033c" > /dev/tty1
  if [[ ! -z $(pgrep -f gptokeyb) ]]; then
    pgrep -f gptokeyb | sudo xargs kill -9
  fi
  sudo setfont /usr/share/consolefonts/Lat7-Terminus20x10.psf.gz
  exit 0
}

Msg() {
  dialog --clear --title "$1" --msgbox "\n$2" $height $width 2>&1 > /dev/tty1
}

LastError() {
  sudo tail -n 20 /var/lib/darkos-ota/ota.log 2>/dev/null | grep "ERROR\|FAILED" | tail -n 1 | sed 's/^[0-9: -]*//'
}

# Run darkos-ota with its output on screen; returns its exit status.
Run() {
  sudo /usr/local/sbin/darkos-ota "$@" 2>&1 | grep --line-buffered -v '^PROGRESS' | \
    dialog --clear --title "dArkOS update" --progressbox $height $width > /dev/tty1
  return ${PIPESTATUS[0]}
}

# The panfrost GPU mode (Options > Advanced > Switch to Panfrost GPU Driver) puts Mesa in
# libmali's place for the boot, so darkos-ota refuses to update or roll back there. Offer the
# switch back: on "yes" the next boots are set to mali and the console restarts, with a reminder
# to open Update again. Returns 0 if the update may go on (the mali mode).
NeedMali() {
  # $1: "update" or "roll-back"
  /usr/local/bin/darkos-gpu-mode status 2>/dev/null | grep -q '^this boot: panfrost' || return 0
  dialog --clear --title "dArkOS update" --yes-label "Switch and restart" --no-label "Cancel" \
    --yesno "\nThe Panfrost GPU driver is on. Updates and roll-backs are done with the Mali driver only.\n\nSwitch to the Mali driver now? The console restarts; then open Options > Update again to go on with the $1.\n\nAfterwards Options > Advanced > Switch to Panfrost GPU Driver brings Panfrost back." \
    $height $width 2>&1 > /dev/tty1 || return 1
  if sudo /usr/local/bin/darkos-gpu-mode set mali > /dev/null 2>&1; then
    Msg "dArkOS update" "The Mali driver is on. The console will now restart.\n\nAfter the restart, open Options > Update again: the $1 has not been installed yet."
    sudo reboot
    exit 0
  fi
  Msg "dArkOS update" "The switch to the Mali driver did not work. Nothing was changed."
  return 1
}

# " (N more updates)" for a list of versions longer than one
More() {
  local n
  n=$(wc -w <<< "$1")
  [ "$n" -gt 1 ] && printf " (%d more updates)" "$n"
}

Apply() {
  # $1: what to show, $2: a note for the question (or ""), rest: darkos-ota arguments
  local what="$1" note="$2" next after=""
  shift 2
  NeedMali update || return
  dialog --clear --title "dArkOS update" --yes-label "Update" --no-label "Cancel" \
    --yesno "\nInstall $what?$note\n\nThe update cannot be stopped once started. Keep the device on (or on the charger) until it says it is done." \
    $height $width 2>&1 > /dev/tty1 || return
  if Run "$@"; then
    # From 1.9 on a release brings packages from the two releases before it
    # only: an older build gets there in steps. Another one after this (in the
    # update folder, else in the feed) is said here.
    next=$(sudo /usr/local/sbin/darkos-ota next 2>/dev/null | tail -n 1)
    if [ -n "$next" ] && [ "$next" != "none" ]; then
      after="\n\nAnother update follows: dArkOS ${next##* }$(More "$next"). After the restart, open Options > Update again."
    fi
    Msg "dArkOS update" "$what is installed. The device will now restart.$after"
    sudo reboot
    exit 0
  fi
  if sudo /usr/local/sbin/darkos-ota status 2>/dev/null | grep -q '"status": "applying"'; then
    Msg "Update failed" "$(LastError)\n\nAn update was stopped half way and is not undone. Choose \"Undo the unfinished update\" in this menu. The log is /var/lib/darkos-ota/ota.log."
  else
    Msg "Update failed" "$(LastError)\n\nNothing was changed, or the change was undone. The log is /var/lib/darkos-ota/ota.log."
  fi
}

# Files in the update folders that cannot be installed here, said rather than passed over:
# a package cut short in the download (or an error page saved under its name) used to leave
# only "up to date" or a network error on the screen.
Problems() {
  local probs text="" path kind detail name build
  probs=$(sudo /usr/local/sbin/darkos-ota local-problems 2>/dev/null)
  [ -n "$probs" ] || return
  build=$(/usr/local/sbin/darkos-ota version | cut -d' ' -f2)
  while IFS=$'\t' read -r path kind detail; do
    name=$(basename "$path")
    case "$kind" in
      damaged) text+="$name: damaged or not downloaded completely ($detail). Download it again.\n\n" ;;
      not-tar) text+="$name: not a .tar file ($detail). Was its download finished?\n\n" ;;
      other-build) text+="$name: made for another build, from $detail. This console runs dArkOS $1 (build $build): take the package that starts from it.\n\n" ;;
    esac
  done <<< "$probs"
  # taller and wider than Msg: three files with their long names did not fit 15 x 60
  [ -n "$text" ] && dialog --clear --title "Update folder" --msgbox "\n$text" 22 72 2>&1 > /dev/tty1
}

Check() {
  local cur build pkgs entry
  cur=$(/usr/local/sbin/darkos-ota version | cut -d' ' -f1)
  build=$(/usr/local/sbin/darkos-ota version | cut -d' ' -f2)
  pkgs=$(sudo /usr/local/sbin/darkos-ota local 2>/dev/null)
  if [ -n "$pkgs" ]; then
    local file ver
    file=$(echo "$pkgs" | tail -n 1 | cut -f1)
    ver=$(echo "$pkgs" | tail -n 1 | cut -f2)
    Apply "dArkOS $ver from $(basename "$file")" "" install "$file"
    return
  fi
  Problems "$cur"
  dialog --infobox "\nChecking for updates. Please wait..." 5 $width > /dev/tty1
  sudo timedatectl set-ntp 1 2>/dev/null
  entry=$(sudo /usr/local/sbin/darkos-ota check 2>&1 | tail -n 1)
  case "$entry" in
    none)
      Msg "dArkOS update" "dArkOS $cur (build $build) is up to date." ;;
    \{*)
      local ver size steps last note=""
      ver=$(echo "$entry" | jq -r .version)
      size=$(( $(echo "$entry" | jq -r .size) / 1048576 ))
      steps=$(echo "$entry" | jq -r '(.after // []) | length')
      last=$(echo "$entry" | jq -r '(.after // []) | last // empty')
      if [ "${steps:-0}" -gt 0 ]; then
        note="\n\nThis is update 1 of $((steps + 1)): dArkOS $last comes after it."
      fi
      Apply "dArkOS $ver (download $size MiB)" "$note" update ;;
    *)
      Msg "dArkOS update" "Could not check for updates. Is Wi-Fi connected?\n\n$(LastError)" ;;
  esac
}

Rollback() {
  # $1: the version before the update; $2: "unfinished" for an update stopped half way
  local q="\nReturn to dArkOS $1, the version before the last update?\n\nEvery file the update changed goes back to how it was, settings changed since the update among them."
  [ "$2" = unfinished ] && q="\nAn update to dArkOS was stopped half way (the power went, or it was closed). Put everything back as it was in dArkOS $1?"
  NeedMali roll-back || return
  dialog --clear --title "dArkOS update" --yes-label "Roll back" --no-label "Cancel" \
    --yesno "$q" $height $width 2>&1 > /dev/tty1 || return
  if Run rollback; then
    Msg "dArkOS update" "Rolled back to dArkOS $1. The device will now restart."
    sudo reboot
    exit 0
  fi
  Msg "Roll back failed" "$(LastError)"
}

MainMenu() {
  while true; do
    local cur state from opts how
    cur=$(/usr/local/sbin/darkos-ota version | cut -d' ' -f1)
    state=$(sudo /usr/local/sbin/darkos-ota status 2>/dev/null)
    from=$(echo "$state" | sed '/^snapshots:/d' | jq -r '.from_version // empty' 2>/dev/null)
    opts=( 1 "Check for updates" )
    how=""
    if echo "$state" | grep -q '"status": "applying"'; then
      # an update stopped half way: darkos-ota install refuses until it is undone
      how=unfinished
      opts=( 2 "Undo the unfinished update (back to dArkOS $from)" 1 "Check for updates" )
    elif echo "$state" | grep -q '"status": "\(applied\|booted\)"' && \
       echo "$state" | grep -q '^snapshots: /'; then
      opts+=( 2 "Roll back to dArkOS $from" )
    fi
    opts+=( 3 "Exit" )
    choice=$(dialog --clear --backtitle "dArkOS $cur" --title "dArkOS update" \
      --no-collapse --cancel-label "Select + Start to Exit" \
      --menu "Please make your selection" $height $width 15 "${opts[@]}" 2>&1 > /dev/tty1) || ExitMenu
    case $choice in
      1) Check ;;
      2) Rollback "$from" "$how" ;;
      3) ExitMenu ;;
    esac
  done
}

sudo chmod 666 /dev/uinput
export SDL_GAMECONTROLLERCONFIG_FILE="/opt/inttools/gamecontrollerdb.txt"
if [[ ! -z $(pgrep -f gptokeyb) ]]; then
  pgrep -f gptokeyb | sudo xargs kill -9
fi
/opt/inttools/gptokeyb -1 "Update.sh" -c "/opt/inttools/keys.gptk" > /dev/null 2>&1 &

printf "\033c" > /dev/tty1
dialog --clear
trap ExitMenu EXIT
MainMenu
