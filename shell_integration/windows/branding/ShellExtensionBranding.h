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

// The identity of the shell extensions of ownCloud. A branded client sets
// WINDOWS_SHELL_EXTENSION_BRANDING_DIR to a directory with its own version of
// this file. Two clients with the same class ids take the extensions away from
// each other.

// The client listens on the pipe "<prefix>-<user>".
#define SHELL_EXTENSION_PIPE_PREFIX L"ownCloud"

#define OVERLAY_GUID_ERROR      L"{0960F090-F328-48A3-B746-276B1E3C3722}"
#define OVERLAY_GUID_OK         L"{0960F092-F328-48A3-B746-276B1E3C3722}"
#define OVERLAY_GUID_OK_SHARED  L"{0960F093-F328-48A3-B746-276B1E3C3722}"
#define OVERLAY_GUID_SYNC       L"{0960F094-F328-48A3-B746-276B1E3C3722}"
#define OVERLAY_GUID_WARNING    L"{0960F096-F328-48A3-B746-276B1E3C3722}"

// two spaces to put us ahead of the competition :/
#define OVERLAY_NAME_ERROR      L"  OCError"
#define OVERLAY_NAME_OK         L"  OCOK"
#define OVERLAY_NAME_OK_SHARED  L"  OCOKShared"
#define OVERLAY_NAME_SYNC       L"  OCSync"
#define OVERLAY_NAME_WARNING    L"  OCWarning"
#define OVERLAY_GENERIC_NAME    L"ownCloud overlay handler"

#define CONTEXT_MENU_GUID "841A0AAD-AA11-4B50-84D9-7F8E727D77D7"
#define CONTEXT_MENU_NAME L"OCContextMenuHandler"
