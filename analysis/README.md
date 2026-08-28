# GroovyArcade 2025.08 (kmsraw+PipeWire) vs Real NeoGeo Latency Analysis

## System Configuration

- **CPU:** Intel Core i5-4690K@4.5GHz
- **GPU:** Radeon R7 260X with radeon kernel driver
- **Sound:** On-board HDA Intel
- **OS:** Fully updated GroovyArcade (2026-07-31) with patches from `prep.sh`

## GroovyArcade Configuration (`prep.sh`)

If the NeoGeo 240p test suite is needed, the included groovymame package needs to be built. The gm-vmtouch package needs to be built and installed regardless.

The following changes were applied to optimize the system for low latency:

- **Real-time kernel:** Installed and configured `linux-rt-15khz`.
- **Realtime priority:** Granted realtime scheduling priority (`rtprio 95`, `memlock unlimited`) to the `audio` group and high priority (`nice -19`) to the `arcade` user in `/etc/security/limits.conf`.
- **PipeWire quantum:** Disabled power-of-two quantum restriction (`clock.power-of-two-quantum = false`) to allow non-power-of-two values like 48, reducing audio latency.
- **Time synchronization:** Disabled `systemd-timesyncd` and replaced it with a one-shot `chronyd` service to set the clock once at boot, avoiding NTP drift during gameplay.
- **GroovyMAME priority:** Configure to launch with `nice -n -19` for high priority.
- **PipeWire latency:** Set `PIPEWIRE_LATENCY=48/48000` (48 samples at 48 kHz) in `/home/arcade/.bash_profile`.
- **Executable preloading:** Installed and enabled `gm-vmtouch` to load the GroovyMAME binary into RAM at boot, eliminating executable paging stutters.
- **MAME settings:** Modified `/home/arcade/.mame/mame.ini` to:
  - Set `sleep` to `0`
  - Set `audio_latency` to `3` (3 ms intermediate audio buffer)
  - Switch video renderer from `opengl` to `kmsraw`
  - Switch audio backend from `sdl` to `pipewire`

The `prep_extreme.sh` script isolates CPU cores from the kernel along with some other tweaks, but is likely overkill.

## Test Suite

All measurements used the **240p Test Suite 1.00 for NeoGeo** with MAME `audio_latency` set to `0.1`.

---

## Input Latency (Best Case)

### Test Pattern
Test Patterns → Color & Black Levels → White & RGB Screens

The measurement captures input registration from black screen to white screen, performed over multiple iterations.

### Results

| Setup | Details | Latency |
|-------|---------|---------|
| **Real NeoGeo** | Debounced, input goes directly into the board | Slightly less than 3.2 ms |
| **GroovyArcade** | Not debounced, measured before USB processing (1kHz poll rate) | Virtually identical to real NeoGeo best case |

![NeoGeo Best Case Input Latency](neogeo_best_case_input_latency.png)

**Plot of NeoGeo Best Case Input Latency**

![GroovyMAME Best Case Input Latency](gm_best_case_input_latency.png)

**Plot of GroovyMAME Best Case Input Latency**

---

## Notes on audio latency

### Research

This article (https://andrewmcpherson.org/instrumentslab-data/data/andrew/jack_am2016.pdf) suggests that not even professional musicians can detect latencies < 10 ms given no jitter.

For the measurements below, intermediate buffering latency was minimized. Given the findings in the article, in practice, this is not necessary, and intermediate buffering should be increased (`-audio_latency N`) to reduce the risk of underruns, which could produce audible artifacts.

A sensible default would be a PipeWire quantum of 1 ms and an `-audio_latency` setting of 3-4 ms. Given this, most games will run jitter-free at sub 10 ms latencies.

### Minimum Latency

The absolute minimum latency that is achievable with GA is 2x the quantum time. This is due to the need of intermediate buffering, resulting from the differing update rates between the audio produced by the emulator and the audio consumed by the sound system on a frame-by-frame basis.

If perfect synchronization between the emulator produced audio and sound system consumption is achieved, this can be reduced to 1x the quantum time. This is likely impossible in practice.

There is thus a fixed unavoidable latency of 2 ms in the below measurements (since the quantum is 48 and sample rate is 48000). The remaining latency is caused by mismatched timing in the emulated and actual system, such that the audio is delivered behind schedule. This is intentional, since lower input latency is proritized over of perfect A/V synchronization.

Using a lower PipeWire quantum and/or setting a higher frame delay margin (thus sacrificing input latency) will decrease the worst case audio latency.

## Audio Latency (Worst Case)

### Test Pattern
Audio Tests → Audio Sync Test

The measurement captures A/V synchronization by comparing screen flash against audio latency, performed over multiple iterations.

### Results

| Setup | Details | Latency |
|-------|---------|---------|
| **Real NeoGeo** | — | Approximately 380 µs |
| **GroovyArcade** | — | Less than 4 ms compared to real NeoGeo |

![NeoGeo Worst Case Audio Latency](neogeo_worst_case_audio_latency.png)

**Plot of NeoGeo Worst Case Audio Latency**

![GroovyMAME Worst Case Audio Latency](gm_worst_case_audio_latency.png)

**Plot of GroovyMAME Worst Case Audio Latency**

## Runtime Information

### Timing diagram around VSYNC

![Timing diagram of the 240p Test Suite 1.00 for NeoGeo on GroovyArcade](240png100.gif)

**Timing diagram of 240p Test Suite 1.00 for NeoGeo running on the GroovyArcade setup above**

### Runtime plot

The runtime plot is showing minimal intermediate buffering and no framedrops for the duration of the run (~10 minutes).

![Runtime plot](runtime.png)

## Summary

The best-case input latency is virtually identical compared to an actual NeoGeo. The worst-case audio latency is less than 4 ms during gameplay, however an intermediate audio buffer of 3-4 ms is recommended in practice.
