pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import qs.utils

QtObject {
    id: root

    readonly property list<string> files: fileSettings.urls
    readonly property int fileLimit: 20

    function appId(slot: int, side: int): string {
        if (slot === 0)
            return side === 0 ? pairSettings.first : pairSettings.second;
        return pairSettings.extra[(slot - 1) * 2 + side] ?? "";
    }

    function setApp(slot: int, side: int, id: string): void {
        if (slot === 0) {
            if (side === 0)
                pairSettings.first = id;
            else
                pairSettings.second = id;
        } else {
            const values = [...pairSettings.extra];
            values[(slot - 1) * 2 + side] = id;
            pairSettings.extra = values;
        }
        pairSettings.sync();
    }

    function addFiles(urls: var): void {
        const local = Array.from(urls, url => url.toString()).filter(url => url.startsWith("file:///"));
        if (local.length === 0)
            return;

        fileSettings.urls = [...new Set([...local, ...root.files])].slice(0, root.fileLimit);
        fileSettings.sync();
    }

    function removeFile(url: string): void {
        fileSettings.urls = root.files.filter(item => item !== url);
        fileSettings.sync();
    }

    readonly property Settings pairSettings: Settings {
        location: "file://" + Paths.state + "/lucidia-tools.ini"
        category: "AppPair"
        property string first
        property string second
        property list<string> extra: ["", "", "", ""]
    }

    readonly property Settings fileSettings: Settings {
        location: "file://" + Paths.state + "/lucidia-tools.ini"
        category: "FileShelf"
        property list<string> urls: []
    }
}
