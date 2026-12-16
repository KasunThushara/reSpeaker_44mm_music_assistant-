# reSpeaker XVF3800 44 mm — Music Assistant player

ESPHome configuration that turns the **reSpeaker XVF3800 4-Mic Array 44 mm with
XIAO ESP32-S3 Plus** (SKU 100066841 / 100065276) into a **Music Assistant**
speaker using **Sendspin**, the synchronised multi-room protocol in MA.

Music only. The wake-word / TTS variant is phase 2 (see the bottom).

![Music Assistant playing a SomaFM station to the reSpeaker 44mm speaker](screenshot.jpg)

*Music Assistant playing a SomaFM station to **reSpeaker 44mm** over Sendspin — the active player is selected at the bottom right.*

📖 **New here? Follow the step-by-step [INSTALL.md](INSTALL.md)** — hardware,
the required 48 kHz XVF3800 firmware, ESPHome flashing, Home Assistant and
Music Assistant setup, multi-room and troubleshooting.

## Files

| File | Purpose |
| --- | --- |
| `INSTALL.md` | Complete installation guide (start here) |
| `screenshot.jpg` | Music Assistant playing to the reSpeaker 44mm over Sendspin |
| `respk44-media-player.yaml` | Device configuration (single file, no packages) |
| `respk44-media-player-pi.yaml` | Same config for the HA ESPHome add-on: components pulled from GitHub, credentials inline as `CHANGE_ME` placeholders, no `components/` to copy |
| `components/` | Vendored `aic3104` + `respeaker_xvf3800` C++ components |
| `build.ps1` | Build/flash wrapper with the env workarounds for this PC |
| `secrets.yaml` | Wi-Fi, API key, OTA password (yours, do not publish) |
| `secrets.yaml.example` | Template for `secrets.yaml` |
| `README.md` | This file |

The two components are vendored from
[formatBCE/Respeaker-ESPHome-integration](https://github.com/formatBCE/Respeaker-ESPHome-integration)
(ref `2026.12.0`, GPL-3.0 — keep `components/LICENSE.md` if you redistribute).
They are pinned copies, so the build works offline and cannot break under you.
To track upstream instead, replace the `external_components:` block with:

```yaml
external_components:
  - source:
      type: git
      url: https://github.com/formatBCE/Respeaker-ESPHome-integration
      ref: 2026.12.0
    components: [aic3104, respeaker_xvf3800]
    refresh: 1d
```

Only the components are used. The repository's DSP DFU binary is **not** used:
it is a 12-LED / 66 mm build, the 44 mm keeps Seeed's own I2S firmware.

## Requirements

* **ESPHome 2026.11** or newer (Sendspin, `speaker_source`, `i2s_mode:
  secondary` are all released components).
* **Music Assistant 2.11.0b4** or newer. Sendspin needs protocol 1.0.0-rc1; the
  Sendspin player provider is built into MA and enabled by default.
* The array must run the **48 kHz I2S firmware**, where the XVF3800 generates
  BCLK, LRCLK and MCLK:
  [`xmos_firmwares/i2s/respeaker_44mm_i2s_c48k2ch_v1.0.0.bin`](https://github.com/respeaker/reSpeaker_XVF3800_4MIC_44mm)
  (the file name in the Seeed repo has a space before `_v1.0.0.bin`).
  The other I2S image, `respeaker_44mm_i2s_c16k2ch_v1.0.0.bin`, clocks the bus
  at 16 kHz and turns music into noise with this 48 kHz config.
  Both images report version `1.0.0`; the boot log line `BLD_MSG='...'` shows
  `inthost-lr16-sqr-i2c` for the 16 kHz image (an `lr48` build for the 48 kHz
  image). If the board runs the USB image or the 16 kHz image, reflash: enter
  Safe Mode (hold mute while applying power) and use USB DFU (`dfu-util -R -e
  -a 1 -D <file>.bin` on the array's USB-C port, near the 3.5 mm jack).
* A 4 Ω speaker on the JST connector, or headphones on the 3.5 mm jack.

## Wiring (fixed by the board, do not change)

| Signal | XIAO pad | ESP32-S3 GPIO | Direction |
| --- | --- | --- | --- |
| I2C SDA | D4 | GPIO5 | XVF3800 `0x2C`, AIC3104 `0x18` |
| I2C SCL | D5 | GPIO6 | |
| I2S LRCK | D8 | GPIO7 | XVF3800 → XIAO |
| I2S BCLK | D9 | GPIO8 | XVF3800 → XIAO |
| I2S MCLK | D10 | GPIO9 | XVF3800 → codec (unused by the slave) |
| I2S DIN (record) | D6 | GPIO43 | XVF3800 → XIAO |
| I2S DOUT (playback) | D7 | GPIO44 | XIAO → XVF3800 |

The ESP32 runs the bus in `i2s_mode: secondary` because the XVF3800 is the I2S
clock master. Playback goes XIAO → XVF3800 → AIC3104 → LM48511 → speaker, so the
DSP keeps the AEC reference and its own volume stage in the path.

## Build and flash on this machine

ESPHome lives in a dedicated venv at `D:\esphome\.venv` (Python 3.13,
ESPHome 2026.11.2). Use `build.ps1`, it sets the environment this machine needs:

```powershell
cd D:\esphome\respeaker-44mm
.\build.ps1 config     # validate the YAML, no compile
.\build.ps1 compile    # build only
.\build.ps1 run        # build + flash over USB
.\build.ps1 upload     # build + OTA
.\build.ps1 logs
```

Connect the XIAO USB-C port (the XIAO is the host; the array's own USB port is
not used in I2S mode) for the first `run`. After that `upload` works OTA.

Two things `build.ps1` fixes, in case you build by hand:

* `IDF_PATH` is set globally on this PC to a deleted ESP-IDF checkout. ESPHome
  then skips installing its own toolchain and fails with
  `cmake executable not found in ESP-IDF environment`. The script clears it, so
  ESPHome installs IDF 5.5.6 itself under `D:\esphome\idf-tools`.
* Direct GitHub release downloads are very slow here, so the framework comes
  through `gh-proxy.com` (`ESPHOME_IDF_FRAMEWORK_MIRRORS`) and the toolchain
  through `dl.espressif.com/github_assets` (`IDF_GITHUB_ASSETS`).

The first build downloads ~1.5 GB of toolchain; later builds are incremental.

## Add to Music Assistant

1. MA → Settings → Players. The device appears by itself as a **Sendspin**
   player (`respeaker-44mm-player`) once it is on the network.
   * mDNS must not be blocked, and TCP **8928** must be reachable.
2. Unpaired access is on by default, so it can play immediately
   (*Connect unpaired*). For a verified pairing, press **Confirm Sendspin
   pairing** on the device and enter `48293176` in MA within 5 minutes.
   Change the code in the YAML if you run several units.
3. Optional: ESPHome entities (mute, DSP firmware, restart) also appear in Home
   Assistant after you add the ESPHome integration with the API key from
   `secrets.yaml`.

## LED ring

The 24 WS2812 LEDs are driven by the XVF3800, not by the XIAO. The config uses
the DSP's own effect engine over I2C:

* **playing** → solid **green**, brightness follows the media player volume
  (`30 + volume × 200`, so 30–230 of 255)
* **idle / paused** → **breathing dim blue** at brightness 40

The first ring update waits 3 s after boot so the XVF3800's own animation can
finish. Setting a colour replaces the DSP's DoA animation until the next reboot.
The physical volume buttons (routed to the XVF3800) change the codec gain
directly and keep working with Sendspin; ESPHome's software volume multiplies on
top, which is why `volume_max` is 85%.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| No sound, no errors | Is the XVF3800 on the **I2S** firmware? The USB image produces no I2S clocks. Listen for `I2S` warnings at boot. |
| Sound is noise / garbled | Check the DSP runs the 48 kHz image: the boot log `BLD_MSG` must not contain `lr16`. The YAML already forces `I2S_INPUT_PACKED = 0` over I2C on every boot (and exposes a **Fix I2S input packing** button); `xvf_host.py I2S_INPUT_PACKED --values 0 0` does the same by hand. |
| DMA write errors | `W (xx) i2s_audio: I2S bus write failed` usually means the clocks are missing (wrong firmware) or BCLK/LRCK are swapped. |
| Ring stays dark | The ring rail is X0D33. The config powers it on every update; if it stays dark, the LED switch (D11) may be routed to the XIAO. |
| MA cannot see the player | mDNS/port 8928, and MA must be 2.11.0b4 or newer. |
| Distortion at high volume | Lower `volume_max`; the LM48511 distorts above roughly 2.5–3 W. |

Diagnostics on the DSP: `I2S_INACTIVE` (resid 35, cmd 24) tells you whether the
array is actually exchanging samples with I2S.

## Phase 2: wake word + TTS

Add `respk44-voice-assistant.yaml` in this folder:

* I2S bus becomes `full_duplex: true`
* microphone: `i2s_audio` (GPIO43, 32bit, 48 kHz) + `decimator` → 16 kHz
* `micro_wake_word` + `voice_assistant`, TTS on the announcement pipeline
* optional `sendspin.source:` to feed the array's microphone into MA

The music player, mixer, AIC3104 and LED logic above are reused unchanged.

## Sources

* [Seeed wiki — 44 mm with XIAO](https://wiki.seeedstudio.com/respeaker_44mm_xiao_getting_started/)
* [Seeed wiki — LED effects](https://wiki.seeedstudio.com/respeaker_44mm_xiao_led_effects/)
* [Seeed 44 mm repo (firmware + host control)](https://github.com/respeaker/reSpeaker_XVF3800_4MIC_44mm)
* [formatBCE Respeaker ESPHome integration](https://github.com/formatBCE/Respeaker-ESPHome-integration)
* [ESPHome sendspin](https://esphome.io/components/sendspin/) · [speaker_source](https://esphome.io/components/media_player/speaker_source/)

#HomeAssistant #ESPHome #MusicAssistant #Sendspin #reSpeaker #XVF3800 #XIAO #ESP32S3 #ESP32 #MultiRoomAudio #SmartHome #HomeAutomation #OpenSource #IoT #VoiceHardware #RaspberryPi
