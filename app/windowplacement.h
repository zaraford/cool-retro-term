// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QPointer>
#include <QTimer>
#include <QWindow>

// Each window owns its last normal geometry. Only the last window to close
// (or the active one on Quit) chooses the next session's starting point.
class WindowPlacement : public QObject
{
    Q_OBJECT
public:
    explicit WindowPlacement(QObject *parent = nullptr);
    Q_INVOKABLE void show(QWindow *window, WindowPlacement *previous);
    Q_INVOKABLE void showSettings(QWindow *window, QWindow *owner);
    Q_INVOKABLE void save();
    Q_INVOKABLE void toggleFullscreen();

private:
    void restore(QWindow *window, WindowPlacement *previous, QWindow *owner);
    void remember();
    QString m_group = QStringLiteral("Window");
    QPointer<QWindow> m_window;
    QTimer m_settled;
    QRect m_normal;
    bool m_maximized = false;
};
