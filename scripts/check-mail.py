#!/usr/bin/env python3
"""IMAP unread-mail checker for the DMS Mail Checker plugin.

Reads a single-line JSON config from stdin and prints a JSON result to
stdout. Mailboxes are opened read-only and messages are fetched with
BODY.PEEK, so nothing is ever marked as read.

Config:
    {"limit": 20, "accounts": [{"name": "...", "host": "...", "port": "993",
     "security": "ssl"|"starttls", "username": "...",
     "passwordCommand": "secret-tool lookup service imap account me",
     "folder": "INBOX"}]}

Result:
    {"accounts": [{"name": "...", "ok": true, "error": "", "unread": 3,
     "messages": [{"id": "uid", "sender": "...", "subject": "...",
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


def check_account(account, limit):
    result = {
        "name": account.get("name") or account.get("username", ""),
        "ok": False,
        "error": "",
        "unread": 0,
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
        password = get_password(account)

        security = account.get("security") or "ssl"
        port = int(account.get("port") or (143 if security == "starttls" else 993))
        if security == "starttls":
            conn = imaplib.IMAP4(host, port, timeout=20)
            conn.starttls()
        else:
            conn = imaplib.IMAP4_SSL(host, port, timeout=20)

        conn.login(username, password)
        conn.select(account.get("folder") or "INBOX", readonly=True)

        status, data = conn.uid("search", None, "UNSEEN")
        if status != "OK":
            raise RuntimeError("UNSEEN search failed")
        uids = data[0].split()
        result["unread"] = len(uids)

        parser = BytesHeaderParser()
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
            result["messages"].append({
                "id": uid.decode(),
                "sender": decode_mime(headers.get("From", "")),
                "subject": decode_mime(headers.get("Subject", "")) or "(no subject)",
                "timestamp": timestamp,
            })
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
