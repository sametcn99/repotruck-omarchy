import qs.Ui as Ui
import qs.Commons as Commons

Ui.Button {
  focusable: enabled
  bordered: true
  foreground: Commons.Color.popups.text
  horizontalPadding: Commons.Style.space(7)
  verticalPadding: Commons.Style.space(4)
  opacity: enabled ? 1 : 0.55
}
