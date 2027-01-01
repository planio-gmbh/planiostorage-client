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

#pragma once

namespace OCC {

class FolderMan;

/**
 * Shows every synced folder in the navigation pane of Explorer, and keeps the
 * entries up to date as long as folderMan lives.
 *
 * This also replaces the entries of the 2.x client. Their icon pointed to an
 * executable which no longer exists.
 */
void startNavigationPaneUpdates(FolderMan *folderMan);

}
