/*
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful, but
 * WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
 * or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License
 * for more details.
 */

#include "navigationpane_win.h"

#include "NavigationPane.h"

#include "gui/accountmanager.h"
#include "gui/accountstate.h"
#include "gui/folder.h"
#include "gui/folderman.h"
#include "libsync/account.h"
#include "libsync/configfile.h"
#include "libsync/theme.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QLoggingCategory>
#include <QTimer>
#include <QUuid>

#include <chrono>

using namespace std::chrono_literals;

Q_LOGGING_CATEGORY(lcNavigationPane, "gui.navigationpane", QtInfoMsg)

namespace {

// The class id of a folder follows from its id. It stays the same without being stored.
QString classId(const OCC::Folder *folder)
{
    static const QUuid ns(QStringLiteral("{5b0a7b0e-6a0e-4f0c-9d5e-3c1f6f2b8a47}"));
    return QUuid::createUuidV5(ns, folder->id()).toString(QUuid::WithBraces).toUpper();
}

QString title(const OCC::Folder *folder, qsizetype folderCount)
{
    const QString appName = OCC::Theme::instance()->appNameGUI();
    QString out = folder->displayName();
    if (out.isEmpty()) {
        out = appName;
        if (folderCount > 1) {
            // "C:/" has no name
            const QString name = QFileInfo(folder->cleanPath()).fileName();
            out = name.isEmpty() ? QDir::toNativeSeparators(folder->cleanPath()) : name;
        }
    }
    if (OCC::AccountManager::instance()->accounts().size() > 1) {
        out += QStringLiteral(" - ") + folder->accountState()->account()->displayNameWithHost();
    }
    return out;
}

void updateEntries(OCC::FolderMan *folderMan)
{
    // APPLICATION_NAME, like in the uninstaller and in the 2.x client
    const std::wstring appName = OCC::Theme::instance()->appNameGUI().toStdWString();
    const QString iconPath = QDir::toNativeSeparators(QCoreApplication::applicationFilePath());
    // The 2.x client had a check box for this. Respect the choice of its users.
    const bool enabled = OCC::ConfigFile::makeQSettings().value(QStringLiteral("showInExplorerNavigationPane"), true).toBool();

    bool changed = false;
    QStringList current;
    if (enabled) {
        const auto &folders = folderMan->folders();
        for (auto *folder : folders) {
            const QString clsid = classId(folder);
            if (folder->hasSetupError()) {
                // The folder may come back, for example on an external drive. Keep an entry, but make none.
                current.append(clsid);
                continue;
            }
            // Windows makes the entry itself for folders with its own virtual files.
            if (folder->vfs().mode() == OCC::Vfs::WindowsCfApi) {
                continue;
            }
            current.append(clsid);
            const NavigationPane::Entry entry{clsid.toStdWString(), title(folder, folders.size()).toStdWString(), iconPath.toStdWString(),
                QDir::toNativeSeparators(folder->cleanPath()).toStdWString()};
            if (NavigationPane::saveEntry(appName, entry)) {
                qCInfo(lcNavigationPane) << "Saved the entry" << clsid << "for" << folder->cleanPath();
                changed = true;
            }
        }
    }

    for (const auto &clsid : NavigationPane::findEntries(appName)) {
        if (!current.contains(QString::fromStdWString(clsid), Qt::CaseInsensitive)) {
            qCInfo(lcNavigationPane) << "Removing the unused entry" << QString::fromStdWString(clsid);
            NavigationPane::removeEntry(clsid);
            changed = true;
        }
    }

    if (changed) {
        NavigationPane::notifyExplorer();
    }
}

}

void OCC::startNavigationPaneUpdates(FolderMan *folderMan)
{
    // The list often changes several times in a row. The delay also covers the
    // end of the client: it unloads all folders, and the entries must stay.
    auto *timer = new QTimer(folderMan);
    timer->setSingleShot(true);
    timer->setInterval(500ms);
    QObject::connect(timer, &QTimer::timeout, folderMan, [folderMan] { updateEntries(folderMan); });
    QObject::connect(folderMan, &FolderMan::folderListChanged, timer, qOverload<>(&QTimer::start));
    timer->start();
}
