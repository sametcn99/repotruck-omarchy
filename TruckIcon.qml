import QtQuick
import QtQuick.Effects

Item {
  id: icon

  required property color tint

  Image {
    anchors.fill: parent
    source: Qt.resolvedUrl("assets/repotruck.svg")
    sourceSize.width: Math.ceil(icon.width * Screen.devicePixelRatio)
    sourceSize.height: Math.ceil(icon.height * Screen.devicePixelRatio)
    fillMode: Image.PreserveAspectFit
    layer.enabled: true
    layer.effect: MultiEffect {
      colorization: 1
      colorizationColor: icon.tint
    }
  }
}
