# reSpeaker XVF3800 44 mm — Home Assistant voice satellite & Music Assistant player

ESPHome configurations that turn the **reSpeaker XVF3800 4-Mic Array 44 mm with
XIAO ESP32-S3 Plus** (SKU 100066841 / 100065276) into:

* a **Music Assistant** speaker using **Sendspin**, the synchronised multi-room protocol in MA, and/or
* a **Home Assistant voice satellite** with on-device wake word (**“Okay Nabu”**), Assist voice control and TTS announcements.

![Music Assistant playing a SomaFM station to the reSpeaker 44mm speaker](screenshot.jpg)

*Music Assistant playing a SomaFM station to **reSpeaker 44mm** over Sendspin — the active player is selected at the bottom right.*

📖 **New here?** Follow the step-by-step [INSTALL.md](INSTALL.md) for the music-only setup — hardware, the required 48 kHz XVF3800 firmware, ESPHome flashing, Home Assistant and Music Assistant setup, multi-room and troubleshooting. The voice-assistant variants below use the same hardware, firmware and flashing steps.

## Firmware variants

| YAML | Home Assistant | Voice Assistant (“Okay Nabu” + TTS) | Music Assistant (Sendspin) | Build target |
| --- | --- | --- | --- | --- |
| `respk44-media-player-pi.yaml` | Controls & diagnostics | — | ✅ | HA ESPHome Device Builder add-on (Raspberry Pi) — single file |
| `respk44-ha-va-pi.yaml` | ✅ | ✅ | — | HA ESPHome Device Builder add-on (Raspberry Pi) — single file |
| `respk44-ha-va-ma-pi.yaml` | ✅ | ✅ | ✅ | HA ESPHome Device Builder add-on (Raspberry Pi) — single file |
| `respk44-media-player.yaml` | Controls & diagnostics | — | ✅ | PC / CLI build with the local `components/` folder and `secrets.yaml` |

Which one should I use?

* **HA + VA only** → `respk44-ha-va-pi.yaml`. Home Assistant voice control, no Sendspin server, so the speaker does not appear in Music Assistant.
* **HA + VA + MA** → `respk44-ha-va-ma-pi.yaml`. The same voice assistant plus the Sendspin player; use this if you want both voice control and Music Assistant.
* **Music only** → `respk44-media-player-pi.yaml` (single file, for the HA add-on) or `respk44-media-player.yaml` (PC/CLI build, see [INSTALL.md](INSTALL.md)).

The three `-pi.yaml` files are **single-file** configurations for the Home Assistant **ESPHome Device Builder** add-on (Raspberry Pi or any host with GitHub access):

* the two custom components (`aic3104` + `respeaker_xvf3800`) are downloaded from GitHub at compile time (`formatBCE/Respeaker-ESPHome-integration@2026.12.0`) — no `components/` folder to copy;
* credentials are inline placeholders (`CHANGE_ME_*` / `YOUR_*`) — no `secrets.yaml` needed;
* the voice variants download the wake chime from the Home Assistant Voice PE sounds repository at compile time — no `sounds/` folder needed.

> First compile needs internet access from the build host (ESP-IDF toolchain + GitHub components). Replace all placeholders before compiling — see [Credentials](#credentials).

## Files

| File | Purpose |
| --- | --- |
| `INSTALL.md` | Complete music-only installation guide (start here for the music player) |
| `respk44-media-player-pi.yaml` | Music-only single-file config for the HA ESPHome add-on: components pulled from GitHub, credentials inline as placeholders |
| `respk44-ha-va-pi.yaml` | **HA + VA only** single-file config: voice assistant + Home Assistant controls, no Music Assistant |
| `respk44-ha-va-ma-pi.yaml` | **HA + VA + MA** single-file config: voice assistant + Home Assistant controls + Sendspin player for Music Assistant |
| `respk44-media-player.yaml` | Music-only device configuration for PC/CLI builds (local `components/`, `!secret` credentials) |
| `components/` | Vendored `aic3104` + `respeaker_xvf3800` C++ components (GPL-3.0) |
| `build.ps1` | Build/flash wrapper with the environment workarounds for the author's PC |
| `secrets.yaml.example` | Template for `secrets.yaml` (used only by `respk44-media-player.yaml`; `secrets.yaml` itself is git-ignored — never commit it) |
| `screenshot.jpg` | Music Assistant playing to the reSpeaker 44mm over Sendspin |
| `README.md` | This file |

The two components are vendored from
[formatBCE/Respeaker-ESPHome-integration](https://github.com/formatBCE/Respeaker-ESPHome-integration)
(ref `2026.12.0`, GPL-3.0 — keep `components/LICENSE.md` if you redistribute).
They are pinned copies, so the CLI build works offline and cannot break under you.
The `-pi.yaml` variants pull the same pinned ref from GitHub; to track upstream in
the local build, replace the `external_components:` block with:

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

* **ESPHome 2026.11** or newer (Sendspin, `speaker_source`, `micro_wake_word`, `voice_assistant`, `i2s_mode: secondary` are released components; tested with 2026.11.2).
* **Music Assistant 2.11.0b4** or newer for the MA variants. Sendspin needs protocol 1.0.0-rc1; the Sendspin player provider is built into MA and enabled by default.
* **Home Assistant** current release. For the voice variants, configure an Assist pipeline under **Settings → Voice assistants** (Home Assistant Cloud, or local engines such as Whisper, Home Assistant/Ollama and Piper).
* The array must run the **48 kHz I2S firmware**, where the XVF3800 generates BCLK, LRCLK and MCLK:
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
* 2.4 GHz Wi-Fi (the ESP32-S3 has no 5 GHz radio). For Music Assistant, mDNS must not be blocked and TCP **8928** must be reachable on the board (TCP **8927** on the MA server for clients connecting to MA).

## Credentials

Every `-pi.yaml` file contains placeholders — never publish real credentials in a public repository or issue.

| Placeholder | Where | What to enter |
| --- | --- | --- |
| `YOUR_WIFI_SSID` | `wifi.ssid` | Your **2.4 GHz** Wi-Fi network name |
| `YOUR_WIFI_PASSWORD` | `wifi.password` | Your Wi-Fi password |
| `CHANGE_ME_AP_PASSWORD` | `wifi.ap.password` | Fallback hotspot password, **minimum 8 characters** |
| `CHANGE_ME_BASE64_API_KEY` | `api.encryption.key` | 32 random bytes, base64 (`openssl rand -base64 32` or the ESPHome key generator). Must be valid base64 or validation fails with “Invalid key format, please check it's using base64.” Home Assistant asks for this key when you add the ESPHome integration |
| `CHANGE_ME_OTA_PASSWORD` | `ota.password` | Any password for future over-the-air updates |

Additional per-unit settings:

* `name` / `friendly_name` (in `substitutions:`) — make unique for each additional speaker (e.g. `respeaker-44mm-2`, `reSpeaker 44mm Kitchen`).
* `static_pairing_code` (MA variants only, default `48293176`) — 8-digit code for optional verified Sendspin pairing; use a different code per unit.
* `volume_max` (default `85%`) — lower it if the speaker distorts at high volume.

For the PC/CLI music-only variant (`respk44-media-player.yaml`), copy `secrets.yaml.example` to `secrets.yaml` and fill in `wifi_ssid`, `wifi_password`, `ap_password`, `api_key`, `ota_password`. `secrets.yaml` is git-ignored.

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

The voice variants enable `full_duplex: true` on the I2S bus: the XVF3800 sends
the processed 2-channel array audio on GPIO43 (channel 0 = comms/STT, channel 1 =
ASR/wake word), resampled from 48 kHz to 16 kHz for `micro_wake_word` and
`voice_assistant`. The wake chime is embedded at compile time from the
[Home Assistant Voice Preview Edition sounds](https://github.com/esphome/home-assistant-voice-pe/tree/dev/sounds)
(CC BY 4.0).

## Build and flash — Raspberry Pi / HA ESPHome Device Builder

1. Install the **ESPHome Device Builder** add-on (ESPHome 2026.11 or newer) in Home Assistant.
2. Create a new device named `respeaker-44mm` (board: Seeed Studio XIAO ESP32 S3 Plus, or ESP32-S3) and, when asked, enter your 2.4 GHz Wi-Fi SSID/password — the new Device Builder UI has a visual component view plus the YAML editor.
3. Replace the generated YAML with the `-pi.yaml` variant you want and replace the placeholders listed above. (The wizard writes `secrets.yaml`; the `-pi.yaml` files use inline placeholders, so copy the SSID/password into the `wifi:` block, or switch those lines to `!secret wifi_ssid` / `!secret wifi_password`.)
4. Save → **Install → Manual Download → Factory format (.bin)** and wait for the compile (the first build downloads the ESP-IDF toolchain and components; 15–30+ minutes on a Raspberry Pi 4, incremental afterwards).
5. Flash the first time over USB: connect the **XIAO's own USB-C port** (data cable) and use [web.esphome.io](https://web.esphome.io/) in Chrome/Edge, or plug the XIAO into the Raspberry Pi and use **Install → Plug into the computer running ESPHome Device Builder**. Later updates can use OTA with `firmware.ota.bin`.

The output files are `firmware.factory.bin` (USB/web flash) and `firmware.ota.bin` (OTA only — never upload the factory image over Wi-Fi).

## Build and flash on the author's PC (CLI, music-only)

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

## Add to Home Assistant

After flashing, the device joins Wi-Fi as **`respeaker-44mm.local`** (a DHCP reservation is recommended).

**Settings → Devices & Services → ESPHome** — accept the discovered device, or add it manually with host `respeaker-44mm.local` (or its IP) and the encryption key you set for `CHANGE_ME_BASE64_API_KEY`.

Entities:

| Entity | Function |
| --- | --- |
| **reSpeaker 44mm** (`media_player`) | Local media player / announcement target |
| **Microphone mute** (`switch`) | Mutes the XVF3800 microphones and lights the red LED |
| **Wake sound** (`switch`, voice variants only) | Enables the wake chime before the assistant listens |
| **DSP firmware** (`sensor`) | XVF3800 firmware version (`1.0.0` for both I2S images) |
| **Restart** / **Safe mode** (`button`) | Reboot normally / into safe mode |
| **Confirm Sendspin pairing** (`button`, MA variants only) | Opens the 5-minute Music Assistant pairing window |
| **Fix I2S input packing** (`button`) | Re-sends `I2S_INPUT_PACKED = 0` to the DSP |

### Voice assistant (HA + VA variants)

1. Go to **Settings → Voice assistants → Add assistant** and choose your Conversation agent, Speech-to-text and Text-to-speech engines (Home Assistant Cloud for a quick start, or Whisper/Home Assistant/Ollama/Piper locally).
2. Open the **ESPHome** integration device page for **reSpeaker 44mm** and select that assistant pipeline for the device.
3. Say **“Okay Nabu”**. After the wake chime, ask your question. The wake word is detected on the device by microWakeWord; wake detection starts when Home Assistant connects and is ignored while **Microphone mute** is on.

## Add to Music Assistant (MA variants)

Use `respk44-media-player-pi.yaml` (music only) or `respk44-ha-va-ma-pi.yaml` (voice assistant + music). `respk44-ha-va-pi.yaml` has no Sendspin server and will not appear in Music Assistant.

1. MA → Settings → Players. The device appears by itself as a **Sendspin** player (`respeaker-44mm-player`) once it is on the network.
   * mDNS must not be blocked, and TCP **8928** must be reachable.
   * Not discovered? Open the Sendspin provider settings and add the board's IP under **Manual IP addresses for discovery**.
2. Unpaired access is on by default, so it can play immediately (*Connect unpaired*). For a verified pairing, press **Confirm Sendspin pairing** on the device (in Home Assistant) and enter the pairing code (`48293176` by default, or your `static_pairing_code`) in MA within 5 minutes.
3. Physical volume buttons (routed to the XVF3800) change the codec gain directly and keep working with Sendspin; ESPHome's software volume multiplies on top, which is why `volume_max` is 85%.

## LED ring

The 24 WS2812 LEDs are driven by the XVF3800, not by the XIAO. The config uses the DSP's own effect engine over I2C:

* **Music variants:** playing → solid **green**, brightness follows the media player volume (`30 + volume × 200`, so 30–230 of 255); idle / paused → **breathing dim blue** at brightness 40.
* **Voice variants:** idle → dim blue breathing; listening → solid cyan; thinking → breathing amber; speaking (TTS) → solid green; error → breathing red; music playing (HA + VA + MA) → solid green with brightness following volume.

The first ring update waits 3 s after boot so the XVF3800's own animation can finish. Setting a colour replaces the DSP's DoA animation until the next reboot.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| No sound, no errors | Is the XVF3800 on the **I2S** firmware? The USB image produces no I2S clocks. Listen for `I2S` warnings at boot; `I2S_INACTIVE` (resid 35, cmd 24) should be `0`. |
| Sound is noise / garbled | Check the DSP runs the 48 kHz image: the boot log `BLD_MSG` must not contain `lr16`. The YAML already forces `I2S_INPUT_PACKED = 0` over I2C on every boot (and exposes a **Fix I2S input packing** button); `xvf_host.py I2S_INPUT_PACKED --values 0 0` does the same by hand. |
| Config validation fails: “Invalid key format, please check it's using base64” | Replace `CHANGE_ME_BASE64_API_KEY` in `api.encryption.key` with a real 32-byte base64 key (`openssl rand -base64 32`). |
| Build fails cloning `external_components` | The `-pi.yaml` files download components from GitHub on first compile — check internet/DNS on the build host, or use the local `components/` variant (`respk44-media-player.yaml`) on a PC. |
| DMA write errors | `W (xx) i2s_audio: I2S bus write failed` usually means the clocks are missing (wrong firmware) or BCLK/LRCK are swapped. |
| Ring stays dark | The ring rail is X0D33. The config powers it on every update; if it stays dark, the LED switch (D11) may be routed to the XIAO. |
| MA cannot see the player | mDNS/port 8928, and MA must be 2.11.0b4 or newer. Make sure you flashed an MA variant (`respk44-media-player-pi.yaml` or `respk44-ha-va-ma-pi.yaml`), not `respk44-ha-va-pi.yaml`. |
| Wake word does not trigger | Microphone is muted (**Microphone mute** on), the device is not connected to the HA API (microWakeWord starts on client connect), or the log shows `Wake word detection stopped, restarting it`. |
| Voice assistant does not answer | No Assist pipeline assigned to the device, or STT/TTS/conversation agent not configured in **Settings → Voice assistants**. |
| Distortion at high volume | Lower `volume_max`; the LM48511 distorts above roughly 2.5–3 W. |
| OTA fails / times out | Use the board's DHCP-reserved IP and the OTA password. Only `firmware.ota.bin` can be sent over Wi-Fi. |
| Wi-Fi will not connect | Must be a 2.4 GHz network. A fallback hotspot **reSpeaker 44mm Fallback Hotspot** appears with the AP password you configured. |

Diagnostics on the DSP: `I2S_INACTIVE` (resid 35, cmd 24) tells you whether the
array is actually exchanging samples with I2S. The YAML also logs `BLD_MSG`,
`in_packed`, `out_packed`, `i2s_inactive`, `far_dsp` and `dac_dsp` at boot.

## Sources

* [Seeed wiki — 44 mm with XIAO](https://wiki.seeedstudio.com/respeaker_44mm_xiao_getting_started/)
* [Seeed wiki — LED effects](https://wiki.seeedstudio.com/respeaker_44mm_xiao_led_effects/)
* [Seeed 44 mm repo (firmware + host control)](https://github.com/respeaker/reSpeaker_XVF3800_4MIC_44mm)
* [formatBCE Respeaker ESPHome integration](https://github.com/formatBCE/Respeaker-ESPHome-integration)
* [Home Assistant Voice PE sounds](https://github.com/esphome/home-assistant-voice-pe/tree/dev/sounds) (CC BY 4.0)
* [ESPHome sendspin](https://esphome.io/components/sendspin/) · [speaker_source](https://esphome.io/components/media_player/speaker_source/) · [micro_wake_word](https://esphome.io/components/micro_wake_word/) · [voice_assistant](https://esphome.io/components/voice_assistant/)

#HomeAssistant #ESPHome #MusicAssistant #Sendspin #reSpeaker #XVF3800 #XIAO #ESP32S3 #ESP32 #MultiRoomAudio #SmartHome #HomeAutomation #OpenSource #IoT #VoiceHardware #RaspberryPi
