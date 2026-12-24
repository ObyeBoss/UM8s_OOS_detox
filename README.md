# UM8s OP13 OOS/COS Detox

**Target:** OnePlus 13 (`GLO CPH2653` tested) OxygenOS/ColorOS 16/17

**Requirements:** KernelSU (+ its forks) / Magisk / APatch

OnePlus 13 optimization module that removes hidden tracking/telemetry, excessive logging overhead, background drain, improves Wi-Fi/cellular, GPS, app responsiveness, and fast charging
---

## Features

### Battery & Privacy
- **Stops OPPO / Qualcomm background logging & telemetry:** Disables hidden diagnostic services, crash/dump collectors, telemetry, and usage trackers while leaving essential components intact.
- **Blocks OPLUS tracking & ad domains:** Includes a systemless `hosts` list for OPPO/HeyTap analytics and ads. If you already use another `hosts` module, your rules are merged automatically instead of conflicting.
- **Google Play Services (GMS) Doze:** Restricts background wakeups, telemetry services, and unused permissions (`Nearby/UWB/Health`) to cut idle drain. Unused if you already use another GMS Doze module to prevent conflicts.

### Connectivity & GPS
- **Wi-Fi & Network:** Improves Wi-Fi stability and speed, stops background Wi-Fi/Bluetooth scanning, and reduces network latency.
- **Modem:** Enables extra radio power-saving modes and silences cellular/IMS debug logs.
- **GPS / GNSS:** Uses GrapheneOS SUPL/NTP servers for faster, private locks with full positioning and intermediate fixes enabled.

### Performance & Charging
- **Global & User-App Tuning:** Extends CN-focused Oplus framework optimization app lists with popular global apps (YouTube/ReVanced/NewPipe, WhatsApp, Telegram, Spotify, Netflix, Chrome, Instagram, Gboard) and automatically detects your installed apps by Play Store category to apply matching launch, scrolling, splash-screen, audio, Wi-Fi/5G, and video-rotation optimizations. *(Note: reflash after installing new apps to pick them up.)*
- **Storage & Memory:** Enables OnePlus 13's gated F2FS/UFS storage tuning and tiered ZRAM swappiness, plus smoother binder scheduling.
- **Faster UI & Camera:** Pre-compiles Camera, SystemUI, Settings, and Gallery for faster app launches.
- **Fast Charging:** Includes updated thermal and PPS/UFCS fast-charging profiles for OnePlus 13.

---
