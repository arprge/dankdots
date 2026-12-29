#!/bin/sh
# /etc/ly/startup.sh — Earthy palette for Linux VT (moss green + rust orange on warm charcoal)
# Install: sudo install -m 755 personal/ly/startup.sh /etc/ly/startup.sh

if [ "$TERM" = "linux" ]; then
    printf '\033]P0171916' # black    (warm deep charcoal bg)
    printf '\033]P1C46A3E' # red      (rust terracotta)
    printf '\033]P27FA06D' # green    (aerynOS moss)
    printf '\033]P3C9A66B' # yellow   (warm ochre/sand)
    printf '\033]P46E8894' # blue     (muted slate)
    printf '\033]P59E7B82' # magenta  (dusty clay)
    printf '\033]P66B9B8E' # cyan     (sage teal)
    printf '\033]P7DCD7C9' # white    (warm parchment fg)
    printf '\033]P84A4F46' # brblack  (muted olive gray)
    printf '\033]P9D47B46' # brred    (bright rust orange)
    printf '\033]PA93B57F' # brgreen  (soft sage)
    printf '\033]PBD9B97E' # bryellow (light sand)
    printf '\033]PC87A2AE' # brblue   (soft slate)
    printf '\033]PDAC8D93' # brmagenta
    printf '\033]PE84B3A6' # brcyan
    printf '\033]PFEDE9DF' # brwhite  (cream)
    clear
fi
