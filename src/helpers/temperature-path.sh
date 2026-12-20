#!/bin/sh

for zone in /sys/class/thermal/thermal_zone*; do
    type=$(cat "$zone/type" 2>/dev/null) || continue
    case "$type" in
        x86_pkg_temp|cpu-thermal|cpu_thermal|soc_thermal)
            [ -r "$zone/temp" ] && { printf '%s\n' "$zone/temp"; exit 0; }
            ;;
    esac
done

for hwmon in /sys/class/hwmon/hwmon*; do
    name=$(cat "$hwmon/name" 2>/dev/null) || continue
    case "$name" in
        coretemp|k10temp|zenpower|cpu_thermal) ;;
        *) continue ;;
    esac
    for input in "$hwmon"/temp*_input; do
        label=$(cat "${input%_input}_label" 2>/dev/null)
        case "$label" in
            "Package id "*|Tctl|Tdie|CPU*) printf '%s\n' "$input"; exit 0 ;;
        esac
    done
    for input in "$hwmon"/temp*_input; do
        [ -r "$input" ] && { printf '%s\n' "$input"; exit 0; }
    done
done
