#!/bin/bash
# Options > Advanced > Switch to Panfrost GPU Driver (RG52 Mini): from the next boot on the GPU
# runs on the open kernel driver (panfrost) with Mesa, not on Arm's driver with libmali: desktop
# OpenGL for the ports that want it. darkos-gpu-mode makes the switch (a kernel argument) and
# sets each boot up; "Switch to Mali GPU Driver", which takes this entry's place, goes back.
# Russian when ES's language is "ru" (the Uni2 font has Cyrillic), English otherwise.
sudo chmod 666 /dev/tty1
reset
printf "\e[?25l\033%%G" > /dev/tty1
export TERM=linux
export XDG_RUNTIME_DIR=/run/user/$UID/
sudo setfont /usr/share/consolefonts/Uni2-TerminusBold22x11.psf.gz
height="17"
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
/opt/inttools/gptokeyb -1 "Switch to Panfrost GPU Driver.sh" -c "/opt/inttools/keys.gptk" > /dev/null 2>&1 &
printf "\033c" > /dev/tty1
dialog --clear
trap ExitMenu EXIT

if [ $RU = 1 ]; then
  title="Драйвер GPU"; yes="Переключить"; no="Отмена"
  q="\nПереключиться на драйвер Panfrost?\n\nЭто открытый драйвер GPU с Mesa: с ним порты получают настоящий OpenGL для ПК. Vulkan в этом режиме работает через PanVK из Mesa и заметно медленнее драйвера Arm; выбор драйвера Vulkan в настройках систем скрыт.\n\nКонсоль перезагрузится. Вернуться: Options > Advanced > Switch to Mali GPU Driver."
  done_="\nВключён драйвер Panfrost. Консоль сейчас перезагрузится."
  fail="\nПереключить не удалось:"
else
  title="GPU driver"; yes="Switch"; no="Cancel"
  q="\nSwitch to the Panfrost GPU driver?\n\nIt is the open GPU driver with Mesa: ports get real desktop OpenGL with it. Vulkan runs through Mesa's PanVK in this mode, clearly slower than Arm's driver, and the Vulkan driver choice in the systems' settings is hidden.\n\nThe console restarts. To go back: Options > Advanced > Switch to Mali GPU Driver."
  done_="\nThe Panfrost driver is on. The console will now restart."
  fail="\nThe switch did not work:"
fi

dialog --clear --title "$title" --yes-label "$yes" --no-label "$no" --defaultno \
  --yesno "$q" $height $width 2>&1 > /dev/tty1 || ExitMenu

if out=$(sudo /usr/local/bin/darkos-gpu-mode set panfrost 2>&1); then
  dialog --clear --title "$title" --msgbox "$done_" 8 $width 2>&1 > /dev/tty1
  printf "\033c" > /dev/tty1
  sudo reboot
  exit 0
fi
dialog --clear --title "$title" --msgbox "$fail\n\n$(echo "$out" | tail -n 1 | sed 's/^darkos-gpu-mode: //')" 10 $width 2>&1 > /dev/tty1
ExitMenu
