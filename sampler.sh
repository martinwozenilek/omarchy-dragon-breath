#!/bin/sh
# Dragon Breath sampler: read-only, prints tab-separated lines (see Model.js parse()).
m=0
for h in /sys/class/hwmon/hwmon*; do
  read -r n < "$h/name" 2>/dev/null || continue
  case $n in
    cpu*thermal|coretemp|k10temp|zenpower)
      read -r v < "$h/temp1_input" 2>/dev/null && [ "${v:-0}" -gt "$m" ] 2>/dev/null && m=$v ;;
    surface_thermal)
      for f in "$h"/temp*_input; do
        read -r v < "$f" 2>/dev/null || continue
        l=; read -r l < "${f%_input}_label" 2>/dev/null
        c=${f##*/temp}; c=${c%_input}
        printf 'ec\t%s\t%s\t%s\n' "$c" "${l:-temp$c}" "$v"
      done ;;
    surface_fan)
      read -r v < "$h/fan1_input" 2>/dev/null && printf 'fan\t%s\n' "$v" ;;
  esac
done
if [ "$m" -eq 0 ]; then
  for z in /sys/class/thermal/thermal_zone*; do
    read -r t < "$z/type" 2>/dev/null || continue
    case $t in cpu*|x86_pkg_temp) read -r v < "$z/temp" 2>/dev/null && [ "${v:-0}" -gt "$m" ] 2>/dev/null && m=$v ;; esac
  done
fi
printf 'cpu\t%s\n' "$m"
for d in /sys/class/platform-profile/*; do
  read -r n < "$d/name" 2>/dev/null || continue
  [ "$n" = "Surface Platform Profile" ] && read -r p < "$d/profile" 2>/dev/null && printf 'ecprof\t%s\n' "$p"
done
exit 0
