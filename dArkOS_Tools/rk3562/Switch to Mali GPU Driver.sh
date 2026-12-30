#!/bin/bash
# Options > Advanced > Switch to Mali GPU Driver (RG52 Mini): back from the open GPU driver
# (panfrost with Mesa) to Arm's driver with libmali, the image's own, from the next boot on.
# darkos-gpu-mode makes the switch; "Switch to Panfrost GPU Driver" takes this entry's place.
# Russian when ES's language is "ru" (the Uni2 font has Cyrillic), English otherwise.
sudo chmod 666 /dev/tty1
reset
printf "\e[?25l\033%%G" > /dev/tty1
export TERM=linux
export XDG_RUNTIME_DIR=/run/user/$UID/
sudo setfont /usr/share/consolefonts/Uni2-TerminusBold22x11.psf.gz
height="13"
width="60"

RU=0
grep -q '<string name="Language" value="ru"' /home/ark/.emulationstation/es_settings.cfg 2> /dev/null && RU=1

ExitMenu() {
  printf "\033c" > /dev/tty1
  pgrep -f gptokeyb | sudo xargs -r kill -9
  sudo setfont /usr/share/consolefonts/Lat7-Terminus20x10.psf.gz
  exit 0
}

sudo chmod 666 /dev/uinput
export SDL_GAMECONTROLLERCONFIG_FILE="/opt/inttools/gamecontrollerdb.txt"
pgrep -f gptokeyb | sudo xargs -r kill -9
/opt/inttools/gptokeyb -1 "Switch to Mali GPU Driver.sh" -c "/opt/inttools/keys.gptk" > /dev/null 2>&1 &
printf "\033c" > /dev/tty1
dialog --clear
trap ExitMenu EXIT

if [ $RU = 1 ]; then
  title="Драйвер GPU"; yes="Переключить"; no="Отмена"
  q="\nВернуться на драйвер Mali?\n\nЭто драйвер Arm, основной в dArkOS: под него настроены эмуляторы, с ним быстрее Vulkan. OpenGL для ПК в нём нет.\n\nКонсоль перезагрузится."
  done_="\nВключён драйвер Mali. Консоль сейчас перезагрузится."
  fail="\nПереключить не удалось:"
else
  title="GPU driver"; yes="Switch"; no="Cancel"
  q="\nSwitch back to the Mali GPU driver?\n\nIt is Arm's driver, dArkOS's own: the emulators are tuned for it and Vulkan is faster with it. It has no desktop OpenGL.\n\nThe console restarts."
  done_="\nThe Mali driver is on. The console will now restart."
  fail="\nThe switch did not work:"
fi

dialog --clear --title "$title" --yes-label "$yes" --no-label "$no" \
  --yesno "$q" $height $width 2>&1 > /dev/tty1 || ExitMenu

if out=$(sudo /usr/local/bin/darkos-gpu-mode set mali 2>&1); then
  dialog --clear --title "$title" --msgbox "$done_" 8 $width 2>&1 > /dev/tty1
  printf "\033c" > /dev/tty1
  sudo reboot
  exit 0
fi
dialog --clear --title "$title" --msgbox "$fail\n\n$(echo "$out" | tail -n 1 | sed 's/^darkos-gpu-mode: //')" 10 $width 2>&1 > /dev/tty1
ExitMenu
