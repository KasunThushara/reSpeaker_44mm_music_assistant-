# Installation Guide — reSpeaker 44 mm × Home Assistant / Music Assistant (Sendspin)

Turn a **reSpeaker XVF3800 4-Mic Array 44 mm with XIAO ESP32-S3 Plus** into a
wireless **Music Assistant** speaker using **Sendspin** (synchronised multi-room
audio). Music only — no wake word or voice assistant in this configuration.

```
Music Assistant ──Sendspin (WebSocket/TCP 8928, Noise)──▶ ESP32-S3
  ▶ FLAC decode ▶ resampler ▶ mixer ▶ I2S (48 kHz, 32-bit, slave)
  ▶ XVF3800 DSP ▶ AIC3104 DAC ▶ LM48511 amp ▶ 4 Ω speaker
LED ring (24 × WS2812, driven by XVF3800 over I2C):
  playing ▶ solid green, brightness follows volume
  idle    ▶ dim blue breathing
```

---

## 1. What you need

**Hardware**

| Item | Notes |
| --- | --- |
| reSpeaker XVF3800 44 mm + XIAO ESP32-S3 Plus | SKU 100066841 / 100065276 |
| 4 Ω speaker on the JST connector, or headphones on the 3.5 mm jack | LM48511 amp distorts above ~2.5–3 W |
| USB-C **data** cable | For the first flash (XIAO's own USB-C port) |
| 5 V USB power supply | The board runs standalone once flashed |
| 2.4 GHz Wi-Fi + a host running Home Assistant / Music Assistant | ESP32-S3 has no 5 GHz radio |

**Software**

| Software | Minimum | Notes |
| --- | --- | --- |
| ESPHome | **2026.11** (tested 2026.11.2) | Sendspin, `speaker_source`, `i2s_mode: secondary` |
| Music Assistant | **2.11.0b4+** | Sendspin protocol 1.0.0-rc1; provider built in |
| Home Assistant | any current release | Optional: gives you the mute switch, buttons and sensors |

---

## 2. ⚠️ The XVF3800 firmware must be the 48 kHz I2S build

This is the #1 cause of "the music is just noise". Seeed ships **two** I2S
firmware images for the 44 mm, and **both report version `1.0.0`**, so the
"DSP firmware" sensor cannot tell them apart:

| File in Seeed's [reSpeaker_XVF3800_4MIC_44mm](https://github.com/respeaker/reSpeaker_XVF3800_4MIC_44mm) (`xmos_firmwares/i2s/`) | Bus clock | Works with this config? | Boot log `BLD_MSG` |
| --- | --- | --- | --- |
| `respeaker_44mm_i2s_c48k2ch_v1.0.0.bin` (note the space before `_v1.0.0.bin`) | 48 kHz | ✅ **Yes — use this** | `inthost-lr48…` |
| `respeaker_44mm_i2s_c16k2ch_v1.0.0.bin` | 16 kHz | ❌ Garbled audio | `inthost-lr16-sqr-i2c` |

The ESP32 config is clocked for **48 kHz**. If the XVF3800 is running the
16 kHz image, the DSP clocks I2S at 16 kHz while the ESP32 pushes 48 kHz
samples — DMA overruns and the speaker outputs junk. The same happens with
the USB firmware (it produces no I2S clocks at all).

> **Check it:** the boot log (USB serial) prints `BLD_MSG='…'`. `lr16` =
> 16 kHz image → reflash. `lr48` = correct image. If you must stay on the
> 16 kHz image for some reason, set `sample_rate: "16000"` in the
> `substitutions:` block — audio plays cleanly but with voice-band quality
> (nothing above ~8 kHz).

### Flash the 48 kHz I2S firmware (one time)

The 44 mm I2S firmware does **not** expose USB DFU in normal mode; use Safe
Mode:

1. Power the board off completely.
2. Press and **hold the Mute button**, then reconnect power. Keep holding
   until the **red LED starts blinking** — the board is now in Safe Mode.
   Release the button.
3. Connect the **array's own USB-C port** (next to the 3.5 mm jack — *not*
   the XIAO's USB-C) to your computer.
4. Install [`dfu-util`](https://dfu-util.sourceforge.net/) (on Windows use the
   `dfu-util-0.11-binaries` release; you may need a WinUSB/libusb driver via
   [Zadig](https://zadig.akeo.ie/) for the DFU device).
5. Download the 48 kHz image from Seeed's repo (use *Download ZIP* or
   `git clone` — do not "Save as" the raw `.bin`, it can be corrupted) and
   verify it: 884,736 bytes, MD5 `DD400F1956575B7ABD15701048C5955C`.
6. Flash it and power-cycle:

   ```bash
   dfu-util -l                                  # should list "reSpeaker DFU Upgrade"
   dfu-util -R -e -a 1 -D resp...c48k2ch...bin  # the 48 kHz file
   ```

7. Disconnect power, reconnect normally. Boot the ESP32 and confirm the boot
   log `BLD_MSG` is the `lr48` build.

*Advanced:* the vendored `respeaker_xvf3800` component also supports **I2C
DFU** from the ESP32 itself (`firmware:` block with `url`/`version`/`md5` +
`respeaker_xvf3800.flash` action). Safe Mode USB DFU above is the
manufacturer-documented path.

> Also note: the YAML forces the DSP parameter `I2S_INPUT_PACKED = 0` over
> I2C on every boot (the 44 mm firmware otherwise defaults to packed input,
> which also produces noise with 32-bit stereo I2S). You will see
> `I2S_INPUT_PACKED set to 0` / `readback: 0` in the log, and there is a
> **Fix I2S input packing** button in Home Assistant.

---

## 3. Wiring (fixed by the board — do not change)

| Signal | XIAO pad | ESP32-S3 GPIO | Direction |
| --- | --- | --- | --- |
| I2C SDA | D4 | GPIO5 | XVF3800 `0x2C`, AIC3104 `0x18` |
| I2C SCL | D5 | GPIO6 | |
| I2S LRCK | D8 | GPIO7 | XVF3800 → XIAO |
| I2S BCLK | D9 | GPIO8 | XVF3800 → XIAO |
| I2S MCLK | D10 | GPIO9 | XVF3800 → codec (unused by the ESP slave) |
| I2S DIN (record) | D6 | GPIO43 | XVF3800 → XIAO (not used: music only) |
| I2S DOUT (playback) | D7 | GPIO44 | XIAO → XVF3800 |

The ESP32 runs the I2S bus in **secondary (slave)** mode because the XVF3800
is the clock master.

---

## 4. Get the files

```bash
git clone https://github.com/KasunThushara/reSpeaker_44mm_music_assistant-.git
cd reSpeaker_44mm_music_assistant-
```

Choose the YAML variant that fits how you build:

| File | Use it when | Components | Credentials |
| --- | --- | --- | --- |
| `respk44-media-player.yaml` | Building from a PC / CLI (`esphome …`) | Vendored `components/` folder (offline) | `!secret` from `secrets.yaml` |
| `respk44-media-player-pi.yaml` | Pasting into the HA **ESPHome Device Builder** add-on (one file only) | Downloaded from GitHub at first build (`2026.12.0` tag) | Inline `CHANGE_ME` / `YOUR_…` placeholders |

Both files are the same device configuration (`name: respeaker-44mm`,
`friendly_name: reSpeaker 44mm`). Keep `components/LICENSE.md` if you
redistribute — those components are GPL-3.0, vendored from
[formatBCE/Respeaker-ESPHome-integration](https://github.com/formatBCE/Respeaker-ESPHome-integration)
(ref `2026.12.0`).

---

## 5. Configure credentials

### PC / CLI variant (`!secret`)

```bash
cp secrets.yaml.example secrets.yaml
```

Edit `secrets.yaml`:

```yaml
wifi_ssid: "YOUR_2_4GHZ_WIFI"
wifi_password: "YOUR_WIFI_PASSWORD"
ap_password: "a-fallback-hotspot-password"      # min. 8 characters
api_key: "BASE64_OF_32_RANDOM_BYTES"            # e.g. openssl rand -base64 32
ota_password: "an-ota-password"
```

`secrets.yaml` is git-ignored — never commit it.

### HA add-on variant (inline)

In `respk44-media-player-pi.yaml` replace:

```yaml
key: "CHANGE_ME_BASE64_API_KEY"     # same 32-byte base64 key
password: "CHANGE_ME_OTA_PASSWORD"
ssid: "YOUR_WIFI_SSID"              # 2.4 GHz only
password: "YOUR_WIFI_PASSWORD"
password: "CHANGE_ME_AP_PASSWORD"   # fallback hotspot, min. 8 chars
```

Keep the API key — Home Assistant asks for it when you add the device.

---

## 6. First flash (USB, once)

OTA only works once ESPHome is already running, so the very first flash must
be over USB.

### Option A — PC / CLI

```bash
esphome run respk44-media-player.yaml
```

- Windows: this repo also has `build.ps1` (sets the ESP-IDF toolchain path and
  mirrors used on the author's PC):

  ```powershell
  .\build.ps1 compile    # build only
  .\build.ps1 run        # build + flash over USB
  .\build.ps1 upload     # OTA
  .\build.ps1 logs       # serial / network logs
  ```

- Connect the **XIAO's own USB-C** port to the computer.
- If no serial port is found: hold **BOOT**, tap **RESET**, release **BOOT**.
- Output files land in `.esphome/build/respeaker-44mm/build/`:
  `firmware.factory.bin` (USB/web installer) and `firmware.ota.bin` (OTA).

### Option B — HA ESPHome Device Builder add-on

1. Install the **ESPHome Device Builder** add-on (version **≥ 2026.11**).
2. Create a device named `respeaker-44mm` (board: Seeed Studio XIAO ESP32S3
   Plus), then replace the generated YAML with
   `respk44-media-player-pi.yaml` and fill in the credentials (step 5).
3. Connect the XIAO's USB-C to the Raspberry Pi and choose
   **Install → Plug into the computer running ESPHome Dashboard**.
4. First build downloads ~1.5 GB of ESP-IDF toolchain and takes 15–30 min on a
   Pi 4; later builds are incremental. Building on a PC and using OTA is much
   faster.

*(Alternative: flash `firmware.factory.bin` with Chrome from
[web.esphome.io](https://web.esphome.io).)*

### Option C — updating later (over Wi-Fi)

```bash
esphome run respk44-media-player.yaml                       # build + OTA, or
esphome upload --file .esphome/build/respeaker-44mm/build/firmware.ota.bin \
  --device <board-ip> --ota-password <ota_password>
```

or in the ESPHome dashboard: **Install → Wirelessly**. Only
`firmware.ota.bin` can be uploaded over Wi-Fi (never the factory image).

---

## 7. Verify the first boot

Watch the logs (`.\build.ps1 logs`, `esphome logs`, or the HA add-on LOGS).
A healthy boot looks like this:

```
[I][i2c]         found 0x2C, 0x18
[I][respeaker_xvf3800]: DFU version: 1.0.0
[I][respeaker_xvf3800]: Audio tuning sent: route=comms, ...
[I][xvf_i2s]: I2S_INPUT_PACKED set to 0
[I][xvf_i2s]: in_packed=0(st0) ... i2s_inactive=0 ...        # 0 = I2S active
[I][xvf_i2s]: BLD_MSG(st0)='inthost-lr48-...'                # must NOT be lr16
[I][wifi]: Connected
[I][sendspin.ws_server]: Starting server on port: 8928
```

The device joins your Wi-Fi as `respeaker-44mm.local`. Give it a **DHCP
reservation** in your router — OTA and Music Assistant are much happier with a
fixed IP.

---

## 8. Add to Home Assistant (controls & diagnostics)

**Settings → Devices & Services → Add Integration → ESPHome**

- Host: `respeaker-44mm.local` or its IP
- Encryption key: the `api_key` from `secrets.yaml` (or the inline key)

Entities you get:

| Entity | Function |
| --- | --- |
| Microphone mute | mutes the XVF3800 microphones |
| DSP firmware | version text sensor (1.0.0 for both firmware images) |
| Restart / Safe mode | buttons |
| Confirm Sendspin pairing | opens the 5-minute pairing window |
| Fix I2S input packing | re-sends `I2S_INPUT_PACKED = 0` to the DSP |
| reSpeaker 44mm | local media player entity |

HA may auto-discover the device via mDNS. If it does not (e.g. the HA host is
dual-homed or the network blocks multicast), just add it manually by IP.

---

## 9. Add to Music Assistant (the actual music)

1. Install/enable **Music Assistant 2.11.0b4 or newer** and open its UI.
2. **Settings → Players** — the **Sendspin** provider is built in and enabled
   by default. Within a few seconds **reSpeaker 44mm** should appear.
   - Not discovered? Open the Sendspin provider settings and add the board's
     **IP address** under **Manual IP addresses for discovery**.
3. Press play on any track with that player selected. Unpaired access works
   out of the box.
4. Optional verified pairing: in HA press **Confirm Sendspin pairing**, then
   enter `48293176` in Music Assistant within 5 minutes.

Expected behaviour: LED ring solid green while playing (brightness follows
volume), dim blue breathing while idle; **Microphone mute** turns the mics off.

![Music Assistant playing to the reSpeaker 44mm](screenshot.jpg)

*Music Assistant playing a SomaFM station to **reSpeaker 44mm** over Sendspin.*

**Network requirements:** the board and the Music Assistant host must be on
the same LAN/VLAN with mDNS allowed, TCP **8928** reachable on the board (and
TCP **8927** on the MA server for clients that connect to MA). If the HA/MA
host has multiple interfaces (e.g. Ethernet + Wi-Fi on different subnets),
use the manual-IP option and set MA's advertised/base URL to an address the
board can reach.

---

## 10. Multiple speakers (multi-room)

One speaker works on its own — Sendspin multi-room is optional. For each
additional unit, flash the same project but make these unique:

| Setting | Change to |
| --- | --- |
| `name` (hostname, entities) | `respeaker-44mm-2`, `-3`, … |
| `friendly_name` | e.g. `reSpeaker 44mm Kitchen` |
| `static_pairing_code` | a different 8-digit code per unit |

All units on the same LAN will appear as separate Sendspin players in Music
Assistant; group them there for synchronised playback.

---

## 11. Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| **Loud noise / garbled music** | XVF3800 is on the **16 kHz** I2S image (`BLD_MSG` contains `lr16`) or the USB image → flash `respeaker_44mm_i2s_c48k2ch_v1.0.0.bin`. Also make sure `I2S_INPUT_PACKED` is 0 (automatic at boot; button available). |
| No sound, no errors | Wrong firmware (USB image has no I2S clocks) or speaker not on the 4 Ω JST / 3.5 mm jack. Check `i2s_inactive=0` in the log. |
| `I2S bus write failed` | Clocks missing (wrong/16 kHz firmware) or wrong board wiring. |
| Buzzing / distortion at loud volume | Lower `volume_max` (default 85 %) — the LM48511 distorts above ~2.5–3 W. |
| Ring stays dark | Check the LED routing switch (D11) and power rail X0D33; the config drives the 24 LEDs over I2C. |
| MA cannot see the player | MA ≥ 2.11.0b4, same LAN, mDNS + TCP 8928; add the board IP manually in the Sendspin provider. |
| HA cannot discover the device | Add the ESPHome integration manually with `respeaker-44mm.local` or the IP + API key. |
| Build fails cloning `external_components` | Only the `-pi.yaml` uses GitHub components — first build needs GitHub access; or use `respk44-media-player.yaml` with the local `components/` folder. |
| OTA fails / times out | Use the board's DHCP-reserved IP and the OTA password; `esphome upload --file firmware.ota.bin --device <ip>`. |
| Wi-Fi won't connect | Must be 2.4 GHz; the ESP32-S3 does not see 5 GHz. Fallback hotspot: `reSpeaker 44mm Fallback Hotspot` with the AP password from your secrets. |

Diagnostics on the DSP: `I2S_INACTIVE` (ResID 35, CmdID 24) tells you whether
the array is exchanging I2S samples (`0` = active).

---

## 12. Credits & license

- `components/aic3104` and `components/respeaker_xvf3800` are vendored from
  [formatBCE/Respeaker-ESPHome-integration](https://github.com/formatBCE/Respeaker-ESPHome-integration)
  (ref `2026.12.0`, GPL-3.0 — keep `components/LICENSE.md`).
- Hardware and firmware: [Seeed wiki — reSpeaker 44 mm with XIAO](https://wiki.seeedstudio.com/respeaker_44mm_xiao_getting_started/),
  [Seeed 44 mm firmware repository](https://github.com/respeaker/reSpeaker_XVF3800_4MIC_44mm).
- Music Assistant Sendspin: [music-assistant.io — Sendspin](https://www.music-assistant.io/player-support/sendspin/).
- ESPHome components: [sendspin](https://esphome.io/components/sendspin/),
  [speaker_source](https://esphome.io/components/media_player/speaker_source/).

#HomeAssistant #ESPHome #MusicAssistant #Sendspin #reSpeaker #XVF3800 #XIAO #ESP32S3 #ESP32 #MultiRoomAudio #SmartHome #HomeAutomation #OpenSource #IoT #VoiceHardware #RaspberryPi
