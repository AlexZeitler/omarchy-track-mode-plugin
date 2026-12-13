#!/bin/bash

# Puts every workspace on Omarchy's tiling layout and tiles every floating
# window. Track mode runs this when it turns on. Nothing is undone when track
# mode ends: workspaces and windows stay tiled until the user changes them.

MODES_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/workspace-layouts"

# A default other than tiling goes first. Omarchy saves the layout of every
# busy workspace as its own when the default changes, so the loop below then
# finds those workspaces too.
if [[ $(omarchy-hyprland-workspace-layout-default) != "dwindle" ]]; then
  omarchy-hyprland-workspace-layout-default dwindle >/dev/null
fi

# A workspace with a layout of its own has a file named after its id. With
# tiling as the default, such a workspace goes back to following the default.
for file in "$MODES_DIR"/*.lua; do
  [[ -f $file ]] || continue
  id=$(basename "$file" .lua)
  [[ $id =~ ^[0-9]+$ ]] || continue
  mode=$(sed -n 's/.*mode = "\([a-z]*\)".*/\1/p' "$file")
  [[ $mode == "floating" || $mode == "scrolling" ]] || continue
  if hyprctl eval "o.workspace_mode({ workspace = \"$id\", mode = \"dwindle\" })" >/dev/null 2>&1; then
    rm -f "$file"
  else
    echo "track-mode: could not tile workspace $id" >&2
  fi
done

# Windows that float on a tiled workspace, such as ones made floating with
# SUPER + T, become tiled windows.
hyprctl dispatch '(function()
  for _, w in ipairs(hl.get_windows()) do
    if w.floating then hl.dispatch(hl.dsp.window.float({ action = "unset", window = w })) end
  end
  return hl.dsp.no_op()
end)()' >/dev/null

# The bar shows the focused workspace's layout, and the dock follows it.
omarchy-shell -q omarchy.workspaces refresh
omarchy-shell -q omarchy.dock refresh
