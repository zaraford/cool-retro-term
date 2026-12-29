// SPDX-License-Identifier: GPL-3.0-or-later
#include "shortcutrouter.h"
#include <QtTest>

class ShortcutTest : public QObject
{
    Q_OBJECT
private slots:
    void recordAndDispatch()
    {
        ShortcutRouter router;
        QWindow terminal, editor;
        terminal.setProperty("terminalShortcuts", true);
        router.watch(&terminal);
        QSignalSpy activated(&router, &ShortcutRouter::activated);
        QSignalSpy recorded(&router, &ShortcutRouter::recorded);
        router.record(&editor);
        QTest::keyClick(&editor, Qt::Key_C, Qt::ControlModifier);
        QCOMPARE(recorded.count(), 1);
        QCOMPARE(recorded.takeFirst()[0].toString(), "Ctrl+C");
        QVERIFY(activated.isEmpty());

        router.setBindings({{"copy", "Ctrl+C"}});
        QTest::keyClick(&editor, Qt::Key_C, Qt::ControlModifier);
        QVERIFY(activated.isEmpty());
        QTest::keyClick(&terminal, Qt::Key_C, Qt::ControlModifier);
        QCOMPARE(activated.count(), 1);
        QCOMPARE(activated.at(0)[0].value<QWindow *>(), &terminal);
        QCOMPARE(activated.takeFirst()[1].toString(), "copy");

        router.setBindings({{"copy", ""}});
        QKeyEvent press(QEvent::KeyPress, Qt::Key_C, Qt::ControlModifier, "\x03");
        QCoreApplication::sendEvent(&terminal, &press);
        QVERIFY(activated.isEmpty());
        QCOMPARE(press.text(), "\x03");
    }

    void escapeCancels()
    {
        ShortcutRouter router;
        QWindow editor;
        QSignalSpy recorded(&router, &ShortcutRouter::recorded);
        router.record(&editor);
        QTest::keyClick(&editor, Qt::Key_Escape);
        QTest::keyClick(&editor, Qt::Key_A);
        QCOMPARE(recorded.count(), 1);
        QVERIFY(recorded.takeFirst()[0].toString().isEmpty());
    }

    void ukrainianPhysicalKey()
    {
        if (QGuiApplication::platformName() != "xcb")
            QSKIP("X11 keycodes require the xcb platform");
        QKeyEvent c(QEvent::KeyPress, 0x421, Qt::ControlModifier, 54, 0, 0, QStringLiteral("с"));
        QCOMPARE(ShortcutRouter::sequence(c), "Ctrl+C");
        QCOMPARE(c.text(), QStringLiteral("с"));
        QKeyEvent v(QEvent::KeyPress, 0x41c, Qt::ControlModifier, 55, 0, 0, QStringLiteral("м"));
        QCOMPARE(ShortcutRouter::sequence(v), "Ctrl+V");
        QKeyEvent comma(QEvent::KeyPress, 0x411, Qt::ControlModifier, 59, 0, 0, QStringLiteral("б"));
        QCOMPARE(ShortcutRouter::sequence(comma), "Ctrl+,");
    }
};

QTEST_MAIN(ShortcutTest)
#include "tst_shortcuts.moc"
