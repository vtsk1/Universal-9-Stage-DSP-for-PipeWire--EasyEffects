# Universal 9-Stage DSP for PipeWire / EasyEffects

Automated Bash script to install, configure, and remove a unified DSP audio processing chain on Linux (PipeWire + EasyEffects) with full logging and `systemd --user` integration.

**Commissioned by:** `Volodymyr Voitsitskyi : volodymyr.voitsitskyi@gmail.com`  
**Created with Google AI Ultra:** https://ai.dev/ultra

## Features
* Automatic package manager detection (`apt`, `dnf`, `pacman`, `zypper`, `flatpak`) to install `easyeffects` and audio plugins with live terminal and log output.
* Generates the `universal_dsp_9stage.json` preset with configured `left` and `right` equalizer channels, `crossfeed`, `exciter`, `crossover`, and True-Peak `limiter`.
* Interactive menu when run without arguments (`I` — Install, `U` — Uninstall, `C` — Cancel) and direct CLI flags (`--install`, `--uninstall`, `--apply`, `--status`).
* Creates a `systemd --user` service forwarding graphical session environment variables.

## Usage
```bash
chmod +x universal-dsp.sh

# Interactive menu
./universal-dsp.sh

# Or direct CLI flags
./universal-dsp.sh --install
./universal-dsp.sh --uninstall
./universal-dsp.sh --status


#BadSoundLinux #BadSoundDebian #LinuxAudio #DebianAudio #PipeWire #EasyEffects #AudioFix #LinuxSound #SoundQuality #DSP #AudioDSP #Equalizer #BauerCrossfeed #LinkwitzRiley #TruePeak #HiFiLinux #AudiophileLinux #OpenSourceAudio #DebianTrixie #LinuxDesktop #BangAndOlufsen
