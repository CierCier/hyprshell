import QtQuick

// No pure black, white or full-strength blue: every colour has some of the sky in it.
// Text stays at 4.5:1 or better on the glass, so check before going paler.
// One tone of the theme. Day is the login screen's frosted paper; night is the cier.dev sky.
QtObject {
    property bool night: false
    property bool solid: false      // for walls too busy to read glass over

    readonly property color ink: night ? "#d6dbe8" : "#2b3450"
    readonly property color sub: night ? "#a0a9bd" : "#465069"
    readonly property color faint: night ? "#8993a9" : "#566079"
    readonly property color ghost: night ? "#3a4763" : "#a9bac4"
    readonly property color line: night ? Qt.rgba(0.80, 0.85, 1, 0.16) : Qt.rgba(0.08, 0.12, 0.31, 0.16)
    readonly property color blue: night ? "#a9bfe8" : "#394f9c"
    readonly property color overBlue: night ? "#141a2a" : "#f4f6fb"
    readonly property color alert: night ? "#e6c8a8" : "#994545"
    readonly property color wash: night ? Qt.rgba(0.04, 0.055, 0.10, solid ? 0.96 : 0.78) : Qt.rgba(0.965, 0.973, 0.988, solid ? 0.98 : 0.87)
    readonly property color edge: night ? Qt.rgba(0.80, 0.85, 1, 0.16) : Qt.rgba(1, 1, 1, 0.6)
    readonly property color field: night ? Qt.rgba(0.80, 0.85, 1, 0.07) : Qt.rgba(1, 1, 1, 0.62)
    readonly property color hover: night ? Qt.rgba(0.62, 0.75, 1, 0.14) : Qt.rgba(0.25, 0.34, 0.65, 0.10)
}
