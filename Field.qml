import QtQuick
import QtQuick.Controls as Controls
import qs.Commons as Commons

Controls.TextField {
  id: field

  leftPadding: Commons.Style.space(8)
  rightPadding: leftPadding
  topPadding: Commons.Style.space(5)
  bottomPadding: topPadding
  color: Commons.Color.popups.text
  placeholderTextColor: Commons.Color.popups.text
  selectionColor: Commons.Color.accent
  selectedTextColor: Commons.Color.background
  font.family: Commons.Style.font.family
  font.pixelSize: Commons.Style.font.body
  background: Rectangle {
    radius: Commons.Style.spacing.labelGap
    color: Commons.Style.normalFillFor(field.color, Commons.Color.accent)
    border.color: field.activeFocus ? Commons.Color.accent
                                   : Commons.Style.normalBorderFor(field.color, Commons.Color.accent)
    border.width: 1
  }
}
