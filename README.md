# DragonBreath

An [Omarchy](https://omarchy.org) shell plugin that shows how hot a **Snapdragon laptop** runs and how hard it breathes: a
thermometer on the bar that follows the hottest CPU core, and a card with the CPU, the Surface EC's board sensors, the fan,
the Linux power profile and the EC's own platform profile.

<img src="docs/card.png" alt="The card: CPU 39 °C, board 35 °C, fan off, power saver, EC low power, and nine EC board sensors" width="305">

- **A thermometer, not a number.** The bar shows only an icon that follows the hottest CPU core: a low thermometer below
  50 °C, a normal one from 50 °C, a high one in the theme's warning colour from 80 °C and an alert one in its urgent colour
  from 90 °C. The temperature is in its tooltip and its card.
- **The whole picture in one card.** Click the icon for:
  - **CPU (hottest core):** the highest of the CPU's thermal sensors (24 on a Snapdragon X2 Elite).
  - **Board (hottest EC sensor):** the highest of the Surface EC's board sensors, each also listed below.
  - **Fan:** its speed in rpm, or *Off*.
  - **Power profile:** what power-profiles-daemon has set (power saver, balanced, performance).
  - **EC profile:** the platform profile the Surface EC actually runs. It can differ from the power profile: after a boot
    the EC may stay on *balanced* whatever you chose ([omacom/omarchy-pkgs#5875](https://github.com/omacom/omarchy-pkgs/issues/5875)),
    and on *low power* it keeps the fan off even under full load. The card shows what the EC has, so you can see when that
    happens.
- **Read-only, no root.** Everything is read from `/sys` by a small shell script; nothing is written.
- **Light on the system.** It samples every 5 s, and every 2 s while the card is open.

## Install

```sh
omarchy plugin add https://github.com/martinwozenilek/omarchy-dragon-breath --enable
```

## Requirements

- Any laptop with a CPU temperature in hwmon (Qualcomm `cpu*thermal`, Intel `coretemp`, AMD `k10temp` or `zenpower`) or in
  `/sys/class/thermal` (`cpu*` or `x86_pkg_temp` zones). On machines without the Surface EC, the card shows the CPU
  temperature and the power profile only.
- For the board sensors, the fan and the EC profile: a Surface with the Surface Aggregator drivers `surface_thermal`
  (Omarchy kernel 7.3.8-10 or newer), `surface_fan` and the "Surface Platform Profile". Check:

  ```sh
  grep . /sys/class/hwmon/hwmon*/name         # cpu_…_thermal, surface_thermal, surface_fan
  ```

Tested on a Microsoft Surface Laptop 8 (15", Snapdragon X2 Elite). Its SoC throttles itself at about 95–96 °C. If it
works, or doesn't, on your machine, please open an issue with the model and the output of `./sampler.sh`.

## How it works

`sampler.sh` is the only part that touches the system. It goes through `/sys/class/hwmon/hwmon*` by name and prints
tab-separated lines: the hottest CPU sensor, one line per EC board sensor with its channel and label, the fan's rpm, and
the EC's platform profile from `/sys/class/platform-profile/`. If no CPU sensor is in hwmon, it falls back to
`/sys/class/thermal/thermal_zone*`. `Model.js` parses and bounds that output, sorts the EC sensors by channel and numbers
repeated labels (the Surface Laptop 8's EC names channels 1–5 and 9–12 both `I_RTS…`, shown as `I_RTS1 (2)` and so on).
The power profile comes from UPower's power-profiles binding in Quickshell.

## Development

```sh
node tests/model.test.js      # tests for Model.js
./sampler.sh                  # what the widget reads
omarchy plugin validate .
omarchy agent look plugin . --set sampling=false --set 'sample={"cpu":93,"ec":[],"fan":0,"ecProfile":""}'   # preview a state
```

After changing any QML file, restart the shell (`omarchy-restart-shell`): reloading plugins keeps the old QML cached.

## License

MIT, see [LICENSE](LICENSE).
