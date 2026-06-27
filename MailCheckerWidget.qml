import QtQuick
import qs.Common
import qs.Widgets
import qs.Modules.Plugins
import "./services" as Services

PluginComponent {
    id: root

    property string variantId: ""
    property var variantData: null
    property color accountColor: Theme.primary

    readonly property int unread: accountService.unreadCount
    readonly property bool hasMail: unread > 0
    readonly property bool hasError: accountService.configured && !accountService.ok && accountService.lastError.length > 0

    Services.MailService {
        id: accountService
    }

    Component.onCompleted: applySettings()
    onPluginDataChanged: applySettings()
    onPluginServiceChanged: applySettings()
    onVariantIdChanged: applySettings()
    onVariantDataChanged: applySettings()

    function accountData() {
        if (root.variantId && pluginService && pluginService.getPluginVariantData) {
            var liveData = pluginService.getPluginVariantData(pluginId, root.variantId);
            if (liveData)
                return liveData;
        }
        return root.variantData || pluginData || {};
    }

    function applySettings() {
        var data = accountData();
        var s = accountService;
        var previousConfig = s.checkerConfigFingerprint;
        s.accountName = data.accountName || data.name || "";
        s.imapHost = data.imapHost || "";
        s.imapPort = data.imapPort || "";
        s.security = data.security || "ssl";
        s.username = data.username || "";
        s.passwordCommand = data.passwordCommand || "";
        s.folder = data.folder || "INBOX";
        s.pollInterval = data.pollInterval || 120;
        s.openCommand = data.openCommand || "";
        s.notifyOnNew = data.notifyOnNew !== false;
        root.accountColor = data.accentColor || Theme.primary;
        if (previousConfig !== s.checkerConfigFingerprint) {
            s.resetNotifications();
            if (s.configured)
                s.refreshCurrentConfig();
        }
    }

    horizontalBarPill: Component {
        Row {
            spacing: Theme.spacingXS

            Item {
                width: Theme.iconSize - 6
                height: Theme.iconSize - 6
                anchors.verticalCenter: parent.verticalCenter

                DankIcon {
                    anchors.centerIn: parent
                    name: root.hasMail ? "mail" : "drafts"
                    size: Theme.iconSize - 6
                    color: root.hasMail ? root.accountColor : Theme.surfaceText
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.rightMargin: -2
                    anchors.topMargin: -2
                    width: 8
                    height: 8
                    radius: 4
                    color: root.hasError ? Theme.error : root.accountColor
                    visible: root.hasMail || root.hasError
                }
            }

            StyledText {
                visible: root.hasMail
                text: root.unread
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Bold
                color: root.accountColor
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    verticalBarPill: Component {
        Column {
            spacing: Theme.spacingXS

            Item {
                width: Theme.iconSize - 6
                height: Theme.iconSize - 6
                anchors.horizontalCenter: parent.horizontalCenter

                DankIcon {
                    anchors.centerIn: parent
                    name: root.hasMail ? "mail" : "drafts"
                    size: Theme.iconSize - 6
                    color: root.hasMail ? root.accountColor : Theme.surfaceText
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.rightMargin: -2
                    anchors.topMargin: -2
                    width: 8
                    height: 8
                    radius: 4
                    color: root.hasError ? Theme.error : root.accountColor
                    visible: root.hasMail || root.hasError
                }
            }

            StyledText {
                visible: root.hasMail
                text: root.unread
                font.pixelSize: Theme.fontSizeSmall
                font.weight: Font.Bold
                color: root.accountColor
                anchors.horizontalCenter: parent.horizontalCenter
            }
        }
    }

    popoutContent: Component {
        MailCheckerPopout {
            mailService: accountService
            accentColor: root.accountColor
            maxPopoutHeight: root.popoutHeight
        }
    }
    popoutWidth: 420
    popoutHeight: {
        var h = 220 + accountService.messages.length * 56;
        return Math.min(640, Math.max(280, h));
    }

    ccWidgetIcon: "mail"
    ccWidgetPrimaryText: accountService.accountName || "Mail"
    ccWidgetSecondaryText: {
        if (!accountService.configured)
            return "Not configured";
        if (root.hasError)
            return "Error";
        return root.unread > 0 ? root.unread + " unread" : "No unread mail";
    }
    ccWidgetIsActive: root.hasMail
    ccWidgetIsToggle: false
    ccDetailHeight: 500
    ccDetailContent: Component {
        MailCheckerPopout {
            mailService: accountService
            accentColor: root.accountColor
            maxPopoutHeight: root.ccDetailHeight
        }
    }
}
