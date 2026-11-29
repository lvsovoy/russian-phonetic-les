#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com"
TARGET_DIR="${HOME}/.local/src/russian-phonetic-les"
BRANCH="master"

log() {
  echo "[russian-phonetic-les] $*"
}

require_cmd() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    exit 1
  fi
}

require_cmd git
require_cmd sudo

if [ -d "${TARGET_DIR}/.git" ]; then
  log "Repository exists at ${TARGET_DIR}; pulling latest changes"
  git -C "${TARGET_DIR}" fetch --all --tags --prune
  git -C "${TARGET_DIR}" checkout "${BRANCH}"
  git -C "${TARGET_DIR}" pull --ff-only
else
  log "Cloning repository into ${TARGET_DIR}"
  mkdir -p "$(dirname "${TARGET_DIR}")"
  git clone --depth 1 --branch "${BRANCH}" "${REPO_URL}" "${TARGET_DIR}"
fi

LINUX_DIR="${TARGET_DIR}/release/1.2/linux"
SYMBOLS_FILE="${LINUX_DIR}/ru_les"
XCOMPOSE_SNIPPET="${LINUX_DIR}/russian-phonetic-les.XCompose"

if [ ! -f "${SYMBOLS_FILE}" ] || [ ! -f "${XCOMPOSE_SNIPPET}" ]; then
  echo "Linux layout files were not found in ${LINUX_DIR}" >&2
  exit 1
fi

log "Installing keyboard symbols to /usr/share/X11/xkb/symbols/ru_les"
sudo cp "${SYMBOLS_FILE}" /usr/share/X11/xkb/symbols/ru_les

mkdir -p "${HOME}/.config/xkb/symbols"
cp "${SYMBOLS_FILE}" "${HOME}/.config/xkb/symbols/ru_les"

# Register ru_les in evdev.xml so fcitx5 / desktop pickers recognize the layout
EVDEV_XML="/usr/share/X11/xkb/rules/evdev.xml"
if [ -f "${EVDEV_XML}" ] && ! grep -q "<name>ru_les</name>" "${EVDEV_XML}"; then
  log "Registering ru_les in ${EVDEV_XML}"
  sudo cp "${EVDEV_XML}" "${EVDEV_XML}.bak"
  sudo python3 -c '
import xml.etree.ElementTree as ET
path = "/usr/share/X11/xkb/rules/evdev.xml"
tree = ET.parse(path)
root = tree.getroot()
layout_list = root.find("layoutList")
if layout_list is not None:
    layout = ET.SubElement(layout_list, "layout")
    cfg = ET.SubElement(layout, "configItem")
    ET.SubElement(cfg, "name").text = "ru_les"
    ET.SubElement(cfg, "shortDescription").text = "ru"
    ET.SubElement(cfg, "description").text = "Russian (Phonetic LES)"
    lang_list = ET.SubElement(cfg, "languageList")
    ET.SubElement(lang_list, "iso639Id").text = "rus"
    ET.indent(tree, space="  ")
    tree.write(path, encoding="utf-8", xml_declaration=True)
'
fi

XCOMPOSE_FILE="${HOME}/.XCompose"
MARKER_START="# >>> russian-phonetic-les start >>>"
MARKER_END="# <<< russian-phonetic-les end <<<"

if [ -f "${XCOMPOSE_FILE}" ] && grep -q "${MARKER_START}" "${XCOMPOSE_FILE}"; then
  log "Existing russian-phonetic-les section found in ${XCOMPOSE_FILE}; replacing"
  tmp_file="$(mktemp)"
  awk -v start="${MARKER_START}" -v end="${MARKER_END}" '
    $0 == start { skip=1; next }
    $0 == end { skip=0; next }
    !skip { print }
  ' "${XCOMPOSE_FILE}" > "${tmp_file}"
  mv "${tmp_file}" "${XCOMPOSE_FILE}"
fi

log "Appending compose rules to ${XCOMPOSE_FILE}"
{
  echo "${MARKER_START}"
  cat "${XCOMPOSE_SNIPPET}"
  echo "${MARKER_END}"
} >> "${XCOMPOSE_FILE}"

# --- Hyprland / Omarchy Activation ---
if command -v hyprctl >/dev/null 2>&1; then
  if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && [ -d "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr" ]; then
    HYPRLAND_INSTANCE_SIGNATURE="$(ls -t "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr" 2>/dev/null | head -n1)"
    export HYPRLAND_INSTANCE_SIGNATURE
  fi
fi

if command -v hyprctl >/dev/null 2>&1 && [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
  log "Detected active Hyprland/Omarchy session."

  HYPR_INPUT_LUA="${HOME}/.config/hypr/input.lua"
  if [ -f "${HYPR_INPUT_LUA}" ]; then
    cp "${HYPR_INPUT_LUA}" "${HYPR_INPUT_LUA}.bak"
    if grep -q "ru_les" "${HYPR_INPUT_LUA}"; then
      log "ru_les already present in ${HYPR_INPUT_LUA}"
    elif grep -q 'kb_layout[[:space:]]*=' "${HYPR_INPUT_LUA}"; then
      sed -i -E 's/(kb_layout[[:space:]]*=[[:space:]]*"[^"]*)"/\1,ru_les"/' "${HYPR_INPUT_LUA}"
    elif grep -q 'input[[:space:]]*=[[:space:]]*{' "${HYPR_INPUT_LUA}"; then
      tmp_lua="$(mktemp)"
      awk '
        !done && /input[[:space:]]*=[[:space:]]*\{/ {
          print
          print "    kb_layout = \"us,ru_les\","
          print "    kb_options = \"omarchy:shift_caps_compose,grp:alts_toggle\","
          done=1
          next
        }
        { print }
      ' "${HYPR_INPUT_LUA}" > "${tmp_lua}"
      mv "${tmp_lua}" "${HYPR_INPUT_LUA}"
    elif grep -q 'hl\.config[[:space:]]*([[:space:]]*{' "${HYPR_INPUT_LUA}"; then
      tmp_lua="$(mktemp)"
      awk '
        !done && /hl\.config[[:space:]]*\([[:space:]]*\{/ {
          print
          print "  input = {"
          print "    kb_layout = \"us,ru_les\","
          print "    kb_options = \"omarchy:shift_caps_compose,grp:alts_toggle\","
          print "  },"
          done=1
          next
        }
        { print }
      ' "${HYPR_INPUT_LUA}" > "${tmp_lua}"
      mv "${tmp_lua}" "${HYPR_INPUT_LUA}"
    else
      cat << 'EOF' >> "${HYPR_INPUT_LUA}"

hl.config({
  input = {
    kb_layout = "us,ru_les",
    kb_options = "omarchy:shift_caps_compose,grp:alts_toggle",
  },
})
EOF
    fi
  fi

  # Configure fcitx5 profile (must stop fcitx5 first so it doesn't overwrite profile on exit)
  if command -v fcitx5 >/dev/null 2>&1; then
    log "Configuring fcitx5 input methods..."
    systemctl --user stop omarchy-fcitx5.service 2>/dev/null || pkill -x fcitx5 2>/dev/null || true
    sleep 0.5

    FCITX_DIR="${HOME}/.config/fcitx5"
    FCITX_PROFILE="${FCITX_DIR}/profile"
    mkdir -p "${FCITX_DIR}"

    if [ -f "${FCITX_PROFILE}" ]; then
      cp "${FCITX_PROFILE}" "${FCITX_PROFILE}.bak"
      if ! grep -q "keyboard-ru_les" "${FCITX_PROFILE}"; then
        python3 -c '
path = "'"${FCITX_PROFILE}"'"
with open(path, "r") as f:
    lines = f.readlines()

out = []
max_idx = -1
for line in lines:
    if line.startswith("[Groups/0/Items/"):
        try:
            idx = int(line.split("/")[3].rstrip("]\n"))
            if idx > max_idx:
                max_idx = idx
        except ValueError:
            pass
    out.append(line)

new_idx = max_idx + 1
insert_block = [
    f"[Groups/0/Items/{new_idx}]\n",
    "# Name\n",
    "Name=keyboard-ru_les\n",
    "# Layout\n",
    "Layout=\n\n",
]

inserted = False
final_out = []
for i, line in enumerate(out):
    if line.startswith("[GroupOrder]") and not inserted:
        final_out.extend(insert_block)
        inserted = True
    final_out.append(line)

if not inserted:
    final_out.extend(insert_block)

with open(path, "w") as f:
    f.writelines(final_out)
'
      fi
    else
      cat << 'EOF' > "${FCITX_PROFILE}"
[Groups/0]
# Group Name
Name=Default
# Layout
Default Layout=us
# Default Input Method
DefaultIM=keyboard-us

[Groups/0/Items/0]
# Name
Name=keyboard-us
# Layout
Layout=

[Groups/0/Items/1]
# Name
Name=keyboard-ru_les
# Layout
Layout=

[GroupOrder]
0=Default
EOF
    fi

    systemctl --user start omarchy-fcitx5.service 2>/dev/null || (nohup fcitx5 -d >/dev/null 2>&1 &)
    log "Restarted fcitx5 service."
  fi

  log "Reloading Hyprland..."
  hyprctl reload || true
  log "Done! Switch layouts with Super + I (or click the layout indicator on the top bar)."

elif [ "${XDG_SESSION_TYPE:-}" = "x11" ] && command -v setxkbmap >/dev/null 2>&1; then
  setxkbmap ru_les
  log "Done. Layout installed and activated."
else
  log "Done. Layout files installed."
fi
