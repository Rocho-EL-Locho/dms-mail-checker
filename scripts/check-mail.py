#!/usr/bin/env python3
"""IMAP unread-mail checker for the DMS Mail Checker plugin.

Reads a single-line JSON config from stdin and prints a JSON result to
stdout. Mailboxes are opened read-only and messages are fetched with
BODY.PEEK, so nothing is ever marked as read.

Config:
    {"limit": 20, "accounts": [{"name": "...", "host": "...", "port": "993",
     "security": "ssl"|"starttls", "username": "...",
     "passwordCommand": "secret-tool lookup service imap account me",
     "folder": "INBOX", "folders": ["INBOX", "Work"]}]}

Result:
    {"accounts": [{"name": "...", "ok": true, "error": "", "unread": 3,
     "folders": ["INBOX", "Work"],
     "messages": [{"id": "folder:uid", "uid": "uid", "folder": "INBOX",
                   "sender": "...", "subject": "...",
                   "timestamp": 1765432100}]}]}
"""

import imaplib
import json
import subprocess
import sys
from email.header import decode_header, make_header
from email.parser import BytesHeaderParser
from email.utils import parsedate_to_datetime


def decode_mime(value):
    if not value:
        return ""
    try:
        return str(make_header(decode_header(value)))
    except Exception:
        return value


def get_password(account):
    command = (account.get("passwordCommand") or "").strip()
    if not command:
        raise RuntimeError("No password command configured")
    proc = subprocess.run(["sh", "-c", command], capture_output=True,
                          text=True, timeout=15)
    if proc.returncode != 0:
        detail = proc.stderr.strip()[:200]
        raise RuntimeError("Password command failed" +
                           (": " + detail if detail else ""))
    password = proc.stdout.strip()
    if not password:
        raise RuntimeError("Password command returned no output")
    return password


def normalize_folder_name(value):
    folder = str(value).strip()
    if len(folder) >= 2 and folder[0] == '"' and folder[-1] == '"':
        folder = folder[1:-1].replace(r"\\", "\\").replace(r"\"", '"')
    return folder


def normalize_folders(account):
    value = account.get("folders")
    if value is None:
        value = account.get("folder") or "INBOX"
    if not isinstance(value, list):
        value = [value]

    folders = []
    seen = set()
    for item in value:
        for part in str(item).replace("\r", "\n").replace(";", "\n").split("\n"):
            for raw_folder in part.split(","):
                folder = normalize_folder_name(raw_folder)
                if folder and folder not in seen:
                    folders.append(folder)
                    seen.add(folder)
    return folders or ["INBOX"]


def quote_mailbox(folder):
    escaped = folder.replace("\\", "\\\\").replace('"', '\\"')
    return '"' + escaped + '"'


def check_folder(conn, folder, limit, parser):
    status, data = conn.select(quote_mailbox(folder), readonly=True)
    if status != "OK":
        detail = ""
        if data and data[0]:
            detail = ": " + data[0].decode(errors="replace")[:200]
        raise RuntimeError(f'Folder "{folder}" select failed{detail}')

    status, data = conn.uid("search", None, "UNSEEN")
    if status != "OK":
        raise RuntimeError(f'Folder "{folder}" UNSEEN search failed')
    uids = data[0].split()

    messages = []
    for uid in reversed(uids[-limit:]):
        status, fetched = conn.uid(
            "fetch", uid,
            "(BODY.PEEK[HEADER.FIELDS (FROM SUBJECT DATE)])")
        if status != "OK" or not fetched or not isinstance(fetched[0], tuple):
            continue
        headers = parser.parsebytes(fetched[0][1])
        timestamp = 0
        try:
            timestamp = int(parsedate_to_datetime(
                headers.get("Date", "")).timestamp())
        except Exception:
            pass
        uid_text = uid.decode(errors="replace")
        messages.append({
            "id": f"{folder}:{uid_text}",
            "uid": uid_text,
            "folder": folder,
            "sender": decode_mime(headers.get("From", "")),
            "subject": decode_mime(headers.get("Subject", "")) or "(no subject)",
            "timestamp": timestamp,
        })
    return len(uids), messages


def check_account(account, limit):
    result = {
        "name": account.get("name") or account.get("username", ""),
        "ok": False,
        "error": "",
        "unread": 0,
        "folders": [],
        "messages": [],
    }
    conn = None
    try:
        host = (account.get("host") or "").strip()
        username = (account.get("username") or "").strip()
        if not host:
            raise RuntimeError("No IMAP host configured")
        if not username:
            raise RuntimeError("No username configured")
        folders = normalize_folders(account)
        result["folders"] = folders
        password = get_password(account)

        security = account.get("security") or "ssl"
        port = int(account.get("port") or (143 if security == "starttls" else 993))
        if security == "starttls":
            conn = imaplib.IMAP4(host, port, timeout=20)
            conn.starttls()
        else:
            conn = imaplib.IMAP4_SSL(host, port, timeout=20)

        conn.login(username, password)

        parser = BytesHeaderParser()
        for folder in folders:
            unread, messages = check_folder(conn, folder, limit, parser)
            result["unread"] += unread
            result["messages"].extend(messages)

        result["messages"].sort(key=lambda msg: msg.get("timestamp", 0),
                                reverse=True)
        result["messages"] = result["messages"][:limit]
        result["ok"] = True
    except Exception as exc:
        result["error"] = str(exc)[:300]
    finally:
        if conn is not None:
            try:
                conn.logout()
            except Exception:
                pass
    return result


def main():
    try:
        config = json.loads(sys.stdin.readline())
    except Exception:
        print(json.dumps({"error": "Invalid config", "accounts": []}))
        return
    limit = max(1, int(config.get("limit") or 20))
    accounts = [check_account(a, limit) for a in config.get("accounts", [])]
    print(json.dumps({"accounts": accounts}))


if __name__ == "__main__":
    main()
