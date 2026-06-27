import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Widgets
import qs.Modules.Plugins
import qs.Services
import "./services" as Services

PopoutComponent {
    id: root

    headerText: ""
    detailsText: ""
    showCloseButton: false

    property int maxPopoutHeight: 600
    property real nowMs: Date.now()

    Component.onCompleted: Services.MailService.popoutOpen = true
    Component.onDestruction: Services.MailService.popoutOpen = false

    Timer {
        interval: 30000
        repeat: true
        running: true
        onTriggered: root.nowMs = Date.now()
    }

    function _fmtAgo(timestamp) {
        if (!timestamp)
            return "";
        var _ = root.nowMs;
        var diff = Math.max(0, Math.floor((Date.now() - timestamp * 1000) / 1000));
        if (diff < 60)
            return "now";
        if (diff < 3600)
            return Math.floor(diff / 60) + "m";
        if (diff < 86400)
            return Math.floor(diff / 3600) + "h";
        return Math.floor(diff / 86400) + "d";
    }

    Item {
        id: bodyContainer
        width: parent.width
        implicitHeight: Math.max(60, Math.min(bodyCol.implicitHeight + Theme.spacingS, root.maxPopoutHeight))
        height: implicitHeight

        DankFlickable {
            id: scroll
            anchors.fill: parent
            contentWidth: width
            contentHeight: bodyCol.implicitHeight
            clip: true

            Column {
                id: bodyCol
                width: scroll.width
                spacing: Theme.spacingM

                // ---- Header ----
                Rectangle {
                    width: parent.width
                    radius: Theme.cornerRadius
                    color: Theme.surfaceContainerHigh
                    border.color: Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.4)
                    border.width: 1
                    implicitHeight: headerRow.implicitHeight + Theme.spacingM * 2

                    RowLayout {
                        id: headerRow
                        anchors.fill: parent
                        anchors.margins: Theme.spacingM
                        spacing: Theme.spacingM

                        Rectangle {
                            Layout.preferredWidth: 44
                            Layout.preferredHeight: 44
                            radius: 22
                            color: Theme.surfaceContainerHighest
                            border.color: Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.5)
                            border.width: 1

                            DankIcon {
                                anchors.centerIn: parent
                                name: "mail"
                                size: 22
                                color: Services.MailService.unreadCount > 0 ? Theme.primary : Theme.surfaceText
                            }
                        }

                        Column {
                            Layout.fillWidth: true
                            spacing: 2

                            StyledText {
                                text: Services.MailService.accountName || "Mail"
                                font.pixelSize: Theme.fontSizeMedium + 1
                                font.weight: Font.Bold
                                color: Theme.surfaceText
                            }

                            StyledText {
                                width: parent.width
                                text: {
                                    if (!Services.MailService.configured)
                                        return "Not configured";
                                    if (Services.MailService.checking)
                                        return "Checking…";
                                    var n = Services.MailService.unreadCount;
                                    var folderText = Services.MailService.folderCount > 1
                                        ? " across " + Services.MailService.folderCount + " folders"
                                        : "";
                                    return (n === 1 ? "1 unread message" : n + " unread messages") + folderText;
                                }
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 32
                            Layout.preferredHeight: 32
                            radius: 16
                            color: refreshArea.containsMouse ? Theme.surfaceContainerHighest : "transparent"

                            DankIcon {
                                anchors.centerIn: parent
                                name: "refresh"
                                size: 16
                                color: Theme.surfaceText

                                RotationAnimation on rotation {
                                    running: Services.MailService.checking
                                    from: 0
                                    to: 360
                                    duration: 900
                                    loops: Animation.Infinite
                                }
                            }

                            MouseArea {
                                id: refreshArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Services.MailService.refresh()
                            }
                        }
                    }
                }

                // ---- Not configured hint ----
                Rectangle {
                    width: parent.width
                    radius: Theme.cornerRadius
                    color: Theme.surfaceContainerHigh
                    visible: !Services.MailService.configured
                    implicitHeight: hintLabel.implicitHeight + Theme.spacingM * 2

                    StyledText {
                        id: hintLabel
                        anchors.fill: parent
                        anchors.margins: Theme.spacingM
                        text: "Configure your IMAP account in the plugin settings (host, username and a password command, e.g. secret-tool)."
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                        wrapMode: Text.Wrap
                    }
                }

                // ---- Error banner ----
                Rectangle {
                    width: parent.width
                    radius: Theme.cornerRadius
                    color: Theme.errorHover
                    visible: Services.MailService.configured && Services.MailService.lastError.length > 0
                    implicitHeight: errorLabel.implicitHeight + Theme.spacingM * 2

                    StyledText {
                        id: errorLabel
                        anchors.fill: parent
                        anchors.margins: Theme.spacingM
                        text: Services.MailService.lastError
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.error
                        wrapMode: Text.Wrap
                    }
                }

                // ---- Empty state ----
                Rectangle {
                    width: parent.width
                    radius: Theme.cornerRadius
                    color: Theme.surfaceContainer
                    border.color: Theme.outline
                    border.width: 1
                    visible: Services.MailService.configured && Services.MailService.ok && Services.MailService.messages.length === 0
                    implicitHeight: 56

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: Theme.spacingS

                        DankIcon {
                            name: "mark_email_read"
                            size: 18
                            color: Theme.surfaceVariantText
                        }

                        StyledText {
                            text: "No unread messages"
                            font.pixelSize: Theme.fontSizeSmall
                            color: Theme.surfaceVariantText
                        }
                    }
                }

                // ---- Message list ----
                Rectangle {
                    width: parent.width
                    radius: Theme.cornerRadius
                    color: Theme.surfaceContainer
                    border.color: Theme.outline
                    border.width: 1
                    visible: Services.MailService.messages.length > 0
                    implicitHeight: msgCol.implicitHeight

                    Column {
                        id: msgCol
                        width: parent.width
                        spacing: 0

                        Repeater {
                            model: Services.MailService.messages
                            delegate: Item {
                                width: msgCol.width
                                height: 56

                                Rectangle {
                                    visible: index > 0
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.leftMargin: Theme.spacingM
                                    anchors.rightMargin: Theme.spacingM
                                    height: 1
                                    color: Theme.outline
                                    opacity: 0.25
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.cornerRadius
                                    color: msgArea.containsMouse ? Theme.surfaceContainerHigh : "transparent"
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Theme.spacingM
                                    anchors.rightMargin: Theme.spacingM
                                    spacing: Theme.spacingS

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        StyledText {
                                            width: parent.width
                                            text: Services.MailService.displaySender(modelData.sender)
                                            font.pixelSize: Theme.fontSizeSmall + 1
                                            font.weight: Font.Bold
                                            color: Theme.surfaceText
                                            elide: Text.ElideRight
                                        }

                                        StyledText {
                                            width: parent.width
                                            text: {
                                                if (Services.MailService.folderCount > 1 && modelData.folder)
                                                    return modelData.folder + " / " + modelData.subject;
                                                return modelData.subject;
                                            }
                                            font.pixelSize: Theme.fontSizeSmall
                                            color: Theme.surfaceVariantText
                                            elide: Text.ElideRight
                                        }
                                    }

                                    StyledText {
                                        Layout.alignment: Qt.AlignVCenter
                                        text: root._fmtAgo(modelData.timestamp)
                                        font.pixelSize: 10
                                        font.family: "JetBrains Mono, monospace"
                                        color: Theme.surfaceVariantText
                                    }
                                }

                                MouseArea {
                                    id: msgArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.MailService.openClient()
                                }
                            }
                        }
                    }
                }

                // ---- Footer ----
                Item {
                    width: parent.width
                    height: 28

                    StyledText {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            var _ = root.nowMs;
                            var t = Services.MailService.lastChecked;
                            if (!t)
                                return "";
                            var diff = Math.max(0, Math.floor((Date.now() - t.getTime()) / 1000));
                            if (diff < 60)
                                return "Checked just now";
                            return "Checked " + Math.floor(diff / 60) + "m ago";
                        }
                        font.pixelSize: 10
                        color: Theme.surfaceVariantText
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Theme.spacingXS

                        Rectangle {
                            width: 28
                            height: 28
                            radius: 14
                            color: openArea.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                            DankIcon {
                                anchors.centerIn: parent
                                name: "open_in_new"
                                size: 14
                                color: Theme.surfaceText
                            }

                            MouseArea {
                                id: openArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Services.MailService.openClient()
                            }
                        }

                        Rectangle {
                            width: 28
                            height: 28
                            radius: 14
                            color: settingsArea.containsMouse ? Theme.surfaceContainerHigh : "transparent"

                            DankIcon {
                                anchors.centerIn: parent
                                name: "settings"
                                size: 14
                                color: Theme.surfaceText
                            }

                            MouseArea {
                                id: settingsArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: PopoutService.openSettingsWithTab("Plugins")
                            }
                        }
                    }
                }
            }
        }
    }
}
