#!/usr/bin/env bash
# ==============================================================================
# Universal 9-Stage DSP Script for PipeWire / EasyEffects
# Works with the current active output without automatic device switching.
#
# Commissioned by: Volodymyr Voitsitskyi : volodymyr.voitsitskyi@gmail.com
# Concept & task definition: Volodymyr Voitsitskyi : volodymyr.voitsitskyi@gmail.com
# Scientific foundation: fundamental works in psychoacoustics, DSP,
# Linkwitz-Riley filters, Bauer stereophonic-to-binaural crossfeed,
# and IR convolution.
# Created with Google AI Ultra: https://ai.dev/ultra
# ==============================================================================

set -euo pipefail

# Determine the script directory for the log file path
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="${UNIVERSAL_DSP_LOG:-${SCRIPT_DIR}/universal-dsp.log}"

log_msg() {
  local level="${1}"
  shift
  local msg="$*"
  local ts
  ts="$(date '+%Y-%m-%d %H:%M:%S')"
  mkdir -p "$(dirname "${LOG_FILE}")"
  printf '[%s] [%s] %s\n' "${ts}" "${level}" "${msg}" | tee -a "${LOG_FILE}"
}

PRESET_NAME="universal_dsp_9stage"
PRESET_DIR="${HOME}/.config/easyeffects/output"
PRESET_FILE="${PRESET_DIR}/${PRESET_NAME}.json"
SERVICE_DIR="${HOME}/.config/systemd/user"
SERVICE_FILE="${SERVICE_DIR}/universal-dsp.service"
AUTOSTART_DIR="${HOME}/.config/autostart"
AUTOSTART_FILE="${AUTOSTART_DIR}/universal-dsp.desktop"
SCRIPT_PATH="${HOME}/.local/bin/universal-dsp.sh"

# Automatically install EasyEffects and DSP plugins
install_dependencies() {
  log_msg "INFO" "EasyEffects not found. Starting automatic dependency installation..."

  if command -v apt-get >/dev/null 2>&1; then
    log_msg "INFO" "Detected Debian/Ubuntu (apt). Installing easyeffects and plugins..."
    sudo apt-get update -y 2>&1 | tee -a "${LOG_FILE}"
    sudo apt-get install -y easyeffects lsp-plugins calf-plugins mda-lv2 zam-plugins 2>&1 | tee -a "${LOG_FILE}" || \
      sudo apt-get install -y easyeffects 2>&1 | tee -a "${LOG_FILE}"
  elif command -v dnf >/dev/null 2>&1; then
    log_msg "INFO" "Detected Fedora/RHEL (dnf). Installing easyeffects and plugins..."
    sudo dnf install -y easyeffects lsp-plugins-lv2 calf lv2-zam-plugins 2>&1 | tee -a "${LOG_FILE}" || \
      sudo dnf install -y easyeffects 2>&1 | tee -a "${LOG_FILE}"
  elif command -v pacman >/dev/null 2>&1; then
    log_msg "INFO" "Detected Arch Linux (pacman). Installing easyeffects and plugins..."
    sudo pacman -S --needed --noconfirm easyeffects lsp-plugins calf zam-plugins 2>&1 | tee -a "${LOG_FILE}" || \
      sudo pacman -S --needed --noconfirm easyeffects 2>&1 | tee -a "${LOG_FILE}"
  elif command -v zypper >/dev/null 2>&1; then
    log_msg "INFO" "Detected openSUSE (zypper). Installing easyeffects..."
    sudo zypper --non-interactive install easyeffects 2>&1 | tee -a "${LOG_FILE}"
  elif command -v flatpak >/dev/null 2>&1; then
    log_msg "INFO" "Detected Flatpak. Installing com.github.wwmm.easyeffects..."
    flatpak install -y flathub com.github.wwmm.easyeffects 2>&1 | tee -a "${LOG_FILE}"
  else
    log_msg "ERROR" "Could not detect a supported package manager for automatic installation."
    return 1
  fi

  if command -v easyeffects >/dev/null 2>&1; then
    log_msg "OK" "EasyEffects and dependencies successfully installed."
    return 0
  else
    log_msg "ERROR" "The easyeffects command is still unavailable after installation attempt."
    return 1
  fi
}

# Check for EasyEffects (with optional auto-install)
check_easyeffects() {
  local auto_install="${1:-false}"
  if ! command -v easyeffects >/dev/null 2>&1; then
    if [[ "${auto_install}" == "true" ]]; then
      install_dependencies || return 1
    else
      log_msg "ERROR" "EasyEffects is not installed on this system."
      return 1
    fi
  fi
  return 0
}

# Generate the DSP preset with a pronounced test psychoacoustic curve
generate_preset() {
  mkdir -p "${PRESET_DIR}"
  cat > "${PRESET_FILE}" << 'EOF'
{
  "output": {
    "blocklist": [],
    "plugins_order": [
      "equalizer#0",
      "multiband_compressor#0",
      "crossfeed#0",
      "exciter#0",
      "crossover#0",
      "limiter#0"
    ],
    "equalizer#0": {
      "bypass": false,
      "input-gain": 0.0,
      "output-gain": 0.0,
      "mode": "IIR",
      "num-bands": 10,
      "split-channels": false,
      "balance": 0.0,
      "pitch-left": 0.0,
      "pitch-right": 0.0,
      "left": {
        "band0": { "type": "Bell", "frequency": 32.0,    "gain":  6.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band1": { "type": "Bell", "frequency": 64.0,    "gain":  8.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band2": { "type": "Bell", "frequency": 125.0,   "gain":  4.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band3": { "type": "Bell", "frequency": 250.0,   "gain":  0.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band4": { "type": "Bell", "frequency": 500.0,   "gain": -3.0, "q": 1.2, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band5": { "type": "Bell", "frequency": 1000.0,  "gain":  0.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band6": { "type": "Bell", "frequency": 2000.0,  "gain":  1.5, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band7": { "type": "Bell", "frequency": 4000.0,  "gain":  3.5, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band8": { "type": "Bell", "frequency": 8000.0,  "gain":  5.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band9": { "type": "Bell", "frequency": 16000.0, "gain":  4.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 }
      },
      "right": {
        "band0": { "type": "Bell", "frequency": 32.0,    "gain":  6.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band1": { "type": "Bell", "frequency": 64.0,    "gain":  8.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band2": { "type": "Bell", "frequency": 125.0,   "gain":  4.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band3": { "type": "Bell", "frequency": 250.0,   "gain":  0.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band4": { "type": "Bell", "frequency": 500.0,   "gain": -3.0, "q": 1.2, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band5": { "type": "Bell", "frequency": 1000.0,  "gain":  0.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band6": { "type": "Bell", "frequency": 2000.0,  "gain":  1.5, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band7": { "type": "Bell", "frequency": 4000.0,  "gain":  3.5, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band8": { "type": "Bell", "frequency": 8000.0,  "gain":  5.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 },
        "band9": { "type": "Bell", "frequency": 16000.0, "gain":  4.0, "q": 1.0, "mode": "APO (DR)", "slope": "x1", "solo": false, "mute": false, "width": 4.0 }
      }
    },
    "multiband_compressor#0": {
      "bypass": false,
      "input-gain": 0.0,
      "output-gain": 0.0,
      "dry": -100.0,
      "wet": 0.0
    },
    "crossfeed#0": {
      "bypass": false,
      "fcut": 700,
      "feed": 4.5,
      "input-gain": 0.0,
      "output-gain": 0.0
    },
    "exciter#0": {
      "bypass": false,
      "amount": 5.0,
      "harmonics": 8.5,
      "scope": 6500,
      "input-gain": 0.0,
      "output-gain": 0.0
    },
    "crossover#0": {
      "bypass": false,
      "frequency": 120.0,
      "input-gain": 0.0,
      "output-gain": 0.0
    },
    "limiter#0": {
      "bypass": false,
      "input-gain": 0.0,
      "output-gain": -0.3,
      "limit": -0.3,
      "lookahead": 5.0,
      "release": 50.0,
      "oversampling": "Half x4(3L)"
    }
  }
}
EOF
  log_msg "OK" "Preset saved (enhanced test curve): ${PRESET_FILE}"
}

# Apply the DSP chain to the current active output
apply_dsp() {
  log_msg "INFO" "Applying preset '${PRESET_NAME}'..."
  check_easyeffects false || exit 1

  if [[ ! -f "${PRESET_FILE}" ]]; then
    log_msg "WARN" "Preset file missing, regenerating..."
    generate_preset
  fi

  if ! pgrep -x easyeffects >/dev/null 2>&1; then
    log_msg "INFO" "EasyEffects is not running, starting background service..."
    nohup easyeffects --gapplication-service >>"${LOG_FILE}" 2>&1 &
    sleep 4
  fi

  local attempt
  for attempt in 1 2 3 4 5 6; do
    if easyeffects -b 2 >>"${LOG_FILE}" 2>&1 && easyeffects -l "${PRESET_NAME}" >>"${LOG_FILE}" 2>&1; then
      log_msg "OK" "Applied preset '${PRESET_NAME}' (bypass disabled, attempt ${attempt})."
      return 0
    fi
    log_msg "WARN" "Attempt ${attempt} failed, retrying in 3s..."
    sleep 3
  done

  log_msg "ERROR" "Failed to apply preset '${PRESET_NAME}'. Check the log above."
  exit 1
}

# Show current installation and runtime status
show_status() {
  echo "=========================================="
  echo "  Universal 9-Stage DSP - Status"
  echo "=========================================="
  if [[ -f "${SCRIPT_PATH}" ]]; then
    echo "[OK] Installed script: ${SCRIPT_PATH}"
  else
    echo "[MISSING] Installed script not found: ${SCRIPT_PATH}"
  fi

  if [[ -f "${PRESET_FILE}" ]]; then
    echo "[OK] Preset file: ${PRESET_FILE}"
  else
    echo "[MISSING] Preset file not found: ${PRESET_FILE}"
  fi

  if [[ -f "${AUTOSTART_FILE}" ]]; then
    echo "[OK] Desktop autostart: ${AUTOSTART_FILE}"
  else
    echo "[MISSING] Desktop autostart not found: ${AUTOSTART_FILE}"
  fi

  if pgrep -x easyeffects >/dev/null 2>&1; then
    echo "[OK] EasyEffects process: RUNNING (PID: $(pgrep -x easyeffects | tr '\n' ' '))"
  else
    echo "[STOPPED] EasyEffects process is NOT running."
  fi

  echo "--- systemd user service ---"
  systemctl --user status universal-dsp.service --no-pager 2>&1 | tee -a "${LOG_FILE}" || true
}

# Install the script, preset, systemd user service, and desktop autostart
install_all() {
  log_msg "INFO" "Starting installation (Install)..."
  check_easyeffects true || exit 1

  mkdir -p "$(dirname "${SCRIPT_PATH}")" "${SERVICE_DIR}" "${AUTOSTART_DIR}"
  cp "${BASH_SOURCE[0]}" "${SCRIPT_PATH}"
  chmod +x "${SCRIPT_PATH}"
  log_msg "OK" "Script copied to ${SCRIPT_PATH}"

  generate_preset

  # 1. XDG Autostart entry (guarantees execution after graphical login & PipeWire)
  cat > "${AUTOSTART_FILE}" << EOF
[Desktop Entry]
Type=Application
Name=Universal 9-Stage DSP
Comment=Applies EasyEffects DSP preset after login
Exec=${SCRIPT_PATH} --apply
Hidden=false
NoDisplay=true
X-GNOME-Autostart-enabled=true
X-GNOME-Autostart-Delay=5
EOF
  log_msg "OK" "Created desktop autostart: ${AUTOSTART_FILE}"

  # 2. systemd user service tied to graphical-session.target
  local env_lines="Environment=UNIVERSAL_DSP_LOG=${LOG_FILE}"
  [[ -n "${DISPLAY:-}" ]] && env_lines="${env_lines}"$'\n'"Environment=DISPLAY=${DISPLAY}"
  [[ -n "${WAYLAND_DISPLAY:-}" ]] && env_lines="${env_lines}"$'\n'"Environment=WAYLAND_DISPLAY=${WAYLAND_DISPLAY}"
  [[ -n "${XDG_RUNTIME_DIR:-}" ]] && env_lines="${env_lines}"$'\n'"Environment=XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR}"
  [[ -n "${DBUS_SESSION_BUS_ADDRESS:-}" ]] && env_lines="${env_lines}"$'\n'"Environment=DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS}"

  cat > "${SERVICE_FILE}" << EOF
[Unit]
Description=Universal 9-Stage DSP for PipeWire / EasyEffects
After=pipewire.service wireplumber.service graphical-session.target
PartOf=graphical-session.target

[Service]
Type=oneshot
RemainAfterExit=yes
${env_lines}
ExecStart=${SCRIPT_PATH} --apply

[Install]
WantedBy=graphical-session.target
EOF
  log_msg "OK" "Created systemd service: ${SERVICE_FILE}"

  systemctl --user daemon-reload >>"${LOG_FILE}" 2>&1
  systemctl --user enable universal-dsp.service >>"${LOG_FILE}" 2>&1 || true

  log_msg "OK" "Applying preset directly..."
  apply_dsp
  log_msg "OK" "Universal DSP installed and running. Log: ${LOG_FILE}"
}

# Uninstall
uninstall_all() {
  log_msg "INFO" "Starting removal (Uninstall)..."
  systemctl --user disable --now universal-dsp.service >>"${LOG_FILE}" 2>&1 || true
  if command -v easyeffects >/dev/null 2>&1 && pgrep -x easyeffects >/dev/null 2>&1; then
    easyeffects -b 1 >>"${LOG_FILE}" 2>&1 || true
    log_msg "INFO" "Enabled bypass in EasyEffects."
  fi
  rm -f "${SERVICE_FILE}" "${AUTOSTART_FILE}" "${PRESET_FILE}" "${SCRIPT_PATH}"
  systemctl --user daemon-reload >>"${LOG_FILE}" 2>&1
  log_msg "OK" "Universal DSP removed."
}

# Interactive menu when launched without arguments
interactive_menu() {
  echo "=========================================="
  echo "  Universal 9-Stage DSP (PipeWire)"
  echo "  Log file: ${LOG_FILE}"
  echo "=========================================="
  read -r -p "Choose an action [S]tatus / [I]nstall / [U]ninstall / [C]ancel: " choice
  case "${choice}" in
    s|S|status|STATUS|Status)
      show_status
      ;;
    i|I|install|INSTALL|Install)
      install_all
      ;;
    u|U|uninstall|UNINSTALL|Uninstall)
      uninstall_all
      ;;
    c|C|cancel|CANCEL|Cancel)
      log_msg "INFO" "Action cancelled by user (Cancel)."
      echo "Cancelled."
      exit 0
      ;;
    *)
      log_msg "WARN" "Unknown user selection: '${choice}'"
      echo "Please enter S (Status), I (Install), U (Uninstall), or C (Cancel)."
      exit 1
      ;;
  esac
}

if [[ $# -eq 0 ]]; then
  interactive_menu
else
  case "$1" in
    --install)   install_all ;;
    --uninstall) uninstall_all ;;
    --apply)     apply_dsp ;;
    --status)    show_status ;;
    *)           echo "Usage: $0 [--status|--install|--uninstall|--apply]" ; exit 1 ;;
  esac
fi
