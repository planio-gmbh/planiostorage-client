/*
 * This library is free software; you can redistribute it and/or modify it under
 * the terms of the GNU Lesser General Public License as published by the Free
 * Software Foundation; either version 2.1 of the License, or (at your option)
 * any later version.
 *
 * This library is distributed in the hope that it will be useful, but WITHOUT
 * ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
 * FOR A PARTICULAR PURPOSE. See the GNU Lesser General Public License for more
 * details.
 */

#pragma once

#include <string>
#include <vector>

/**
 * Entries in the navigation pane of Explorer, one for each synced folder.
 *
 * They belong to the current user and need no extension: Explorer itself shows
 * the folder. See
 * https://learn.microsoft.com/en-us/windows/win32/shell/integrate-cloud-storage
 *
 * The client keeps the entries up to date. The uninstaller removes them, see
 * RemoveNavigationPaneEntries in OCOverlays. Both use this file, so it must not
 * depend on Qt.
 */
namespace NavigationPane {

struct Entry
{
    // with braces
    std::wstring clsid;
    std::wstring title;
    std::wstring iconPath;
    std::wstring folderPath;
};

/// The class ids of all entries which the application appName has made, in any version.
std::vector<std::wstring> findEntries(const std::wstring &appName);

/// Writes the entry. Returns false if it was there already, with the same values.
bool saveEntry(const std::wstring &appName, const Entry &entry);

void removeEntry(const std::wstring &clsid);

/// Tells Explorer to read the entries again.
void notifyExplorer();

}
