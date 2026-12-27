# Lykta gateway firmware

[Meshtastic](https://meshtastic.org) with one addition: a home gateway can pass on positions from other families'
trackers in a group, without being able to read them. Everything else works like the standard firmware. The Lykta app
installs it over USB. Trackers and parents' radios keep standard firmware.

`lykta-gateway.patch` is the whole change; the rest is an unmodified Meshtastic release.

## What it does

Standard firmware only uploads packets it has the key for. With the patch, a gateway also passes on packets it can't
decrypt, but only from node numbers its family's app has listed, and sealed with the group's key.

| Topic | Direction | What |
|---|---|---|
| `<family>/lykta/gw` | app to gateway | The group's topic and key, and the node numbers to pass on |
| `<family>/lykta/fw` | gateway to app | That it runs this firmware, its version, and how much it has passed on |
| `<group>/p` | gateway to the group | A packet, still encrypted with its own family's key |

All three are sealed with AES-256-GCM. The settings are kept in memory only, never in flash. What is passed on doesn't
say which gateway heard the packet or how strong the signal was. The message layouts are described in
`src/mqtt/LyktaGroup.cpp` in the patch, and have to match `src/lib/mesh/group.js` in the server repository.

The gateway needs its own WiFi or Ethernet connection to the server. The phone app's MQTT proxy isn't supported.

## Boards

| Board | Tested |
|---|---|
| Heltec V3 | Yes |
| Heltec V4, Wireless Stick Lite V3, Wireless Paper | No |
| LILYGO T-Beam, T-Beam Supreme, T-LoRa V2.1-1.6, T3-S3 | No |
| Station G2, Seeed XIAO ESP32-S3, RAK3312, ThinkNode M7 | No |

The list is `boards.json`. The app warns before installing on an untested board; set `tested` to `true` when one has been
tried.

## Releasing

GitHub builds and publishes the firmware: **Actions > Firmware > Run workflow**. It uses
[Meshtastic's own build action](https://github.com/meshtastic/gh-action-firmware), one job per board, and publishes only
if every board was built. Lykta servers look for a new release every six hours and then offer it in the app, so try a
new version on a gateway first (build it with `./build.sh`, or take it from a pull request's build).

- **New Meshtastic version:** change `MESHTASTIC_VERSION`. The build stops if the patch no longer fits.
- **Change to the patch:** raise `LYKTA_BUILD` in it.

Each release holds one program per board, `manifest.json`, and the source that has to follow them. The programs are
written at `0x10000`, like the official updater does, so the radio keeps its settings.

## Building on your own computer

```bash
./build.sh
```

All boards take about half an hour. It needs [PlatformIO](https://platformio.org), and downloads about 1 GB of tools to
this folder the first time. The result ends up in `dist/`.

## Going back to standard Meshtastic

Use the official [Web Flasher](https://flasher.meshtastic.org) and choose **Update**.

## License

GPL-3.0, like Meshtastic (see `LICENSE`). Lykta is an independent project and is not affiliated with or endorsed by
Meshtastic. Anyone who gets the firmware has the right to its source, so publish the patch and build script with it.
