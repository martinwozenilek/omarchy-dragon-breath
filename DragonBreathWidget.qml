import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Dragon Breath: a thermometer on the bar that follows the hottest CPU core (low below 50 °C, normal, high in the warning
// colour from 80 °C, alert in the urgent colour from 90 °C).
// Click opens a card with the CPU, the fan, the power profile, the Surface EC's own platform profile
// and its board sensors. Everything is read from /sys by sampler.sh (read-only, no root); parts a
// machine doesn't have (EC sensors, fan, EC profile) are left out.
BarWidget {
  id: root
  moduleName: "dragonbreath.thermal"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  // Sampling: every 5 s for the bar, every 2 s while the card is open.
  property int barInterval: 5000
  property int cardInterval: 2000
  // Off only for previews (omarchy agent look plugin --set sampling=false --set 'sample={...}').
  property bool sampling: true

  property var sample: Model.parse("")
  readonly property real cpu: sample.cpu
  readonly property real boardMax: Model.hottest(sample.ec)
  readonly property string heat: Model.level(cpu)

  property bool popupOpen: false
  function close() { popupOpen = false }
  onPopupOpenChanged: if (popupOpen && sampling) sampler.running = true

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function degrees(v) { return isNaN(v) ? "–" : Commons.I18n.formatNumber(Math.round(v)) + " °C" }
  function powerProfileKey() {
    switch (PowerProfiles.profile) {
      case PowerProfile.PowerSaver: return "power-saver"
      case PowerProfile.Performance: return "performance"
      default: return "balanced"
    }
  }
  readonly property string fanText: isNaN(sample.fan) ? "" : sample.fan === 0
      ? strings.t("fan.off")
      : strings.t("fan.rpm").arg(Commons.I18n.formatNumber(sample.fan))

  Process {
    id: sampler
    command: ["sh", String(Qt.resolvedUrl("sampler.sh")).replace(/^file:\/\//, "")]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.sample = Model.parse(text)
    }
  }

  Timer {
    interval: root.popupOpen ? root.cardInterval : root.barInterval
    running: root.sampling
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!sampler.running) sampler.running = true
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    // Material Design thermometers (Nerd Font): low, normal, high, alert, chosen by Model.thermometer().
    text: ({ low: "\u{F10C3}", normal: "\u{F050F}", high: "\u{F10C2}", alert: "\u{F0E01}" })[Model.thermometer(root.cpu)]
    active: root.heat !== "normal"
    activeColor: root.heat === "hot" ? Commons.Color.urgent : Commons.Color.warning
    tooltipText: isNaN(root.cpu) ? strings.t("tooltip.none") : strings.t("tooltip").arg(root.degrees(root.cpu))
    onPressed: function(mouseButton) { root.popupOpen = !root.popupOpen }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    elide: Text.ElideRight
  }

  component ValueRow: Item {
    property string name: ""
    property string value: ""
    property color valueColor: Commons.Color.popups.text
    width: parent ? parent.width : 0
    implicitHeight: Math.max(nameLabel.implicitHeight, valueLabel.implicitHeight)
    Label { id: nameLabel; anchors.left: parent.left; anchors.right: valueLabel.left; anchors.rightMargin: Style.space(8); text: parent.name; opacity: 0.75 }
    Label { id: valueLabel; anchors.right: parent.right; text: parent.value; color: parent.valueColor; font.bold: true }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(300))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(8)

      Row {
        spacing: Style.space(8)
        Label {
          anchors.verticalCenter: parent.verticalCenter
          text: "\u{F0238}"  // md-fire
          font.pixelSize: Math.round(Style.font.subtitle * 1.3)
        }
        Label {
          anchors.verticalCenter: parent.verticalCenter
          text: strings.t("title")
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }
      }

      ValueRow {
        name: strings.t("cpu")
        value: root.degrees(root.cpu)
        valueColor: root.heat === "hot" ? Commons.Color.urgent : root.heat === "warm" ? Commons.Color.warning : Commons.Color.popups.text
      }
      ValueRow {
        visible: root.sample.ec.length > 0
        name: strings.t("board")
        value: root.degrees(root.boardMax)
      }
      ValueRow {
        visible: root.fanText !== ""
        name: strings.t("fan")
        value: root.fanText
      }
      ValueRow {
        name: strings.t("power")
        value: strings.t("power." + root.powerProfileKey())
      }
      ValueRow {
        visible: root.sample.ecProfile !== ""
        name: strings.t("ecprofile")
        value: root.sample.ecProfile !== "" ? strings.t("ecprofile." + root.sample.ecProfile) : ""
      }

      Item { width: 1; height: Style.space(2); visible: root.sample.ec.length > 0 }

      Label {
        visible: root.sample.ec.length > 0
        width: parent.width
        text: strings.t("sensors")
        font.pixelSize: Style.font.caption
        opacity: 0.75
      }

      Grid {
        visible: root.sample.ec.length > 0
        width: parent.width
        columns: 2
        columnSpacing: Style.space(16)
        rowSpacing: Style.space(4)

        Repeater {
          model: root.sample.ec
          ValueRow {
            width: (column.width - Style.space(16)) / 2
            name: modelData.label
            value: root.degrees(modelData.value)
          }
        }
      }
    }
  }
}
