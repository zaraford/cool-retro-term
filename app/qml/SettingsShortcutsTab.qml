// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: editor
    spacing: 8
    property string recording: ""
    property var pending: null
    readonly property var shortcuts: appRoot.shortcuts

    function capture(id) {
        recording = id
        shortcutRouter.record(settings_window)
    }
    function cancel() {
        recording = ""
        shortcutRouter.record(null)
    }
    onVisibleChanged: if (!visible) cancel()

    function propose(id, key, pfAction) {
        cancel()
        if (!pfAction && key === shortcuts.bindings[id])
            return
        const conflict = shortcuts.owner(key, id)
        const warnings = []
        if (conflict)
            warnings.push(qsTr("%1 is assigned to %2. Reassigning it will clear that shortcut.").arg(key).arg(conflict.label))
        if (key === "Ctrl+C" && id === "copy")
            warnings.push(qsTr("Ctrl+C will copy and clear selected text. With no selection it will interrupt the foreground command as usual."))
        else if (key === "Ctrl+V")
            warnings.push(qsTr("Terminal programs will no longer receive Ctrl+V. This includes Vim’s visual block mode and the shell’s quoted insert."))
        else if (/^Ctrl\+([A-Z@[\]\\^_?]|Space|Backspace)$/.test(key))
            warnings.push(qsTr("Terminal programs will no longer receive %1. This can override shell editing, interrupt, EOF or suspend.").arg(key))
        if ((!key && id === "settings") || (conflict && conflict.id === "settings"))
            warnings.push(qsTr("You can still open Settings with Shift+right-click in nostalgic mode or from the context menu."))
        if (key.length === 1 && !pfAction)
            warnings.push(qsTr("Typing %1 will run this action, so you won’t be able to type that character normally.").arg(key))
        if (warnings.length === 0) {
            shortcuts.apply(id, key, pfAction)
            return
        }
        pending = {id, key, pfAction}
        confirmText.text = warnings.join("\n\n")
        confirm.open()
    }

    Connections {
        target: shortcutRouter
        function onRecorded(sequence) {
            if (sequence && editor.recording)
                editor.propose(editor.recording, sequence)
            else
                editor.cancel()
        }
    }

    Dialog {
        id: confirm
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(420, parent.width - 32)
        title: editor.pending ? qsTr("Change shortcut?") : qsTr("Reset all shortcuts?")
        modal: true
        standardButtons: Dialog.Ok | Dialog.Cancel
        contentItem: Label {
            id: confirmText
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
        }
        onAccepted: {
            const change = editor.pending
            if (change)
                editor.shortcuts.apply(change.id, change.key, change.pfAction)
            else
                editor.shortcuts.resetAll()
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: editor.recording ? qsTr("Press a key combination. Esc cancels.")
                                   : qsTr("Click a shortcut to change it. Enable PF/PA actions in Retro.")
        }
        Button {
            text: qsTr("Reset all")
            onClicked: {
                editor.cancel()
                editor.pending = null
                confirmText.text = qsTr("Restore default shortcuts and clear custom bindings? Retro macros will be kept.")
                confirm.open()
            }
        }
    }

    TextField {
        id: search
        Layout.fillWidth: true
        placeholderText: qsTr("Filter actions")
        onActiveFocusChanged: if (activeFocus) editor.cancel()
    }

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        spacing: 4
        ScrollBar.vertical: ScrollBar {}
        model: editor.shortcuts.actions.filter(item => item.label.toLowerCase().includes(search.text.toLowerCase()))
        delegate: RowLayout {
            required property var modelData
            width: list.width - 16
            enabled: modelData.enabled
            Label {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: modelData.label
                textFormat: Text.PlainText
            }
            Button {
                Layout.preferredWidth: 170
                text: editor.recording === modelData.id ? qsTr("Press keys…")
                    : (editor.shortcuts.bindings[modelData.id] || qsTr("Unassigned"))
                Accessible.name: modelData.label + " " + text
                onClicked: editor.capture(modelData.id)
            }
            Button {
                text: qsTr("Clear")
                Accessible.name: qsTr("Clear %1").arg(modelData.label)
                enabled: !!editor.shortcuts.bindings[modelData.id]
                onClicked: editor.propose(modelData.id, "")
            }
            Button {
                text: qsTr("Reset")
                Accessible.name: qsTr("Reset %1").arg(modelData.label)
                enabled: editor.shortcuts.bindings[modelData.id] !== modelData.fallback
                onClicked: editor.propose(modelData.id, modelData.fallback)
            }
        }
    }
}
