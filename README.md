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

GitHub checks once a day for a new stable Meshtastic release, adds the patch and builds every board with
[Meshtastic's own build action](https://github.com/meshtastic/gh-action-firmware). The result is a **pre-release**, which
Lykta servers ignore, and an issue asks you to try it.

1. Approve the publishing: GitHub asks for it, because this step uses the signing key. Then try the result on a gateway.
2. Edit the release: untick **Set as a pre-release** and tick **Set as the latest release**.
3. Lykta servers fetch it within six hours and offer it in the app.

If the patch no longer fits or a board fails, nothing is published and an issue says so.

Only small updates are automatic, such as 2.7.26 to 2.7.27. A bigger one, such as 2.7 to 2.8, only opens an issue, even if
the patch still fits: Meshtastic may have changed how packets are handled. Go through the changes first, then build it by
hand and try it on a gateway.

After a change to the patch, raise `LYKTA_BUILD` in it and start the build by hand: **Actions > Firmware > Run workflow**.
GitHub pauses the daily check if nothing has happened in the repository for 60 days; it can be switched on again under
**Actions**.

Each release holds one program per board, `manifest.json`, and the source that has to follow them. The programs are
written at `0x10000`, like the official updater does, so the radio keeps its settings.

## Signing

`manifest.json` lists every program and its checksum, and is signed with our key (`manifest.json.sig`, Ed25519). The Lykta
app only installs firmware whose list has a valid signature, so someone who can publish a release here, but doesn't have
the key, can't get their own program onto families' gateways.

- The public key is in `signing-key.pub` here, and in the app (`KEYS` in `src/lib/flash.ts`).
- The private key is the secret `FIRMWARE_SIGNING_KEY` in the environment **release** (Settings > Environments). Require
  a reviewer there, and allow only the branch `main`. Keep a copy offline.
- To change keys, add the new one to the app next to the old, and remove the old when no release needs it.

## Building on your own computer

```bash
./build.sh
```

All boards take about half an hour. It needs [PlatformIO](https://platformio.org), and downloads about 1 GB of tools to
this folder the first time. The result ends up in `dist/`. The app only installs it once it is signed: `./sign.sh <key>`.

## Going back to standard Meshtastic

Use the official [Web Flasher](https://flasher.meshtastic.org) and choose **Update**.

## License

GPL-3.0, like Meshtastic (see `LICENSE`). Lykta is an independent project and is not affiliated with or endorsed by
Meshtastic. Anyone who gets the firmware has the right to its source, so publish the patch and build script with it.
