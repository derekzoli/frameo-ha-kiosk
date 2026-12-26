# Frameo photo frame → Home Assistant gate & doorbell panel

*[Italiano](README.it.md)*

Cheap Frameo digital photo frames (Rockchip, Android 6, about €50) turned into wall/desk panels for
Home Assistant: live gate camera, **open gate** / **open pedestrian gate** buttons, doorbell ring with
sound, and an optional solar/house/grid power bar.

| Frame on good Wi-Fi: live video | Frame on a Wi-Fi repeater: fast snapshots + energy bar |
|---|---|
| ![Frame with live video](docs/images/frame-b-stream.jpg) | ![Frame with energy overlay](docs/images/frame-a-energy.jpg) |

## Why
These frames are cheap, have a decent screen, a speaker and Wi-Fi. They also come with a 2015 WebView,
a firmware that blocks apps from starting at boot, and a weak Wi-Fi chip.
The standard Home Assistant dashboard does not run on them. This repo shows how we worked around every one of those limits.

## What the panel does
- Full-screen camera, clock and date
- Big round buttons with a double-tap confirmation (gate, pedestrian gate)
- Doorbell: pulsing bell, looping ding-dong, **ANNULLA** (dismiss) button that also ends the call on the intercom
- Double-tap zoom on the camera image
- Large **"SIGNAL LOST… WAITING FOR RECONNECTION"** warning with an hourglass, and automatic recovery
  after Home Assistant restarts or short Wi-Fi drops
- Optional power bar (solar production, house consumption, grid import)
- Optional Wi-Fi icon (`wifibtn=1`) coloured by signal strength; two taps restart the frame's Wi-Fi.
  A second icon reboots the frame, again with two taps
- On the phone: a notification with a photo when the doorbell rings, and a browsable photo history with zoom

## One page, different frames
Every frame opens the **same HTML page** with different URL parameters, so each one gets its own layout
without duplicating code:

```
# frame with good Wi-Fi: smooth MJPEG video
.../local/cancello.html?cam=camera.gate_substream&btn=script.open_gate&mode=stream#TOKEN

# frame on a Wi-Fi repeater: 3 parallel snapshots from a downscaled camera, plus the energy bar
.../local/cancello.html?cam=camera.gate_small&btn=script.open_gate&mode=snap&every=300&par=3&energia=1&wifibtn=1#TOKEN
```

The Home Assistant token goes **after the `#`**, so the browser never sends it to the server and it is
never written in the page (files in `/local` are readable without login).

## Repository layout
| path | what |
|---|---|
| `www/cancello.html` | the frame panel (ES5 + XMLHttpRequest, runs on WebView 44) |
| `www/citofono.html` | the same panel for phones, inside a Home Assistant dashboard (no token needed) |
| `www/dingdong.wav` | doorbell sound |
| `android/kiosk_start.sh` | starts Fully Kiosk at boot (the firmware blocks it), restarts it if it closes, Wi-Fi watchdog |
| `android/wifi_reset.sh` | tiny local server (127.0.0.1:8099) behind the Wi-Fi and reboot icons |
| `homeassistant/proxy-camera.yaml` | downscaled camera for slow Wi-Fi (~130 KB per snapshot instead of ~450 KB) |
| `homeassistant/dashboard-citofono.json` | phone doorbell dashboard |
| `homeassistant/doorbell-history.yaml` | doorbell notification with photo, 15-day photo history, call scripts |
| `homeassistant/camera-reboot-section.yaml` | dashboard tiles to reboot cameras |
| `docs/GUIDA.it.md` | full step-by-step guide (Italian) |

## Quick start
1. Enable ADB on the frame (Frameo → Settings → About → Beta program), connect it **directly** to the PC with a data cable.
2. Check the hardware: Android version, root (`su -c id`), WebView version, Wi-Fi link speed.
3. Copy `www/*` to `/config/www/` in Home Assistant.
4. Install **Fully Kiosk** (free version, kiosk mode off), set `startURL` to the panel URL with your token.
5. Disable the Frameo app and OTA updates, install a minimal launcher, copy both `android/*.sh` scripts to `/system/bin/`
   (set your Home Assistant and router IPs in `kiosk_start.sh`) and call `kiosk_start.sh` from `/system/bin/install-recovery.sh` so the panel starts at boot.

The details, including how to edit Fully's settings without losing them, are in [docs/GUIDA.it.md](docs/GUIDA.it.md).

## Lessons learned
- **Old WebView:** write plain ES5. No `fetch`, no arrow functions. `pause()` does not stop a looping `<audio>`, so remove its source instead.
- **Boot:** the Rockchip firmware kills downloaded apps at boot ("process is bad"). A root script hooked into
  `install-recovery.sh` starts the kiosk.
- **Fully Kiosk settings:** edit the XML only with the app disabled, on the PC, then write it back with `cat`.
  Editing it on the device reset everything.
- **Cache:** Home Assistant serves `/local` with a 31-day cache. Set Fully `cacheMode=2`, otherwise changes never show.
- **Wi-Fi:** a frame connected to a repeater with wireless backhaul got a snapshot every 2–4 s. A downscaled proxy camera
  plus 3 parallel requests brought it to about 0.6 s. Half a metre from the router, the chip was disconnected
  every 2 s (reason 34), so keep a few metres from the access point.
- **Strong signal, bad link:** a frame showed -39 dBm but lost 15–40% of its packets, with delays up to 3.6 s; a reboot fixed it.
  So `kiosk_start.sh` checks packet loss and delay every minute instead of trusting the signal, and restarts Wi-Fi after
  3 bad checks in a row (then waits 10, 20, 40, 60 minutes before trying again). The restart logic has only been tested
  in simulation so far.
- **Video quality:** the ONVIF integration's FFmpeg arguments `-pred 1 -q:v 3` give a sharp MJPEG stream.
- **When the camera is the problem:** one day the camera's HTTP snapshot service became unstable while RTSP still worked.
  Switching the frame to `mode=stream` and adding "reboot camera" tiles to the dashboard fixed it.
- **Test outages without restarting HA:** on the frame,
  `iptables -I OUTPUT -d <HA_IP> -p tcp --dport 8123 -j REJECT` (then `-D`).

## Hardware used
- Jeemak F15 (15.6", 1280x800) and BMY-107: RK312x, Android 6.0.1, rooted out of the box, WebView 44
- ONVIF IP camera, Vimar Elvox Tab 7S Wi-Fi intercom via
  [ha-vimar-intercom](https://github.com/ha-vimar/ha-vimar-intercom)
- Home Assistant OS on a Raspberry Pi 5

Entity names in the examples (`script.apri_cancello`, `button.vimar_intercom_apri_porta`, …) are ours: replace them with yours.

## License
MIT. See [LICENSE](LICENSE).
