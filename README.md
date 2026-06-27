# Mail Checker

An unread-mail checker for [Dank Material Shell](https://github.com/AvengeMedia/DankMaterialShell) (DMS). It is intentionally **not** a mail client — it just tells you what's waiting:

- **Bar indicator**: envelope icon with a dot and unread count
- **Popout**: list of unread messages (sender, subject, age), click to open your mail client
- **Account widgets**: create separate DMS widget variants for different IMAP accounts, each with its own accent color
- **Desktop notifications** when new mail arrives
- **Control center tile** with unread summary

Implements the idea from [dms-plugin-registry#10](https://github.com/AvengeMedia/dms-plugin-registry/issues/10).

![Screenshot](./docs/screenshot.png)

## How it works

A small Python helper (stdlib only, no extra dependencies) polls your IMAP server for `UNSEEN` messages. Mailboxes are opened **read-only** and headers are fetched with `BODY.PEEK`, so messages are never marked as read by the checker.

Your password is obtained by running a configurable **password command** — it is never stored in the DMS settings. See [Storing the password](#storing-the-password) for setup per backend.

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

For multiple accounts, create account widgets in the plugin settings. Each account widget appears separately in Bar Settings → Add Widget as **Mail Checker - Account Name**.

## Storing the password

The recommended way is the **D-Bus Secret Service** (`org.freedesktop.secrets`) via `secret-tool` from the `libsecret` package — it works with whichever keyring daemon your desktop already runs:

- **KDE / KWallet**: on recent Plasma (6.4+) the `ksecretd` daemon exposes KWallet through the Secret Service interface automatically — nothing to set up. On older Plasma versions, enable it in *System Settings → KDE Wallet → "Use KWallet for the Secret Service interface"*. Entries created by `secret-tool` show up as regular wallet entries.
- **GNOME / GNOME Keyring**: works out of the box on most GNOME installs. On window managers without GNOME, install `gnome-keyring` and let PAM unlock it at login (see the [Arch wiki](https://wiki.archlinux.org/title/GNOME/Keyring)).
- **KeePassXC**: enable *Tools → Settings → Secret Service Integration*, then in *Database Settings → Secret Service Integration* expose a group for new entries.

> Note: only **one** Secret Service provider can be active at a time — if you run e.g. KeePassXC's integration alongside ksecretd or GNOME Keyring, disable all but one.

Store the password once:

```bash
secret-tool store --label='IMAP' service imap account you@example.com
```

Verify the lookup prints your password:

```bash
secret-tool lookup service imap account you@example.com
```

Then put exactly that `secret-tool lookup …` line into the **Password Command** setting.

### Other backends

Any command that prints the password to stdout works:

```bash
pass show mail/you@example.com          # pass (gpg-based password store)
rbw get imap.example.com                # Bitwarden (rbw CLI)
op read "op://Private/IMAP/password"   # 1Password CLI
kwalletcli -f Passwords -e imap         # KWallet directly, without Secret Service
```

A plain-text file (`cat ~/.imap-password` with `chmod 600`) also works, but a keyring is strongly recommended.

## Configuration

The settings at the top configure the default **Mail Checker** widget. To run multiple accounts, use **Account Widgets** in the same settings page to create one widget variant per account.

| Setting | Description |
|---|---|
| Account Name | Display name shown in the popout |
| IMAP Host / Port | Server address; port empty = default (993 SSL, 143 STARTTLS) |
| Connection Security | SSL/TLS or STARTTLS |
| Username | IMAP login |
| Password Command | Shell command that prints the password to stdout |
| Folders | Mailboxes to check, separated by commas (default `INBOX`) |
| Check Interval | Poll frequency in seconds (30–900) |
| Mail Client Command | Run on message click; empty = auto-detect common clients; webmail: `xdg-open https://...` |
| Notifications | Desktop notification on new mail |

Example folder values:

```text
INBOX, Work, Alerts
```

### Multiple accounts

Use **Account Widgets** to create separate widget variants for different IMAP accounts. Each account widget stores its own host, username, password command, folder list, poll interval, mail client command, notification setting and accent color.

After creating an account widget, add it from DMS Bar Settings. DMS lists account widgets as variants, for example:

```text
Mail Checker - Personal
Mail Checker - Work
```

### Notes

- **OAuth2 providers**: Servers that have disabled IMAP password logins (Microsoft 365, Gmail without app passwords) are not supported yet. Gmail works with an [app password](https://support.google.com/accounts/answer/185833).
- The config is passed to the helper via stdin, so no account details show up in the process list.

## Permissions

- `settings_read` / `settings_write` — plugin configuration
- `process` — runs the Python helper, your password command, `notify-send` and the mail client
