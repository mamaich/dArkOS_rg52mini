#!/bin/bash
# Turn off the safe power-off at 1% battery (darkos-lowbat): the console then runs on until the
# battery gives out, as before 1.14. "Enable Low Battery Shutdown" turns it back on. Russian when
# ES's language is "ru" (the Uni2 font has Cyrillic), English otherwise.
touch /home/ark/.config/.NOLOWBATSHUTDOWN
sudo chmod 666 /dev/tty1
printf "\033c\033%%G" > /dev/tty1
sudo setfont /usr/share/consolefonts/Uni2-TerminusBold22x11.psf.gz
if grep -q '<string name="Language" value="ru"' /home/ark/.emulationstation/es_settings.cfg 2> /dev/null; then
  printf "\n\n\n\e[32mВыключение при низком заряде отключено.\n\nНа 1%% консоль больше не закрывает игру\nи не выключается сама: она работает, пока\nне сядет батарея, и несохранённое теряется.\n" > /dev/tty1
else
  printf "\n\n\n\e[32mLow battery shutdown disabled.\n\nAt 1%% the console no longer closes the game\nand powers off: it runs until the battery\ngives out, and what is not saved is lost.\n" > /dev/tty1
fi
sudo cp "/usr/local/bin/Enable Low Battery Shutdown.sh" "/opt/system/Advanced/"
sudo rm "/opt/system/Advanced/Disable Low Battery Shutdown.sh"
sleep 4
printf "\033c" > /dev/tty1
sudo setfont /usr/share/consolefonts/Lat7-Terminus20x10.psf.gz
sudo systemctl restart emulationstation
