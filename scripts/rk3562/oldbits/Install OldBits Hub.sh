#!/bin/bash
# Options -> Tools -> Install OldBits Hub (RG52 Mini): OldBits Hub from oldbits.net into Ports.
# The installer itself is /usr/local/bin/oldbits-hub-install.sh, part of the system; this file starts it.
if [ -x /usr/local/bin/oldbits-hub-install.sh ]; then
  exec /usr/local/bin/oldbits-hub-install.sh "$@"
fi
sudo chmod 666 /dev/tty1
printf "\033c\n\n  Install OldBits Hub needs dArkOS 1.15 or later for the RG52 Mini:\n  /usr/local/bin/oldbits-hub-install.sh is missing.\n" > /dev/tty1
sleep 5
