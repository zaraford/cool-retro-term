// SPDX-License-Identifier: GPL-3.0-or-later
#include "windowplacement.h"

#include <QGuiApplication>
#include <QScreen>
#include <QSettings>

WindowPlacement::WindowPlacement(QObject *parent) : QObject(parent)
{
    // Window managers can send the maximize resize before the state change.
    m_settled.setSingleShot(true);
    m_settled.setInterval(120);
    connect(&m_settled, &QTimer::timeout, this, &WindowPlacement::remember);
}

void WindowPlacement::remember()
{
    if (!m_window || !m_window->isVisible())
        return;
    switch (m_window->windowState()) {
    case Qt::WindowNoState:
        m_normal = QRect(m_window->framePosition(), m_window->size());
        m_maximized = false;
        break;
    case Qt::WindowMaximized:
        m_maximized = true;
        break;
    default:
        break; // Minimize and fullscreen are temporary.
    }
}

void WindowPlacement::show(QWindow *window, WindowPlacement *previous)
{
    restore(window, previous, nullptr);
}

void WindowPlacement::showSettings(QWindow *window, QWindow *owner)
{
    if (!m_window) {
        m_group = QStringLiteral("SettingsWindow");
        connect(qApp, &QCoreApplication::aboutToQuit, this, [this] {
            if (m_window && m_window->isVisible())
                save();
        });
    }
    if (window->isVisible() && window->windowState() != Qt::WindowMinimized)
        return;
    if (QGuiApplication::platformName().startsWith("wayland"))
        window->setTransientParent(owner);
    restore(window, nullptr, owner);
}

void WindowPlacement::restore(QWindow *window, WindowPlacement *previous, QWindow *owner)
{
    if (!m_window) {
        m_window = window;
        auto changed = [this] { m_settled.start(); };
        connect(window, &QWindow::xChanged, this, changed);
        connect(window, &QWindow::yChanged, this, changed);
        connect(window, &QWindow::widthChanged, this, changed);
        connect(window, &QWindow::heightChanged, this, changed);
        connect(window, &QWindow::windowStateChanged, this, changed);
    }
    QSettings settings;
    settings.beginGroup(m_group);
    if (previous) {
        previous->remember();
        m_normal = previous->m_normal.translated(32, 32);
        m_maximized = previous->m_maximized;
    } else if (!QCoreApplication::arguments().contains("--default-settings")) {
        m_normal = settings.value("normal").toRect();
        m_maximized = settings.value("maximized", false).toBool();
    }

    QScreen *screen = m_normal.isValid() ? QGuiApplication::screenAt(m_normal.center()) : nullptr;
    const bool center = !screen;
    if (!screen)
        screen = owner ? owner->screen() : QGuiApplication::primaryScreen();
    const QRect area = screen->availableGeometry();
    const QSize size = m_normal.isValid() ? m_normal.size() : window->size();
    m_normal.setSize(size.expandedTo(window->minimumSize()).boundedTo(area.size()));
    if (center)
        m_normal.moveCenter(owner ? owner->frameGeometry().center() : area.center());
    m_normal.moveLeft(qBound(area.left(), m_normal.left(), area.right() - m_normal.width() + 1));
    m_normal.moveTop(qBound(area.top(), m_normal.top(), area.bottom() - m_normal.height() + 1));

    window->resize(m_normal.size());
    if (!QGuiApplication::platformName().startsWith("wayland"))
        window->setFramePosition(m_normal.topLeft());

    if (m_maximized)
        window->showMaximized();
    else
        window->showNormal();
}

void WindowPlacement::save()
{
    remember();
    QSettings settings;
    settings.beginGroup(m_group);
    settings.setValue("normal", m_normal);
    settings.setValue("maximized", m_maximized);
}

void WindowPlacement::toggleFullscreen()
{
    if (m_window->windowState() != Qt::WindowFullScreen) {
        remember();
        m_window->showFullScreen();
    } else if (m_maximized) {
        m_window->showMaximized();
    } else {
        m_window->showNormal();
    }
}
