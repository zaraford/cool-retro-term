/*******************************************************************************
* Copyright (c) 2013-2021 "Filippo Scognamiglio"
* https://github.com/Swordfish90/cool-retro-term
*
* This file is part of cool-retro-term.
*
* cool-retro-term is free software: you can redistribute it and/or modify
* it under the terms of the GNU General Public License as published by
* the Free Software Foundation, either version 3 of the License, or
* (at your option) any later version.
*
* This program is distributed in the hope that it will be useful,
* but WITHOUT ANY WARRANTY; without even the implied warranty of
* MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
* GNU General Public License for more details.
*
* You should have received a copy of the GNU General Public License
* along with this program.  If not, see <http://www.gnu.org/licenses/>.
*******************************************************************************/
import QtQuick
import QtQuick.Window
import QtQuick.Controls
import CoolRetroTerm 1.0

import "menus"
import "logic/pfkeys.js" as PfKeys

ApplicationWindow {
    id: terminalWindow

    width: 1024
    height: 768

    property WindowPlacement placement: WindowPlacement {}

    minimumWidth: 320
    minimumHeight: 240

    visible: false

    readonly property bool fullscreen: visibility === Window.FullScreen

    menuBar: WindowMenu { }

    /**
     * Optional IBM style audio for the whole window.  Kept here rather than
     * per terminal so that one window has exactly one sound, whichever tab is
     * showing and whether the press came from the terminal or a PF key.
     */
    property SoundManager soundManager: SoundManager {
        active: appSettings.audioEnabled
        clickEnabled: appSettings.keyClick
        bellEnabled: appSettings.bell
        clickVolume: appSettings.keyClickVolume
        bellVolume: appSettings.bellVolume
    }

    property real normalizedWindowScale: 1024 / ((0.5 * width + 0.5 * height))

    color: "#00000000"

    title: terminalTabs.currentTitle

    // Start window cycling from the last active terminal.
    onActiveChanged: {
        if (active)
            appRoot.activeWindow = terminalWindow
    }

    readonly property bool terminalShortcuts: true
    Component.onCompleted: shortcutRouter.watch(terminalWindow)

    function seq(name) {
        return appRoot.shortcuts.bindings[name] || ""
    }

    Connections {
        target: shortcutRouter
        function onActivated(window, action) {
            if (window !== terminalWindow)
                return
            if (action.startsWith("pf"))
                terminalWindow.dispatchPfAction(Number(action.slice(2)))
            else if (action.startsWith("tab")) {
                const tab = Number(action.slice(3)) - 1
                if (tab >= 0 && tab < terminalTabs.count)
                    terminalTabs.currentIndex = tab
            } else if (action.startsWith("profile/")) {
                const i = appSettings.getProfileIndexByName(action.slice(8))
                if (i >= 0)
                    appSettings.loadProfile(i)
            } else if (action === "copy" && seq("copy") === "Ctrl+C") {
                terminalWindow.terminalCommand("conditionalCopy")
            } else {
                terminalWindow.dispatchAppAction(action)
            }
        }
    }

    signal terminalCommand(string command)

    Action {
        id: fullscreenAction
        text: qsTr("Fullscreen")
        // F11 (Windows/Linux) or Cmd+Ctrl+F (macOS): the native binding on
        // every platform, so it works whether or not a menu bar is showing.
        shortcut: seq("fullscreen")
        onTriggered: placement.toggleFullscreen()
        checkable: true
        checked: fullscreen
    }
    Action {
        id: newWindowAction
        text: qsTr("New Window")
        shortcut: seq("newWindow")
        onTriggered: appRoot.createWindow()
    }
    Action {
        id: nextWindowAction
        text: qsTr("Next Window")
        shortcut: seq("nextWindow")
        onTriggered: appRoot.nextWindow()
    }
    Action {
        id: previousWindowAction
        text: qsTr("Previous Window")
        shortcut: seq("prevWindow")
        onTriggered: appRoot.previousWindow()
    }
    Action {
        id: closeWindowAction
        text: qsTr("Close Window")
        shortcut: seq("closeWindow")
        onTriggered: terminalWindow.close()
    }
    Action {
        id: quitAction
        text: qsTr("Quit")
        shortcut: seq("quit")
        onTriggered: {
            placement.save()
            appSettings.close()
        }
    }
    Action {
        id: showsettingsAction
        text: qsTr("Settings")
        shortcut: seq("settings")
        onTriggered: {
            settingsWindow.show()
            settingsWindow.requestActivate()
            settingsWindow.raise()
        }
    }
    Action {
        id: copyAction
        text: qsTr("Copy")
        shortcut: seq("copy")
    }
    Action {
        id: pasteAction
        text: qsTr("Paste")
        shortcut: seq("paste")
    }
    Action {
        id: zoomIn
        text: qsTr("Zoom In")
        shortcut: seq("zoomIn")
        onTriggered: appSettings.incrementScaling()
    }
    Action {
        id: zoomOut
        text: qsTr("Zoom Out")
        shortcut: seq("zoomOut")
        onTriggered: appSettings.decrementScaling()
    }
    Action {
        id: showAboutAction
        shortcut: seq("about")
        text: qsTr("About")
        onTriggered: {
            aboutDialog.show()
            aboutDialog.requestActivate()
            aboutDialog.raise()
        }
    }
    Action {
        id: newTabAction
        text: qsTr("New Tab")
        shortcut: seq("newTab")
        onTriggered: terminalTabs.addTab()
    }
    Action {
        id: closeTabAction
        text: qsTr("Close Tab")
        shortcut: seq("closeTab")
        onTriggered: terminalTabs.closeTab(terminalTabs.currentIndex)
    }
    /** Execute the function bound to PF/PA slot `index`. */
    function dispatchPfAction(index) {
        // The Shortcut consumed the keystroke, so the terminal never saw it:
        // click here to keep the tactile feedback consistent.
        if (soundManager)
            soundManager.keyClick()

        var assignments = appSettings.pfAssignments
        if (index < 0 || index >= assignments.length)
            return

        var assignment = assignments[index]
        var action = PfKeys.actionById(assignment.action)
        if (!action)
            return

        if (action.kind === "term") {
            // Attention (Ctrl+C), Erase Input (Ctrl+U) and user macros all
            // travel the same way: straight into the active terminal.
            var text = action.id === "sendText"
                    ? PfKeys.macroText(assignment.payload) : action.payload
            terminalTabs.sendTextToCurrent(text)
            return
        }

        dispatchAppAction(action.id)
    }

    /** Map an action id onto the QAction that implements it. */
    function dispatchAppAction(id) {
        switch (id) {
        case "newWindow":   newWindowAction.trigger(); break
        case "nextWindow":  appRoot.nextWindow(); break
        case "prevWindow":  appRoot.previousWindow(); break
        case "closeWindow": closeWindowAction.trigger(); break
        case "newTab":      newTabAction.trigger(); break
        case "closeTab":    closeTabAction.trigger(); break
        case "fullscreen":  fullscreenAction.trigger(); break
        case "settings":    showsettingsAction.trigger(); break
        case "copy":        copyAction.trigger(); break
        case "paste":       pasteAction.trigger(); break
        case "zoomIn":      zoomIn.trigger(); break
        case "zoomOut":     zoomOut.trigger(); break
        case "about":       showAboutAction.trigger(); break
        case "quit":        quitAction.trigger(); break
        default: terminalCommand(id); break
        }
    }

    TerminalTabs {
        id: terminalTabs
        width: parent.width
        height: (parent.height + Math.abs(y))
    }
    Loader {
        anchors.centerIn: parent
        active: appSettings.chrome.sizeOverlay
        sourceComponent: SizeOverlay {
            z: 3
            terminalSize: terminalTabs.terminalSize
        }
    }
    onClosing: {
        appRoot.closeWindow(terminalWindow)
    }
}
