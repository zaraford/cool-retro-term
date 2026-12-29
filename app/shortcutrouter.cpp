// SPDX-License-Identifier: GPL-3.0-or-later
#include "shortcutrouter.h"

#include <QGuiApplication>
#include <QKeySequence>

void ShortcutRouter::watch(QWindow *window)
{
    window->installEventFilter(this);
}

void ShortcutRouter::record(QWindow *window)
{
    m_recorder = window;
    if (window)
        watch(window);
}

QString ShortcutRouter::standard(const QString &name) const
{
    static const QHash<QString, QKeySequence::StandardKey> keys {
        {"StandardKey.FullScreen", QKeySequence::FullScreen},
        {"StandardKey.ZoomIn", QKeySequence::ZoomIn},
        {"StandardKey.ZoomOut", QKeySequence::ZoomOut},
        {"StandardKey.Quit", QKeySequence::Quit},
        {"StandardKey.Copy", QKeySequence::Copy},
        {"StandardKey.Paste", QKeySequence::Paste}
    };
    if (!keys.contains(name))
        return canonical(name);
    return QKeySequence(keys.value(name)).toString(QKeySequence::PortableText);
}

QString ShortcutRouter::canonical(const QString &sequence) const
{
    const auto key = QKeySequence::fromString(sequence, QKeySequence::PortableText);
    if (key.count() != 1 || key[0].key() == Qt::Key_unknown)
        return {};
    return key.toString(QKeySequence::PortableText);
}

void ShortcutRouter::setBindings(const QVariantMap &bindings)
{
    m_actions.clear();
    for (auto it = bindings.cbegin(); it != bindings.cend(); ++it) {
        const auto key = canonical(it.value().toString());
        if (!key.isEmpty())
            m_actions.insert(key, it.key());
    }
}

QString ShortcutRouter::sequence(const QKeyEvent &event)
{
    int key = event.key();
    auto mods = event.modifiers();
    if (key == Qt::Key_unknown || (key >= Qt::Key_Shift && key <= Qt::Key_ScrollLock)
            || key == Qt::Key_AltGr || key == Qt::Key_Super_L || key == Qt::Key_Super_R)
        return {};
    // XKB keycodes are stable across the US and Ukrainian groups. Only
    // normalize the lookup, never the event that goes to the terminal.
    if (QGuiApplication::platformName() == "xcb") {
        const auto scan = event.nativeScanCode();
        static const struct { unsigned first; QByteArray keys; } rows[] = {
            {10, "1234567890-="}, {24, "QWERTYUIOP[]"}, {38, "ASDFGHJKL;'"},
            {49, "\x60"}, {51, "\\ZXCVBNM,./"}
        };
        for (const auto &row : rows) {
            if (scan >= row.first && scan - row.first < unsigned(row.keys.size())) {
                key = row.keys.at(scan - row.first);
                break;
            }
        }
    }
    if (key == Qt::Key_Backtab)
        key = Qt::Key_Tab;
    // Qt spells the shifted equals key "+" in StandardKey.ZoomIn.
    if ((key == Qt::Key_Equal || key == Qt::Key_Plus) && mods.testFlag(Qt::ShiftModifier)) {
        key = Qt::Key_Plus;
        mods &= ~Qt::ShiftModifier;
    }
    return QKeySequence(QKeyCombination(mods, Qt::Key(key))).toString(QKeySequence::PortableText);
}

bool ShortcutRouter::eventFilter(QObject *object, QEvent *event)
{
    auto *window = qobject_cast<QWindow *>(object);
    const bool recording = window && window == m_recorder;
    if (recording && event->type() == QEvent::WindowDeactivate) {
        record(nullptr);
        emit recorded({});
        return false;
    }
    if (!window || (event->type() != QEvent::ShortcutOverride && event->type() != QEvent::KeyPress))
        return false;
    if (!recording && !window->property("terminalShortcuts").toBool())
        return false;

    const auto &press = *static_cast<QKeyEvent *>(event);
    const QString key = sequence(press);
    const QString action = m_actions.value(key);
    if (!recording && action.isEmpty())
        return false;

    event->accept();
    if (event->type() == QEvent::ShortcutOverride)
        return true;
    if (recording) {
        if (!key.isEmpty() && !press.isAutoRepeat()) {
            record(nullptr);
            emit recorded(key == "Esc" ? QString() : key);
        }
    } else {
        emit activated(window, action);
    }
    return true;
}
