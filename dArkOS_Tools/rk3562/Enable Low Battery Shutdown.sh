#!/bin/bash
# Turn the safe power-off at 1% battery (darkos-lowbat) back on: with no charger, the console
# closes the game as its own exit does and powers off. Russian when ES's language is "ru",
# English otherwise.
rm -f /home/ark/.config/.NOLOWBATSHUTDOWN
sudo chmod 666 /dev/tty1
printf "\033c\033%%G" > /dev/tty1
sudo setfont /usr/share/consolefonts/Uni2-TerminusBold22x11.psf.gz
if grep -q '<string name="Language" value="ru"' /home/ark/.emulationstation/es_settings.cfg 2> /dev/null; then
  printf "\n\n\n\e[32mВыключение при низком заряде включено.\n\nНа 1%% без зарядки консоль закроет игру,\nкак при обычном выходе из неё,\nи выключится.\n" > /dev/tty1
else
  printf "\n\n\n\e[32mLow battery shutdown enabled.\n\nAt 1%% with no charger, the console closes\nthe game as its own exit does\nand powers off.\n" > /dev/tty1
fi
sudo cp "/usr/local/bin/Disable Low Battery Shutdown.sh" "/opt/system/Advanced/"
sudo rm "/opt/system/Advanced/Enable Low Battery Shutdown.sh"
sleep 4
printf "\033c" > /dev/tty1
sudo setfont /usr/share/consolefonts/Lat7-Terminus20x10.psf.gz
sudo systemctl restart emulationstation
