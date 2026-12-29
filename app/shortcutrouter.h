// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QKeyEvent>
#include <QPointer>
#include <QWindow>

class ShortcutRouter : public QObject
{
    Q_OBJECT
public:
    using QObject::QObject;
    Q_INVOKABLE void watch(QWindow *window);
    Q_INVOKABLE void setBindings(const QVariantMap &bindings);
    Q_INVOKABLE void record(QWindow *window);
    Q_INVOKABLE QString standard(const QString &name) const;
    Q_INVOKABLE QString canonical(const QString &sequence) const;
    static QString sequence(const QKeyEvent &event);

signals:
    void activated(QWindow *window, const QString &action);
    void recorded(const QString &sequence);

protected:
    bool eventFilter(QObject *object, QEvent *event) override;

private:
    QPointer<QWindow> m_recorder;
    QHash<QString, QString> m_actions;
};
