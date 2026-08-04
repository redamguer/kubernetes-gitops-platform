#!/usr/bin/env python3
import re
import os
import argparse

def is_text(file_path):
    try:
        with open(file_path, 'rb') as f:
            data = f.read(4096)
        if b'\0' in data:
            return False
        data.decode('utf-8')
        return True
    except Exception:
        return False

ipv4_cidr = re.compile(r"\b(?:\d{1,3}\.){3}\d{1,3}/\d{1,2}\b")
ipv4 = re.compile(r"\b(?:(?:25[0-5]|2[0-4]\\d|1?\\d{1,2})\.){3}(?:25[0-5]|2[0-4]\\d|1?\\d{1,2})\b")
ipv6 = re.compile(r"\b(?:[0-9a-fA-F]{1,4}:){2,7}[0-9a-fA-F]{1,4}\b")

def process_file(path, apply_changes=False):
    try:
        with open(path, 'r', encoding='utf-8') as f:
            s = f.read()
    except Exception:
        return 0,0,0

    cidr_matches = len(ipv4_cidr.findall(s))
    s = ipv4_cidr.sub('<REDACTED_SUBNET>', s)

    v4_matches = len(ipv4.findall(s))
    s = ipv4.sub('<REDACTED_IP>', s)

    v6_matches = len(ipv6.findall(s))
    s = ipv6.sub('<REDACTED_IP>', s)

    total = cidr_matches + v4_matches + v6_matches
    if apply_changes and total > 0:
        bak = path + '.bak'
        if not os.path.exists(bak):
            try:
                with open(bak, 'w', encoding='utf-8') as f:
                    with open(path, 'r', encoding='utf-8') as orig:
                        f.write(orig.read())
            except Exception:
                pass
        with open(path, 'w', encoding='utf-8') as f:
            f.write(s)

    return cidr_matches, v4_matches, v6_matches

def main():
    parser = argparse.ArgumentParser(description='Redact IP addresses and CIDRs in text files')
    parser.add_argument('--apply', action='store_true', help='Write changes to files')
    args = parser.parse_args()

    root = os.getcwd()
    summary = {}
    for dirpath, dirs, files in os.walk(root):
        if '.git' in dirpath.split(os.sep):
            continue
        for name in files:
            path = os.path.join(dirpath, name)
            # skip common binary extensions
            if name.lower().endswith(('.png','.jpg','.jpeg','.gif','.ico','.bmp','.pdf','.zip','.tar','.gz','.7z','.exe','.dll','.so','.bin')):
                continue
            if not is_text(path):
                continue
            cidr, v4, v6 = process_file(path, apply_changes=args.apply)
            if cidr + v4 + v6 > 0:
                summary[path] = (cidr, v4, v6)

    for p, (a,b,c) in summary.items():
        print(f'{p}: cidr={a} ipv4={b} ipv6={c}')
    print('Files with matches:', len(summary))
    if not args.apply:
        print('Run with --apply to perform changes (backups saved as <file>.bak).')

if __name__ == '__main__':
    main()
