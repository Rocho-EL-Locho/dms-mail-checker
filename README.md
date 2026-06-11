# Mail Checker

An unread-mail checker for [Dank Material Shell](https://github.com/AvengeMedia/DankMaterialShell) (DMS). It is intentionally **not** a mail client — it just tells you what's waiting:

- **Bar indicator**: envelope icon with a dot and unread count
- **Popout**: list of unread messages (sender, subject, age), click to open your mail client
- **Desktop notifications** when new mail arrives
- **Control center tile** with unread summary

Implements the idea from [dms-plugin-registry#10](https://github.com/AvengeMedia/dms-plugin-registry/issues/10).

## How it works

A small Python helper (stdlib only, no extra dependencies) polls your IMAP server for `UNSEEN` messages. The mailbox is opened **read-only** and headers are fetched with `BODY.PEEK`, so messages are never marked as read by the checker.

Your password is obtained by running a configurable **password command** — it is never stored in the DMS settings. Any secret backend works:

```bash
# Secret Service (GNOME Keyring, KWallet/ksecretd, KeePassXC):
secret-tool store --label='IMAP' service imap account you@example.com   # once
# then use as password command:
secret-tool lookup service imap account you@example.com

# pass:
pass show mail/you@example.com
```

## Requirements

- DMS >= 1.2.0
- `python3` (standard library only)
- A password command source, e.g. `secret-tool` (package `libsecret`) with any Secret Service daemon, or `pass`
- `notify-send` for notifications (package `libnotify`, optional)

## Installation

```bash
git clone https://github.com/Rocho-EL-Locho/dms-mail-checker ~/.config/DankMaterialShell/plugins/mailChecker
```

Enable the plugin in DMS Settings → Plugins, add the **Mail Checker** widget to your bar, then configure host, username and password command in the plugin settings.

## Configuration

| Setting | Description |
|---|---|
| Account Name | Display name shown in the popout |
| IMAP Host / Port | Server address; port empty = default (993 SSL, 143 STARTTLS) |
| Connection Security | SSL/TLS or STARTTLS |
| Username | IMAP login |
| Password Command | Shell command that prints the password to stdout |
| Folder | Mailbox to check (default `INBOX`) |
| Check Interval | Poll frequency in seconds (30–900) |
| Mail Client Command | Run on message click; empty = auto-detect common clients; webmail: `xdg-open https://...` |
| Notifications | Desktop notification on new mail |

### Notes

- **OAuth2 providers**: Servers that have disabled IMAP password logins (Microsoft 365, Gmail without app passwords) are not supported yet. Gmail works with an [app password](https://support.google.com/accounts/answer/185833).
- The config is passed to the helper via stdin, so no account details show up in the process list.

## Permissions

- `settings_read` / `settings_write` — plugin configuration
- `process` — runs the Python helper, your password command, `notify-send` and the mail client
