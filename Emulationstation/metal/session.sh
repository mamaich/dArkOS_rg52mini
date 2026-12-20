#!/bin/bash
# Called as ark in the existing ES loop. The LED monitor must be a sibling
# of ES. hdmi-hotplug interprets a child of ES as an active game.
state=/home/ark/.config/rg52-metal
bin=/usr/lib/rg52-metal
es=/usr/bin/emulationstation/emulationstation
if [[ ! -f $state/enabled || -e /roms/disable-metal ]]; then
    exec "$es" "$@"
fi
if [[ -f $state/starting ]]; then
    # Failed before presenting the first frame.
    rm -f "$state/starting" "$state/enabled" "$state/running"
    exec "$es" "$@"
fi
rm -f "$state/running"
if ! pgrep -x ogage >/dev/null; then export METAL_NO_OGAGE=1; fi
export METAL_AUDIO_MARKER
METAL_AUDIO_MARKER=$(mktemp /tmp/rg52-metal-audio.XXXXXX) || METAL_AUDIO_MARKER=
/usr/bin/python3 -I "$bin/powerlight.py" "$$" &
led=$!
cleanup() {
    kill -TERM "$led" 2>/dev/null || true
    wait "$led" 2>/dev/null || true
    rm -f "$state/running"
    if [[ -s $METAL_AUDIO_MARKER ]]; then
        # A terminated session may have been between HP and SPK or between
        # temporarily muting the software mixer and restoring it.
        local dac left right raw
        read -r dac left right < "$METAL_AUDIO_MARKER" || true
        if [[ $dac == 203 && -z $left ]]; then
            raw=$(amixer -c 0 cget name=Master | sed -n 's/^ *: values=//p')
            left=${raw%,*}; right=${raw#*,}
        fi
        if [[ $dac == 203 && $left =~ ^[0-9]{1,3}$ && $right =~ ^[0-9]{1,3}$ ]] &&
           ((left<=255 && right<=255)); then
            amixer -q -c 0 cset name=Master 0,0
        else
            left=
        fi
        if amixer -c 0 sget 'Playback Path' | grep -q "Item0: 'HP'" &&
           grep -qs '^HEADPHONE=0' /sys/class/extcon/extcon*/state; then
            /usr/local/bin/headphone-path.sh || true
        fi
        if [[ -n $left ]]; then
            if amixer -c 0 sget 'Playback Path' | grep -q "Item0: 'SPK'"; then
                amixer -q -c 0 cset 'name=DAC Playback Volume' 203,203 || return 1
            fi
            amixer -q -c 0 cset name=Master "$left,$right"
        fi
    fi
    if [[ -n $METAL_AUDIO_MARKER ]]; then rm -f "$METAL_AUDIO_MARKER"; fi
}
trap cleanup EXIT
"$es" "$@"
rc=$?
if (( rc != 0 && rc != 143 )); then
    # Disable only the optional frontend. Let the usual systemd restart run.
    rm -f "$state/enabled" "$state/starting"
fi
exit "$rc"
