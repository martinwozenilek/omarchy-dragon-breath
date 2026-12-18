# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

DragonBreath is an Omarchy shell plugin (QML, runs inside the long-lived `omarchy-shell` Quickshell process), plugin id
`dragonbreath.thermal`. The bar shows only a thermometer that follows the hottest CPU core (Material Design glyphs from the Nerd
Font, picked by `Model.thermometer()`): `md-thermometer_low` below 50 °C, `md-thermometer` from 50, `md-thermometer_high` in the
theme's `warning` colour from 80, `md-thermometer_alert` in `urgent` from 90. The temperature itself is shown only in the card and the tooltip (the user
asked for that). The card lists CPU (hottest core), board (hottest Surface EC sensor), fan, Linux power profile, the Surface EC's own
platform profile and every EC board sensor. Read-only, no root. Written and tested on a Surface Laptop 8 15" (Snapdragon X2 Elite);
the hardware background is in `~/Development/surface-laptop-8-omarchy` (`power.md`, `sensors.md`). Sibling plugin with the same
conventions: `~/Development/omarchy-smart-dragonlight`.

## Commands

```sh
node tests/model.test.js                       # all tests (plain asserts, no framework; first failure stops)
./sampler.sh                                   # what the widget reads, as tab-separated lines
omarchy plugin validate .                      # manifest/schema check
omarchy agent look plugin .                    # render the bar icon offscreen, list QML errors (doesn't show the card)
omarchy agent look plugin . --set sampling=false --set 'sample={"cpu":93,"ec":[],"fan":0,"ecProfile":""}'   # preview a state
```

Installed plugin: `~/.config/omarchy/plugins/dragonbreath.thermal` is a **git checkout from GitHub**
(`omarchy plugin add https://github.com/martinwozenilek/omarchy-dragon-breath.git`), so a release reaches it by committing, pushing
and then `omarchy plugin update dragonbreath.thermal --yes` (fast-forward only). To try unpushed changes, copy them over the checkout
with `rsync -a --delete --exclude .git ./ ~/.config/omarchy/plugins/dragonbreath.thermal/` (the `.git` of the checkout survives; a
symlink to this repo didn't pick up changes), but afterwards run `git -C ~/.config/omarchy/plugins/dragonbreath.thermal reset --hard`
and `… clean -fd` before the next update, or its fast-forward fails on the dirty working tree.
Releases bump `version` in `manifest.json` in a separate commit "DragonBreath x.y.z".
The log line "quickshell.qmlscanner: Module path … is outside of the config folder" appears for every third-party plugin and is harmless.
**`omarchy-shell shell reloadPlugins` keeps the old
QML cached**: after changing any `.qml`, run `omarchy-restart-shell`, or the bar shows old code. The card exists only on the real bar:
check it with `omarchy agent computer screenshot --foreground --region …` after a click on the icon (screenshot before clicking inside
the card, since a click where no card is open lands in the window underneath).

## Architecture

- **`sampler.sh`**: the only thing that touches the system. Run by the widget as `sh <path>` (fixed command, no interpolated input)
  every 5 s, every 2 s while the card is open. Globs `/sys/class/hwmon/hwmon*` by `name`: `cpu*thermal` (Qualcomm; also `coretemp`,
  `k10temp`, `zenpower`) → max of `temp1_input`; `surface_thermal` → one `ec` line per channel with its number and label;
  `surface_fan` → `fan1_input`. Falls back to `/sys/class/thermal/thermal_zone*` types `cpu*`/`x86_pkg_temp` when no hwmon CPU sensor
  matched. EC profile from the `/sys/class/platform-profile/*` entry named "Surface Platform Profile". Output format is documented
  at `parse()` in `Model.js`; change both together.
- **`Model.js`**: pure logic, no QML, tested with node (exports via `module.exports` at the end, no `.pragma library`). `parse()`
  validates and bounds everything (numbers by regex, labels stripped to `[A-Za-z0-9 _.:+-]`, max 24 chars / 32 sensors), sorts EC
  channels by number and adds "(2)" to repeated labels (the Surface Laptop 8 EC names channels 1–5 and 9–12 both `I_RTS…`).
  Thresholds `COOL`/`WARM`/`HOT` and `thermometer()` live here.
- **`DragonBreathWidget.qml`**: `Process` + `Timer` (with `triggeredOnStart`) for sampling, `PopupCard` for the card (title with the `md-fire` glyph),
  `PowerProfiles.profile` (Quickshell.Services.UPower) for the Linux profile. Rows for parts a machine lacks (EC sensors, fan,
  EC profile) are hidden. `sampling` exists only so previews can freeze `sample`.
- Strings: `i18n/en.json`, `i18n/de.json` (keep both in step). Every text sink uses `Text.PlainText`.

## Hardware facts this code depends on (Surface Laptop 8)

- 24 CPU zones as hwmon `cpu_<cluster>_<core>_<n>_thermal`; the SoC throttles itself at ~95–96 °C, critical trip 115 °C.
- EC sensors (`surface_thermal`, kernel ≥ 7.3.8-10) and fan (`surface_fan`) come from the Surface Aggregator; other Snapdragon
  laptops don't have them, which is why those rows are optional.
- EC platform profile: `low-power` keeps the fan off even under full load. power-profiles-daemon sets it itself, but misses it at boot
  (omacom/omarchy-pkgs#5875), so after a boot it can read `balanced` whatever power profile is chosen; the card shows what the EC has.
