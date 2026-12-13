import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Ui

// Bar widget: lights up while track mode is on. A click opens a panel with
// the switch and the conveniences track mode turns off.
Panel {
  id: root
  moduleName: "alexzeitler.track-mode"
  ipcTarget: "alexzeitler.track-mode"

  // The service of this plugin. Without it, the switch falls back to IPC.
  readonly property var service: root.bar && root.bar.shell && typeof root.bar.shell.serviceFor === "function"
    ? root.bar.shell.serviceFor(root.moduleName) : null

  readonly property bool active: root.service ? root.service.active : false
  readonly property var features: root.service ? root.service.features : []

  // nf-fa-flag_checkered, as an escape: a literal private-use character does
  // not survive every editor and pipe it passes through.
  readonly property string barIcon: ""

  readonly property color fg: root.bar ? root.bar.foreground : Color.foreground
  readonly property color muted: Qt.darker(fg, 1.45)
  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family

  function toggle() {
    if (root.service) root.service.toggle()
    else Quickshell.execDetached(["omarchy-shell", "track-mode", "toggle"])
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.barIcon
    active: root.active
    tooltipText: root.active ? "Track mode on" : "Track mode off"
    onPressed: function(which) {
      if (root.opened) root.close()
      else root.open()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    contentWidth: panel.fittedContentWidth(Style.space(320))
    contentHeight: panel.fittedContentHeight(contentColumn.implicitHeight)

    PanelKeyCatcher {
      anchors.fill: parent
      onCloseRequested: root.close()

      ColumnLayout {
        id: contentColumn
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(10)

        // Toggle is stateless about its value: it reports the click, and the
        // service flips track mode.
        Toggle {
          Layout.fillWidth: true
          label: "Track mode"
          description: "SUPER + ALT + T"
          checked: root.active
          foreground: root.fg
          fontFamily: root.fontFamily
          onClicked: root.toggle()
        }

        Text {
          textFormat: Text.PlainText
          text: root.active ? "Turned off" : "Turned off by track mode"
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          Layout.fillWidth: true
          Layout.topMargin: Style.space(4)
        }

        Repeater {
          model: root.features

          RowLayout {
            required property var modelData
            Layout.fillWidth: true
            spacing: Style.space(10)

            Text {
              textFormat: Text.PlainText
              text: modelData.label
              color: root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
              Layout.fillWidth: true
            }
            Text {
              textFormat: Text.PlainText
              visible: !!modelData.key
              text: modelData.key || ""
              color: root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            Text {
              textFormat: Text.PlainText
              text: root.active ? "off" : "on"
              color: root.active ? root.fg : root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: root.active
            }
          }
        }
      }
    }
  }
}
