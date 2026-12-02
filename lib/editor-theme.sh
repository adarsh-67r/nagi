# shellcheck shell=bash
# Nagi color theme for VS Code and its forks (Antigravity), installed from the stores:
# VS Code Marketplace and Open VSX both publish it as adarsh-67r.nagi-theme.

# set_color_theme <settings.json>: point workbench.colorTheme at Nagi. settings.json is JSONC
# (comments, trailing commas), so only the one line is touched; the file is never re-serialized.
set_color_theme() {
  local f=$1
  if [[ ! -s $f ]]; then
    mkdir -p "$(dirname "$f")"
    printf '{\n    "workbench.colorTheme": "Nagi"\n}\n' > "$f"
  elif grep -q '"workbench\.colorTheme"' "$f"; then
    sed -i -E 's/("workbench\.colorTheme"[[:space:]]*:[[:space:]]*)"[^"]*"/\1"Nagi"/' "$f"
  else
    # Insert as the first key after the opening brace; the trailing comma keeps the next key valid.
    sed -i '0,/{/s/{/{\n    "workbench.colorTheme": "Nagi",/' "$f"
  fi
}

# setup_editor_theme: install the theme into every editor that is present.
setup_editor_theme() {
  local cli settings
  for cli in code:Code antigravity-ide:"Antigravity IDE"; do
    command -v "${cli%%:*}" >/dev/null || continue
    "${cli%%:*}" --install-extension adarsh-67r.nagi-theme >/dev/null 2>&1 || { echo "skip: ${cli%%:*} could not install the Nagi theme"; continue; }
    # Older nagi installs side-loaded a local build under this id; drop it so Nagi isn't listed twice.
    "${cli%%:*}" --uninstall-extension nagi.nagi-theme >/dev/null 2>&1 || true
    settings=~/.config/"${cli#*:}"/User/settings.json
    set_color_theme "$settings"
  done
}
