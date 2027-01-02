import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import Quickshell.Wayland
import qs.theme
import qs.services
import qs.components

// The login card again, for when something needs your password.
Scope {
    id: root
    PolkitAgent { id: agent }

    PanelWindow {
        id: win
        readonly property AuthFlow flow: agent.flow
        visible: agent.isActive
        screen: Ui.screen
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: Qt.rgba(0.02, 0.03, 0.08, 0.18)
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "rhine-polkit"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        onVisibleChanged: {
            if (visible) {
                Ui.close();
                field.text = "";
                field.input.forceActiveFocus();
            }
        }

        Panel {
            id: card
            focus: true
            anchors.centerIn: parent
            width: 400
            height: body.height + 56
            Keys.onEscapePressed: win.flow?.cancelAuthenticationRequest()

            Column {
                id: body
                x: 28
                y: 28
                width: parent.width - 56
                spacing: 18
                Row {
                    spacing: 16
                    width: parent.width
                    Avatar {
                        id: face
                        width: 72
                        height: 72
                    }
                    Column {
                        width: parent.width - face.width - 16
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Txt {
                            font.pixelSize: 22
                            font.weight: Font.Bold
                            font.letterSpacing: -0.6
                            text: Quickshell.env("USER")
                        }
                        Txt {
                            width: parent.width
                            color: Theme.main.sub
                            wrapMode: Text.Wrap
                            maximumLineCount: 4
                            text: win.flow?.message ?? ""
                        }
                    }
                }
                Field {
                    id: field
                    focus: true
                    width: parent.width
                    icon: "lock"
                    hint: (win.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                    secret: !(win.flow?.responseVisible ?? false)
                    enabled: win.flow?.isResponseRequired ?? false
                    onEnabledChanged: if (enabled) input.forceActiveFocus()
                    onAccepted: {
                        win.flow.submit(text);
                        text = "";
                    }
                }
                Txt {
                    width: parent.width
                    visible: text !== ""
                    wrapMode: Text.Wrap
                    color: Theme.main.alert
                    text: win.flow?.supplementaryMessage || (win.flow?.failed ? "That password did not work. Try again." : "")
                }
            }
        }
    }
}
