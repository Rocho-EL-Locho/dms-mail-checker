import QtQuick
import qs.Common
import qs.Modules.Plugins
import qs.Widgets

PluginSettings {
    id: root
    pluginId: "mailChecker"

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
}
