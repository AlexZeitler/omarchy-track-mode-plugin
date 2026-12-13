import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

// Track mode: turns off the Omarchy conveniences in one go. Toggled over IPC:
//   omarchy-shell track-mode toggle
// The plugin binds SUPER + ALT + T for this itself, see "Key binding" below.
// Whether track mode is on survives a restart: it is kept in a state file and
// applied again when the shell starts.
Item {
  id: root

  property var shell: null

  readonly property string home: Quickshell.env("HOME")
  readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (home + "/.local/state")
  readonly property string statePath: stateHome + "/omarchy/track-mode.json"

  // The conveniences track mode turns off, in the order the panel lists them.
  readonly property var features: [
    { id: "dock", label: "Dock" },
    { id: "floating-layout", label: "Floating layout" },
    { id: "scrolling-layout", label: "Scrolling layout" },
    { id: "floating-windows", label: "Floating windows", key: "SUPER + T" }
  ]

  property bool active: false
  // False until the state file has been read, so nothing is written over it
  // before its content is known.
  property bool stateLoaded: false
  // The dock's visibility before track mode turned it off, restored when
  // track mode ends. Empty while track mode is off.
  property string savedDockVisibility: ""

  function enable() {
    if (active) return
    active = true
    saveState()
    dockOffProc.running = true
    removeKeys()
    // Runs only on turning track mode on, not at every shell start: a
    // workspace the user set to floating while track mode was on stays.
    Quickshell.execDetached(["bash", tileScript])
  }

  // tile.sh next to this file. Run through bash, so the script works without
  // its executable bit.
  readonly property string tileScript: decodeURIComponent(String(Qt.resolvedUrl("tile.sh")).replace(/^file:\/\//, ""))

  function disable() {
    if (!active) return
    active = false
    var visibility = savedDockVisibility
    savedDockVisibility = ""
    saveState()
    if (visibility) Quickshell.execDetached(["omarchy", "dock", "visibility", visibility])
    // A reload brings back every key from the Hyprland config, the ones
    // track mode removed among them.
    Quickshell.execDetached(["omarchy-restart-hyprctl"])
  }

  function toggle() {
    if (active) disable()
    else enable()
  }

  // ------------------------------------------------------------ Dock

  // Notes the dock's visibility, then turns the dock off. The visibility is
  // printed before the dock changes, so it is the user's own setting.
  Process {
    id: dockOffProc
    command: ["bash", "-c", 'v=$(omarchy dock visibility) || exit 1; echo "$v"; omarchy dock visibility off >/dev/null']
    stdout: StdioCollector {
      onStreamFinished: {
        var visibility = String(text || "").trim()
        if (!/^(always|first-app|hidden|off)$/.test(visibility)) {
          console.warn("track-mode: cannot read the dock's visibility, it stays off when track mode ends")
          return
        }
        // Track mode ended while the dock was being turned off.
        if (!root.active) {
          Quickshell.execDetached(["omarchy", "dock", "visibility", visibility])
          return
        }
        root.savedDockVisibility = visibility
        root.saveState()
      }
    }
  }

  // ------------------------------------------------------------ Keys

  // The Omarchy keys track mode removes. A key goes only while it carries
  // Omarchy's own binding, recognized by the description Omarchy gives it,
  // so a binding of the user's own on the same key stays.
  readonly property var removedKeys: [
    { key: "SUPER + L", modmask: 64, name: "l", description: "Cycle workspace layout" },
    { key: "SUPER + ALT + L", modmask: 72, name: "l", description: "Cycle workspace layout back" },
    { key: "XF86Display", modmask: 0, name: "xf86display", description: "Cycle workspace layout" },
    { key: "SUPER + T", modmask: 64, name: "t", description: "Toggle window floating/tiling" }
  ]

  function removeKeys() {
    if (!removeKeysProc.running) removeKeysProc.running = true
  }

  Process {
    id: removeKeysProc
    command: ["hyprctl", "binds", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (!root.active) return
        var binds = []
        try { binds = JSON.parse(String(text || "[]")) } catch (e) { return }
        var body = ""
        for (var i = 0; i < root.removedKeys.length; i++) {
          var k = root.removedKeys[i]
          for (var j = 0; j < binds.length; j++) {
            var b = binds[j]
            if (b.submap === "" && b.modmask === k.modmask && String(b.key || "").toLowerCase() === k.name) {
              if (b.description === k.description) body += 'hl.unbind("' + k.key + '") '
              else console.log("track-mode: " + k.key + " has a binding of its own, leaving it")
              break
            }
          }
        }
        if (body) root.luaRun(body)
      }
    }
  }

  // ------------------------------------------------------------ State

  FileView {
    id: stateFile
    path: root.statePath
    // The directory may not exist yet on a fresh system.
    atomicWrites: true
    printErrors: false
    onLoaded: root.readState()
    onLoadFailed: function(error) { root.stateLoaded = true }
  }

  function readState() {
    var data = {}
    try {
      data = JSON.parse(String(stateFile.text() || "{}"))
    } catch (e) {
      console.warn("track-mode: cannot read " + statePath + ", starting with track mode off")
    }
    active = data.active === true
    var visibility = String(data.dockVisibility || "")
    savedDockVisibility = active && /^(always|first-app|hidden|off)$/.test(visibility) ? visibility : ""
    stateLoaded = true
    // Hyprland starts with every key of its config. Track mode left on before
    // the restart removes its keys again.
    if (active) removeKeys()
  }

  function saveState() {
    if (!stateLoaded) return
    var data = { active: active }
    if (savedDockVisibility) data.dockVisibility = savedDockVisibility
    stateFile.setText(JSON.stringify(data, null, 2) + "\n")
  }

  IpcHandler {
    target: "track-mode"

    function toggle(): void { root.toggle() }
    function on(): void { root.enable() }
    function off(): void { root.disable() }
    function status(): string { return root.active ? "on" : "off" }
  }

  // ------------------------------------------------------------ Key binding
  //
  // The manifest has no field for key bindings, so the plugin binds its key in
  // Hyprland at runtime. A key that already has a binding is left alone, so a
  // binding of the user's own always wins. Runtime bindings are gone after a
  // Hyprland reload, so the plugin binds again after each one.

  readonly property string toggleKey: "SUPER + ALT + T"
  // SUPER is 64, ALT is 8 in the modmask `hyprctl binds -j` reports.
  readonly property int toggleModmask: 72
  readonly property string toggleKeyName: "t"
  property bool keyBound: false

  // hyprctl dispatch and Hyprland.dispatch evaluate `return hl.dispatch(<expr>)`,
  // so anything that is not a single dispatcher runs inside a function that
  // ends with a no-op dispatcher.
  function luaRun(body) {
    Hyprland.dispatch("(function() " + body + " return hl.dsp.no_op() end)()")
  }

  function bindKey() {
    if (keyBound || bindsProc.running) return
    bindsProc.running = true
  }

  // Lists the bindings Hyprland has, then binds the key if it is free.
  Process {
    id: bindsProc
    command: ["hyprctl", "binds", "-j"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (root.keyBound) return
        var binds = []
        try { binds = JSON.parse(String(text || "[]")) } catch (e) { return }
        for (var i = 0; i < binds.length; i++) {
          var b = binds[i]
          if (b.submap === "" && b.modmask === root.toggleModmask && String(b.key || "").toLowerCase() === root.toggleKeyName) {
            console.log("track-mode: " + root.toggleKey + " is taken, not binding it")
            return
          }
        }
        root.luaRun('hl.bind("' + root.toggleKey + '", hl.dsp.exec_cmd("omarchy-shell track-mode toggle"), ' +
          '{ description = "Toggle track mode" }) ')
        root.keyBound = true
      }
    }
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name !== "configreloaded") return
      // The reload dropped the runtime binding and brought back the keys
      // track mode removed.
      root.keyBound = false
      root.bindKey()
      if (root.active) root.removeKeys()
    }
  }

  Component.onCompleted: bindKey()

  // A shell restart must not leave a key bound to a service that is gone.
  Component.onDestruction: {
    if (keyBound) luaRun('hl.unbind("' + toggleKey + '") ')
  }
}
