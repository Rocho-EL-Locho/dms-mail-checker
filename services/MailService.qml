import QtQuick
import Quickshell.Io

Item {
    id: root
    width: 0
    height: 0
    visible: false

    // --- Status ---
    readonly property bool configured: imapHost.length > 0 && username.length > 0
    property bool checking: false
    property bool ok: false
    property string lastError: ""
    property int unreadCount: 0
    property var messages: []
    property var lastChecked: null

    // --- Config (set by Widget from pluginData) ---
    property string accountName: ""
    property string imapHost: ""
    property string imapPort: ""
    property string security: "ssl"
    property string username: ""
    property string passwordCommand: ""
    property string folder: "INBOX"
    property int pollInterval: 120
    property string openCommand: ""
    property bool notifyOnNew: true
    property bool popoutOpen: false
    readonly property var folderNames: _parseFolders(folder)
    readonly property int folderCount: folderNames.length
    readonly property string checkerConfigFingerprint: JSON.stringify([
        imapHost,
        imapPort,
        security,
        username,
        passwordCommand,
        folder
    ])

    // Track which unread UIDs were already seen so notifications only
    // fire for genuinely new mail (and not on the first check after start).
    property var _seenIds: ({})
    property bool _firstCheck: true
    property bool _pendingRefresh: false
    property string _runningConfigFingerprint: ""

    readonly property string _scriptPath: Qt.resolvedUrl("../scripts/check-mail.py").toString().replace("file://", "")

    function _parseFolders(value) {
        var parts = (value || "INBOX").split(/[,;\n\r]/);
        var folders = [];
        var seen = {};
        for (var i = 0; i < parts.length; i++) {
            var folderName = parts[i].trim();
            if (folderName.length === 0 || seen[folderName])
                continue;
            folders.push(folderName);
            seen[folderName] = true;
        }
        return folders.length > 0 ? folders : ["INBOX"];
    }

    function resetNotifications() {
        root._firstCheck = true;
        root._seenIds = {};
    }

    function refresh() {
        if (!configured || checkProc.running)
            return;
        root._pendingRefresh = false;
        root.checking = true;
        checkProc.running = true;
    }

    function refreshCurrentConfig() {
        if (!configured)
            return;
        if (checkProc.running) {
            root._pendingRefresh = true;
            return;
        }
        refresh();
    }

    onPopoutOpenChanged: if (popoutOpen) refresh()

    onConfiguredChanged: {
        resetNotifications();
        if (configured)
            refreshCurrentConfig();
        else {
            root._pendingRefresh = false;
            root.ok = false;
            root.unreadCount = 0;
            root.messages = [];
            root.lastError = "";
        }
    }

    function openClient() {
        var cmd = (root.openCommand && root.openCommand.trim().length > 0)
            ? root.openCommand
            : "for c in thunderbird betterbird evolution geary kmail; do if command -v $c >/dev/null 2>&1; then exec $c; fi; done";
        openProc.command = ["sh", "-c", cmd];
        openProc.running = true;
    }

    Timer {
        interval: Math.max(30, root.pollInterval) * 1000
        running: root.configured
        repeat: true
        triggeredOnStart: true
        onIntervalChanged: if (running) restart()
        onTriggered: root.refresh()
    }

    Process {
        id: checkProc
        command: ["python3", root._scriptPath]
        running: false
        stdinEnabled: true
        onStarted: {
            root._runningConfigFingerprint = root.checkerConfigFingerprint;
            // Config goes through stdin so credentials-related settings
            // never show up in the process list.
            var config = {
                limit: 20,
                accounts: [{
                    name: root.accountName,
                    host: root.imapHost,
                    port: root.imapPort,
                    security: root.security,
                    username: root.username,
                    passwordCommand: root.passwordCommand,
                    folder: root.folderNames[0],
                    folders: root.folderNames
                }]
            };
            checkProc.write(JSON.stringify(config) + "\n");
        }
        stdout: StdioCollector {
            onStreamFinished: root._applyResult(this.text)
        }
        onExited: (code, status) => {
            root.checking = false;
            if (root._pendingRefresh)
                refresh();
        }
    }

    Process {
        id: notifyProc
        running: false
    }

    Process {
        id: openProc
        running: false
    }

    function _applyResult(text) {
        root.checking = false;
        if (root._runningConfigFingerprint !== root.checkerConfigFingerprint) {
            resetNotifications();
            refreshCurrentConfig();
            return;
        }
        var data = null;
        try {
            data = JSON.parse(text.trim());
        } catch (e) {
            root.ok = false;
            root.lastError = "Failed to parse checker output";
            return;
        }

        var accounts = data.accounts || [];
        if (accounts.length === 0) {
            root.ok = false;
            root.lastError = data.error || "No account configured";
            return;
        }

        var acc = accounts[0];
        root.lastChecked = new Date();
        if (!acc.ok) {
            root.ok = false;
            root.lastError = acc.error || "Check failed";
            return;
        }

        root.ok = true;
        root.lastError = "";
        root.unreadCount = acc.unread;
        root.messages = acc.messages || [];

        var fresh = [];
        var seen = root._seenIds;
        var nextSeen = {};
        for (var i = 0; i < root.messages.length; i++) {
            var m = root.messages[i];
            nextSeen[m.id] = true;
            if (!seen[m.id])
                fresh.push(m);
        }
        root._seenIds = nextSeen;

        if (root._firstCheck) {
            root._firstCheck = false;
            return;
        }
        if (root.notifyOnNew && fresh.length > 0)
            _notify(fresh);
    }

    function displaySender(sender) {
        var m = sender.match(/^\s*"?([^"<]+?)"?\s*<.*>\s*$/);
        return m ? m[1] : sender;
    }

    function _notify(fresh) {
        var title;
        var body;
        if (fresh.length === 1) {
            title = "New mail from " + displaySender(fresh[0].sender);
            body = fresh[0].subject;
        } else {
            title = fresh.length + " new messages";
            var lines = [];
            for (var i = 0; i < Math.min(fresh.length, 5); i++)
                lines.push(displaySender(fresh[i].sender) + ": " + fresh[i].subject);
            body = lines.join("\n");
        }
        notifyProc.command = ["notify-send", "-a", "Mail Checker", "-i", "mail-unread", title, body];
        notifyProc.running = true;
    }
}
