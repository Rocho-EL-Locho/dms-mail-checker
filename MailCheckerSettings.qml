import QtQuick
import QtQuick.Layouts
import qs.Common
import qs.Modules.Plugins
import qs.Services
import qs.Widgets

PluginSettings {
    id: root
    pluginId: "mailChecker"

    property string editingVariantId: ""
    property color formAccentColor: Theme.primary
    property string formSecurity: "ssl"
    property bool formNotifyOnNew: true
    property string formError: ""

    function _trimmed(value) {
        return (value || "").trim();
    }

    function _pollInterval(value) {
        var parsed = parseInt(value, 10);
        if (isNaN(parsed))
            return 120;
        return Math.max(30, Math.min(900, parsed));
    }

    function _securityLabel(value) {
        return value === "starttls" ? "STARTTLS (port 143)" : "SSL/TLS (port 993)";
    }

    function _variantConfig() {
        var accountName = _trimmed(variantAccountNameField.text);
        return {
            name: accountName,
            accountName: accountName,
            description: _trimmed(variantUsernameField.text) || "Mail account",
            icon: "mail",
            accentColor: root.formAccentColor.toString(),
            imapHost: _trimmed(variantHostField.text),
            imapPort: _trimmed(variantPortField.text),
            security: root.formSecurity,
            username: _trimmed(variantUsernameField.text),
            passwordCommand: _trimmed(variantPasswordCommandField.text),
            folder: _trimmed(variantFoldersField.text) || "INBOX",
            pollInterval: _pollInterval(variantPollIntervalField.text),
            openCommand: _trimmed(variantOpenCommandField.text),
            notifyOnNew: root.formNotifyOnNew
        };
    }

    function saveVariantFromForm() {
        var config = _variantConfig();
        if (!config.accountName || !config.imapHost || !config.username || !config.passwordCommand) {
            root.formError = "Account name, IMAP host, username and password command are required.";
            return;
        }

        root.formError = "";
        if (root.editingVariantId) {
            updateVariant(root.editingVariantId, config);
        } else {
            createVariant(config.accountName, config);
        }
        clearVariantForm();
    }

    function clearVariantForm() {
        root.editingVariantId = "";
        root.formAccentColor = Theme.primary;
        root.formSecurity = "ssl";
        root.formNotifyOnNew = true;
        root.formError = "";
        variantAccountNameField.text = "";
        variantHostField.text = "";
        variantPortField.text = "";
        variantUsernameField.text = "";
        variantPasswordCommandField.text = "";
        variantFoldersField.text = "INBOX";
        variantPollIntervalField.text = "120";
        variantOpenCommandField.text = "";
    }

    function editVariant(variant) {
        root.editingVariantId = variant.id || "";
        root.formAccentColor = variant.accentColor || Theme.primary;
        root.formSecurity = variant.security || "ssl";
        root.formNotifyOnNew = variant.notifyOnNew !== false;
        root.formError = "";
        variantAccountNameField.text = variant.accountName || variant.name || "";
        variantHostField.text = variant.imapHost || "";
        variantPortField.text = variant.imapPort || "";
        variantUsernameField.text = variant.username || "";
        variantPasswordCommandField.text = variant.passwordCommand || "";
        variantFoldersField.text = variant.folder || "INBOX";
        variantPollIntervalField.text = String(variant.pollInterval || 120);
        variantOpenCommandField.text = variant.openCommand || "";
    }

    function chooseVariantColor() {
        if (!PopoutService || !PopoutService.colorPickerModal)
            return;
        PopoutService.colorPickerModal.selectedColor = root.formAccentColor;
        PopoutService.colorPickerModal.pickerTitle = "Account Widget Color";
        PopoutService.colorPickerModal.onColorSelectedCallback = function(selectedColor) {
            root.formAccentColor = selectedColor;
        };
        PopoutService.colorPickerModal.show();
    }

    StyledText {
        width: parent.width
        text: "Mail Checker"
        font.pixelSize: Theme.fontSizeLarge
        font.weight: Font.Bold
        color: Theme.surfaceText
    }

    StyledText {
        width: parent.width
        text: "Checks an IMAP mailbox for unread mail. The mailbox is opened read-only — messages are never marked as read. The password is read from a command (e.g. secret-tool or pass), it is never stored in the settings."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    StyledText {
        width: parent.width
        text: "Default Account"
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Medium
        color: Theme.surfaceText
    }

    StringSetting {
        settingKey: "accountName"
        label: "Account Name"
        description: "Display name for this account (e.g. Personal)"
        defaultValue: ""
        placeholder: "Personal"
    }

    StringSetting {
        settingKey: "imapHost"
        label: "IMAP Host"
        description: "Hostname of your IMAP server"
        defaultValue: ""
        placeholder: "imap.example.com"
    }

    StringSetting {
        settingKey: "imapPort"
        label: "IMAP Port"
        description: "Leave empty for the default port (993 for SSL/TLS, 143 for STARTTLS)"
        defaultValue: ""
        placeholder: "993"
    }

    SelectionSetting {
        settingKey: "security"
        label: "Connection Security"
        description: "How to secure the IMAP connection"
        defaultValue: "ssl"
        options: [
            { label: "SSL/TLS (implicit, port 993)", value: "ssl" },
            { label: "STARTTLS (port 143)", value: "starttls" }
        ]
    }

    StringSetting {
        settingKey: "username"
        label: "Username"
        description: "IMAP login, usually your e-mail address"
        defaultValue: ""
        placeholder: "you@example.com"
    }

    StringSetting {
        settingKey: "passwordCommand"
        label: "Password Command"
        description: "Shell command that prints the password, e.g.: secret-tool lookup service imap account you@example.com — store it once with: secret-tool store --label='IMAP' service imap account you@example.com"
        defaultValue: ""
        placeholder: "secret-tool lookup service imap account you@example.com"
    }

    StringSetting {
        settingKey: "folder"
        label: "Folders"
        description: "Mailbox folders to check, separated by commas (for example: INBOX, Work, Alerts)"
        defaultValue: "INBOX"
        placeholder: "INBOX, Work, Alerts"
    }

    SliderSetting {
        settingKey: "pollInterval"
        label: "Check Interval"
        description: "How often to check for new mail (seconds)"
        defaultValue: 120
        minimum: 30
        maximum: 900
        unit: "sec"
        leftIcon: "schedule"
    }

    StringSetting {
        settingKey: "openCommand"
        label: "Mail Client Command"
        description: "Command to run when clicking a message. Leave empty to auto-detect (thunderbird, evolution, geary, kmail). Webmail works too: xdg-open https://mail.example.com"
        defaultValue: ""
        placeholder: "thunderbird"
    }

    ToggleSetting {
        settingKey: "notifyOnNew"
        label: "Notifications"
        description: "Send a desktop notification when new mail arrives"
        defaultValue: true
    }

    StyledText {
        width: parent.width
        text: "Account Widgets"
        font.pixelSize: Theme.fontSizeMedium
        font.weight: Font.Medium
        color: Theme.surfaceText
    }

    StyledText {
        width: parent.width
        text: "Create account widgets to add multiple Mail Checker instances from Bar Settings. Each account widget keeps its own IMAP settings, unread count and notifications."
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    StyledRect {
        width: parent.width
        height: variantFormColumn.implicitHeight + Theme.spacingL * 2
        radius: Theme.cornerRadius
        color: Theme.surfaceContainerHigh

        Column {
            id: variantFormColumn
            anchors.fill: parent
            anchors.margins: Theme.spacingL
            spacing: Theme.spacingM

            StyledText {
                text: root.editingVariantId ? "Edit Account Widget" : "New Account Widget"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            StyledText {
                width: parent.width
                text: root.formError
                visible: root.formError.length > 0
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.error
                wrapMode: Text.WordWrap
            }

            Column {
                width: parent.width
                spacing: Theme.spacingXS

                StyledText {
                    text: "Account Name"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                DankTextField {
                    id: variantAccountNameField
                    width: parent.width
                    placeholderText: "Personal"
                    showClearButton: true
                    onAccepted: root.saveVariantFromForm()
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spacingXS

                StyledText {
                    text: "Widget Color"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                Row {
                    width: parent.width
                    spacing: Theme.spacingM

                    Rectangle {
                        width: 44
                        height: 36
                        radius: Theme.cornerRadius
                        color: root.formAccentColor
                        border.color: Theme.outlineStrong
                        border.width: 2

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.chooseVariantColor()
                        }
                    }

                    StyledText {
                        text: root.formAccentColor.toString()
                        font.pixelSize: Theme.fontSizeSmall
                        color: Theme.surfaceVariantText
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    DankButton {
                        text: "Choose"
                        iconName: "palette"
                        buttonHeight: 36
                        horizontalPadding: Theme.spacingM
                        onClicked: root.chooseVariantColor()
                    }
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spacingXS

                StyledText {
                    text: "IMAP Host"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                DankTextField {
                    id: variantHostField
                    width: parent.width
                    placeholderText: "imap.example.com"
                    showClearButton: true
                    onAccepted: root.saveVariantFromForm()
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spacingXS

                StyledText {
                    text: "IMAP Port"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                DankTextField {
                    id: variantPortField
                    width: parent.width
                    placeholderText: "993"
                    showClearButton: true
                    onAccepted: root.saveVariantFromForm()
                }
            }

            DankDropdown {
                width: parent.width
                text: "Connection Security"
                description: "How to secure the IMAP connection"
                currentValue: root._securityLabel(root.formSecurity)
                options: ["SSL/TLS (port 993)", "STARTTLS (port 143)"]
                onValueChanged: value => {
                    root.formSecurity = value.indexOf("STARTTLS") === 0 ? "starttls" : "ssl";
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spacingXS

                StyledText {
                    text: "Username"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                DankTextField {
                    id: variantUsernameField
                    width: parent.width
                    placeholderText: "you@example.com"
                    showClearButton: true
                    onAccepted: root.saveVariantFromForm()
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spacingXS

                StyledText {
                    text: "Password Command"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                DankTextField {
                    id: variantPasswordCommandField
                    width: parent.width
                    placeholderText: "secret-tool lookup service imap account you@example.com"
                    showClearButton: true
                    onAccepted: root.saveVariantFromForm()
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spacingXS

                StyledText {
                    text: "Folders"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                DankTextField {
                    id: variantFoldersField
                    width: parent.width
                    text: "INBOX"
                    placeholderText: "INBOX, Work, Alerts"
                    showClearButton: true
                    onAccepted: root.saveVariantFromForm()
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spacingXS

                StyledText {
                    text: "Check Interval"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                DankTextField {
                    id: variantPollIntervalField
                    width: parent.width
                    text: "120"
                    placeholderText: "120"
                    validator: IntValidator {
                        bottom: 30
                        top: 900
                    }
                    onAccepted: root.saveVariantFromForm()
                }
            }

            Column {
                width: parent.width
                spacing: Theme.spacingXS

                StyledText {
                    text: "Mail Client Command"
                    font.pixelSize: Theme.fontSizeSmall
                    color: Theme.surfaceVariantText
                }

                DankTextField {
                    id: variantOpenCommandField
                    width: parent.width
                    placeholderText: "thunderbird"
                    showClearButton: true
                    onAccepted: root.saveVariantFromForm()
                }
            }

            DankToggle {
                width: parent.width
                text: "Notifications"
                description: "Send a desktop notification when new mail arrives"
                checked: root.formNotifyOnNew
                onToggled: checked => {
                    root.formNotifyOnNew = checked;
                }
            }

            Row {
                spacing: Theme.spacingM

                DankButton {
                    text: root.editingVariantId ? "Update Account Widget" : "Create Account Widget"
                    iconName: root.editingVariantId ? "save" : "add"
                    onClicked: root.saveVariantFromForm()
                }

                DankButton {
                    text: "Clear"
                    iconName: "close"
                    backgroundColor: Theme.surfaceContainerHighest
                    textColor: Theme.surfaceText
                    onClicked: root.clearVariantForm()
                }
            }
        }
    }

    StyledRect {
        width: parent.width
        height: variantsColumn.implicitHeight + Theme.spacingL * 2
        radius: Theme.cornerRadius
        color: Theme.surfaceContainerHigh

        Column {
            id: variantsColumn
            anchors.fill: parent
            anchors.margins: Theme.spacingL
            spacing: Theme.spacingM

            StyledText {
                text: "Configured Account Widgets"
                font.pixelSize: Theme.fontSizeMedium
                font.weight: Font.Medium
                color: Theme.surfaceText
            }

            StyledText {
                width: parent.width
                text: "No account widgets created yet"
                visible: root.variantsModel.count === 0
                font.pixelSize: Theme.fontSizeSmall
                color: Theme.surfaceVariantText
            }

            Repeater {
                model: root.variantsModel

                delegate: StyledRect {
                    required property var model

                    width: variantsColumn.width
                    height: variantRow.implicitHeight + Theme.spacingM * 2
                    radius: Theme.cornerRadius
                    color: Theme.surfaceContainer
                    border.color: Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.35)
                    border.width: 1

                    RowLayout {
                        id: variantRow
                        anchors.fill: parent
                        anchors.margins: Theme.spacingM
                        spacing: Theme.spacingM

                        Column {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            spacing: Theme.spacingXS

                            StyledText {
                                width: parent.width
                                text: model.accountName || model.name || "Mail Account"
                                font.pixelSize: Theme.fontSizeMedium
                                font.weight: Font.Medium
                                color: Theme.surfaceText
                                elide: Text.ElideRight
                            }

                            StyledText {
                                width: parent.width
                                text: (model.username || "No username") + " / " + (model.folder || "INBOX")
                                font.pixelSize: Theme.fontSizeSmall
                                color: Theme.surfaceVariantText
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            Layout.preferredWidth: 18
                            Layout.preferredHeight: 18
                            Layout.alignment: Qt.AlignVCenter
                            radius: 9
                            color: model.accentColor || Theme.primary
                            border.color: Theme.outlineStrong
                            border.width: 1
                        }

                        DankButton {
                            text: "Edit"
                            iconName: "edit"
                            buttonHeight: 32
                            horizontalPadding: Theme.spacingM
                            onClicked: root.editVariant(model)
                        }

                        DankButton {
                            text: "Delete"
                            iconName: "delete"
                            buttonHeight: 32
                            horizontalPadding: Theme.spacingM
                            backgroundColor: Theme.error
                            textColor: Theme.onError
                            onClicked: root.removeVariant(model.id)
                        }
                    }
                }
            }
        }
    }
}
