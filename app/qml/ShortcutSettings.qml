// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import "logic/platform.js" as Platform
import "logic/pfkeys.js" as PfKeys

QtObject {
    id: shortcuts
    readonly property var actions: {
        const defaults = Platform.sequences(Qt.platform.os)
        // Preserve the original Linux close-tab shortcut. Ctrl+W belongs to ZLE.
        if (Qt.platform.os === "linux") {
            defaults.closeTab = "Ctrl+Shift+W"
            defaults.closeWindow = ""
        }
        const result = []
        function add(id, label, key, enabled = true) {
            const value = key === undefined ? defaults[id] || "" : key
            result.push({ id, label, fallback: shortcutRouter.standard(value), enabled })
        }
        add("copy", qsTr("Copy"))
        add("paste", qsTr("Paste"))
        add("settings", qsTr("Settings"))
        add("fullscreen", qsTr("Fullscreen"))
        add("zoomIn", qsTr("Zoom in"))
        add("zoomOut", qsTr("Zoom out"))
        add("newWindow", qsTr("New window"))
        add("closeWindow", qsTr("Close window"))
        add("nextWindow", qsTr("Next window"))
        add("prevWindow", qsTr("Previous window"))
        add("newTab", qsTr("New tab"))
        add("closeTab", qsTr("Close tab"))
        add("about", qsTr("About"))
        add("quit", qsTr("Quit"))
        add("deletePrevious", qsTr("Delete previous word"))
        add("deleteNext", qsTr("Delete next word"))
        add("movePrevious", qsTr("Move back one word"))
        add("moveNext", qsTr("Move forward one word"))
        add("deleteStart", qsTr("Delete to start of line"))
        add("deleteEnd", qsTr("Delete to end of line"))
        for (let i = 1; i <= 9; ++i)
            add("tab" + i, qsTr("Switch to tab %1").arg(i), (appSettings.isMacOS ? "Meta+" : "Alt+") + i)
        for (let i = 0; i < appSettings.profilesList.count; ++i) {
            const name = appSettings.profilesList.get(i).text
            add("profile/" + name, qsTr("Profile · %1").arg(name), "")
        }
        for (let i = 0; i < appSettings.pfAssignments.length; ++i) {
            const slot = appSettings.pfAssignments[i]
            const label = PfKeys.slotName(i) + " · " + PfKeys.actionById(slot.action).label
            add("pf" + i, label, PfKeys.defaultKeyFor(i), PfKeys.intercepts(slot))
        }
        return result
    }

    readonly property var bindings: {
        const result = {}
        for (const item of actions) {
            if (item.enabled)
                result[item.id] = keyFor(item)
        }
        return result
    }
    onBindingsChanged: shortcutRouter.setBindings(bindings)
    Component.onCompleted: shortcutRouter.setBindings(bindings)

    function keyFor(item) {
        if (item.id.startsWith("pf"))
            return shortcutRouter.canonical(appSettings.pfAssignments[Number(item.id.slice(2))].key)
        return appSettings.shortcutOverrides[item.id] ?? item.fallback
    }

    function owner(key, except) {
        return actions.find(item => item.id !== except && key && bindings[item.id] === key)
    }

    function apply(id, value, pfAction) {
        const edits = Object.assign({}, appSettings.shortcutOverrides)
        const conflict = owner(value, id)
        if (conflict)
            edits[conflict.id] = ""
        edits[id] = value
        appSettings.shortcutOverrides = edits
        if (pfAction)
            appSettings.patchPfAssignment(Number(id.slice(2)), { action: pfAction })
        appSettings.storeSettings()
    }

    function resetAll() {
        // Leave Retro macros intact, but release slots that would shadow defaults.
        const defaults = new Set(actions.filter(a => !a.id.startsWith("pf")).map(a => a.fallback))
        const edits = {}
        for (let i = 0; i < appSettings.pfAssignments.length; ++i) {
            const key = PfKeys.defaultKeyFor(i)
            edits["pf" + i] = defaults.has(key) && PfKeys.intercepts(appSettings.pfAssignments[i]) ? "" : key
        }
        appSettings.shortcutOverrides = edits
        appSettings.storeSettings()
    }
}
