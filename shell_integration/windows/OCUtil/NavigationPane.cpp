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

#include "NavigationPane.h"

#include <windows.h>

#include <shlobj.h>

namespace {

const std::wstring namespaceKeyC = L"Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\Desktop\\NameSpace";
const std::wstring hiddenIconsKeyC = L"Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\HideDesktopIcons\\NewStartPanel";
// marks an entry as ours, the 2.x client wrote it too
constexpr wchar_t applicationNameC[] = L"ApplicationName";

// The second one is for the file dialogs of 32-bit programs.
const std::wstring classKeysC[] = {L"Software\\Classes\\CLSID\\", L"Software\\Classes\\Wow6432Node\\CLSID\\"};

// HKEY_CURRENT_USER is cached for the whole process. In Windows Installer the
// thread acts for the user, and the process does not.
class CurrentUser
{
public:
    CurrentUser()
    {
        if (RegOpenCurrentUser(KEY_READ | KEY_WRITE, &_key) != ERROR_SUCCESS) {
            _key = nullptr;
        }
    }
    ~CurrentUser()
    {
        if (_key) {
            RegCloseKey(_key);
        }
    }
    CurrentUser(const CurrentUser &) = delete;
    CurrentUser &operator=(const CurrentUser &) = delete;

    explicit operator bool() const { return _key != nullptr; }

    std::wstring string(const std::wstring &key, const wchar_t *name) const
    {
        wchar_t buffer[1024];
        DWORD size = sizeof(buffer);
        if (RegGetValueW(_key, key.c_str(), name, RRF_RT_REG_SZ, nullptr, buffer, &size) != ERROR_SUCCESS) {
            return {};
        }
        return buffer;
    }

    void setString(const std::wstring &key, const wchar_t *name, const std::wstring &value, DWORD type = REG_SZ) const
    {
        RegSetKeyValueW(_key, key.c_str(), name, type, value.c_str(), static_cast<DWORD>((value.size() + 1) * sizeof(wchar_t)));
    }

    void setNumber(const std::wstring &key, const wchar_t *name, DWORD value) const
    {
        RegSetKeyValueW(_key, key.c_str(), name, REG_DWORD, &value, sizeof(value));
    }

    void removeValue(const std::wstring &key, const wchar_t *name) const { RegDeleteKeyValueW(_key, key.c_str(), name); }

    void removeTree(const std::wstring &key) const { RegDeleteTreeW(_key, key.c_str()); }

    std::vector<std::wstring> subKeys(const std::wstring &key) const
    {
        std::vector<std::wstring> out;
        HKEY handle = nullptr;
        if (RegOpenKeyExW(_key, key.c_str(), 0, KEY_READ, &handle) != ERROR_SUCCESS) {
            return out;
        }
        wchar_t name[256];
        for (DWORD i = 0;; ++i) {
            DWORD length = ARRAYSIZE(name);
            if (RegEnumKeyExW(handle, i, name, &length, nullptr, nullptr, nullptr, nullptr) != ERROR_SUCCESS) {
                break;
            }
            out.emplace_back(name, length);
        }
        RegCloseKey(handle);
        return out;
    }

private:
    HKEY _key = nullptr;
};

// An empty or broken class id would address the keys of all classes.
bool isClassId(const std::wstring &clsid)
{
    return clsid.size() == 38 && clsid.front() == L'{' && clsid.back() == L'}' && clsid.find(L'\\') == std::wstring::npos;
}

}

std::vector<std::wstring> NavigationPane::findEntries(const std::wstring &appName)
{
    std::vector<std::wstring> out;
    const CurrentUser user;
    if (!user || appName.empty()) {
        return out;
    }
    for (const auto &clsid : user.subKeys(namespaceKeyC)) {
        if (isClassId(clsid) && user.string(namespaceKeyC + L'\\' + clsid, applicationNameC) == appName) {
            out.push_back(clsid);
        }
    }
    return out;
}

bool NavigationPane::saveEntry(const std::wstring &appName, const Entry &entry)
{
    const CurrentUser user;
    if (!user || !isClassId(entry.clsid)) {
        return false;
    }
    const auto namespaceKey = namespaceKeyC + L'\\' + entry.clsid;
    const auto firstClassKey = classKeysC[0] + entry.clsid;
    if (user.string(namespaceKey, applicationNameC) == appName && user.string(firstClassKey, nullptr) == entry.title
        && user.string(firstClassKey + L"\\DefaultIcon", nullptr) == entry.iconPath
        && user.string(firstClassKey + L"\\Instance\\InitPropertyBag", L"TargetFolderPath") == entry.folderPath) {
        return false;
    }

    for (const auto &classes : classKeysC) {
        const auto key = classes + entry.clsid;
        user.setString(key, nullptr, entry.title);
        user.setString(key + L"\\DefaultIcon", nullptr, entry.iconPath);
        user.setNumber(key, L"System.IsPinnedToNameSpaceTree", 1);
        user.setNumber(key, L"SortOrderIndex", 0x41);
        user.setString(key + L"\\InProcServer32", nullptr, L"%systemroot%\\system32\\shell32.dll", REG_EXPAND_SZ);
        // a folder of the file system
        user.setString(key + L"\\Instance", L"CLSID", L"{0E5AAE11-A475-4c5b-AB00-C66DE400274E}");
        user.setNumber(key + L"\\Instance\\InitPropertyBag", L"Attributes", 0x11);
        user.setString(key + L"\\Instance\\InitPropertyBag", L"TargetFolderPath", entry.folderPath);
        user.setNumber(key + L"\\ShellFolder", L"FolderValueFlags", 0x28);
        user.setNumber(key + L"\\ShellFolder", L"Attributes", 0xF080004D);
    }
    // no icon on the desktop
    user.setNumber(hiddenIconsKeyC, entry.clsid.c_str(), 1);
    user.setString(namespaceKey, applicationNameC, appName);
    user.setString(namespaceKey, nullptr, entry.title);
    return true;
}

void NavigationPane::removeEntry(const std::wstring &clsid)
{
    const CurrentUser user;
    if (!user || !isClassId(clsid)) {
        return;
    }
    for (const auto &classes : classKeysC) {
        user.removeTree(classes + clsid);
    }
    user.removeValue(hiddenIconsKeyC, clsid.c_str());
    // last: without this key nobody finds the rest again
    user.removeTree(namespaceKeyC + L'\\' + clsid);
}

void NavigationPane::notifyExplorer()
{
    SHChangeNotify(SHCNE_ASSOCCHANGED, SHCNF_IDLIST, nullptr, nullptr);
}
