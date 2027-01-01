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

// The identity of the shell extensions of Planio Storage. The class ids must not
// be those of ownCloud: uninstalling one client would break the other.
//
// admin/win/msi/planio-storage.wxs registers the same ids and names.

// The client listens on the pipe "<prefix>-<user>".
#define SHELL_EXTENSION_PIPE_PREFIX L"PlanioStorage"

#define OVERLAY_GUID_ERROR      L"{3EAD1612-8080-48FC-832C-114DD1A098A3}"
#define OVERLAY_GUID_OK         L"{3A8F384C-92E2-4906-962B-6784BF4229AA}"
#define OVERLAY_GUID_OK_SHARED  L"{3F26185E-5374-467D-938F-8836474EC842}"
#define OVERLAY_GUID_SYNC       L"{629F439E-21E2-4714-936B-7325AB763A89}"
#define OVERLAY_GUID_WARNING    L"{2C7548D4-38DD-4DFC-AFE7-CB4B5A945796}"

// two spaces to put us ahead of the competition :/
#define OVERLAY_NAME_ERROR      L"  PlanioError"
#define OVERLAY_NAME_OK         L"  PlanioOK"
#define OVERLAY_NAME_OK_SHARED  L"  PlanioOKShared"
#define OVERLAY_NAME_SYNC       L"  PlanioSync"
#define OVERLAY_NAME_WARNING    L"  PlanioWarning"
#define OVERLAY_GENERIC_NAME    L"Planio Storage overlay handler"

#define CONTEXT_MENU_GUID "B35D6DB4-E88D-46DF-8043-90B624B1729F"
#define CONTEXT_MENU_NAME L"PlanioStorageContextMenu"
