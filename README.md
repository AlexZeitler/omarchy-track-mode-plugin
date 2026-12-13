# Omarchy Track Mode Plugin

A track mode for Omarchy. Like the track mode of a sports car, it strips out
the comforts you do not need on the track. One key press turns off the dock,
the floating and scrolling layouts, and floating windows. The next press
brings the dock and the keys back.

The selection is fixed. Track mode is an omakase: it turns off what its author
never uses, as one package.

![The track mode panel with track mode on, listing what it turns off](assets/panel.png)

## Glossary

Service plugin
: The part of the plugin that runs track mode. It lives inside the Omarchy
  shell, the one Quickshell process that also draws the bar and the dock.

Bar widget
: The icon the plugin places in the bar. It opens a panel with the switch.

Tiling
: Omarchy's default layout, Hyprland's `dwindle`. Windows share the screen
  without overlapping.

## What it does

When track mode turns on, it:

- turns the dock off. The dock no longer comes out at the screen edge.
- removes `SUPER + L`, `SUPER + ALT + L` and `XF86Display`, the keys that
  cycle a workspace through the tiling, floating and scrolling layouts.
- removes `SUPER + T`, the key that makes a single window float.
- puts every workspace with a floating or scrolling layout back on tiling.
  If the default layout for new workspaces is floating or scrolling, it
  becomes tiling as well.
- tiles every floating window.

When track mode turns off, it:

- sets the dock back to the visibility it had before, such as `hidden`.
- brings back the removed keys.

Workspaces and windows stay tiled. Track mode does not bring back a layout
or a floating window from before.

Track mode stays on across restarts of the shell and of the computer.

## Install

```bash
omarchy plugin add https://github.com/AlexZeitler/omarchy-track-mode-plugin.git --enable
omarchy restart shell
```

## Key binding

The plugin binds `SUPER + ALT + T` itself, as soon as the shell starts.
`SUPER + ALT + T` is free in a stock Omarchy.

If the key already has a binding, the plugin leaves it alone and binds
nothing. Your own binding always wins. The shell journal then says
`track-mode: SUPER + ALT + T is taken, not binding it`.

### A second key

The plugin always binds `SUPER + ALT + T` when it is free. For another key
in addition, add a line like this to `~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + SHIFT + ALT + T", "Toggle track mode", "omarchy-shell track-mode toggle")
```

## Panel

Click the checkered flag in the bar. It lights up while track mode is on.
The panel has the switch for track mode and lists what track mode turns
off.

## Control

```bash
omarchy-shell track-mode toggle
omarchy-shell track-mode on
omarchy-shell track-mode off
omarchy-shell track-mode status
```

## Limits

- Track mode touches only what Omarchy itself provides. Layouts that other
  plugins add stay as they are.
- A key is removed only while it carries Omarchy's own binding. The plugin
  recognizes it by the description Omarchy gives it, such as
  `Cycle workspace layout`. A binding of your own with the same description
  is removed as well.
- Turning track mode off reloads the Hyprland config. That is how the
  removed keys come back.
- If you change the dock's visibility while track mode is on, turning track
  mode off sets the dock back to the visibility from before track mode.
- With a hidden dock, the dock shows for a moment when track mode turns off.
  This comes from Omarchy's dock, see
  [omacom/omarchy#23066](https://github.com/omacom/omarchy/issues/23066).

## Remove

Turn track mode off first. Otherwise the dock stays off, and the keys stay
removed until the next login. Afterwards, a command such as
`omarchy dock visibility hidden` brings the dock back by hand.

```bash
omarchy-shell track-mode off
omarchy plugin remove alexzeitler.track-mode
```

The plugin keeps its state in `~/.local/state/omarchy/track-mode.json`.
Delete that file as well.
