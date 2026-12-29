TEMPLATE = app
TARGET = tst_shortcuts
QT += gui testlib
CONFIG += console testcase
CONFIG -= app_bundle
INCLUDEPATH += ../../app
SOURCES += tst_shortcuts.cpp ../../app/shortcutrouter.cpp
HEADERS += ../../app/shortcutrouter.h
