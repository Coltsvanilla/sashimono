#!/usr/bin/env python3
"""LFS/BLFS のセキュリティ助言(https://www.linuxfromscratch.org/advisories/)から、
このディストロに入っているパッケージに関するものを拾い出す。標準ライブラリだけで動く。

  python3 tools/check-advisories.py                       入っているパッケージの助言を、新しい順に表示
  python3 tools/check-advisories.py --since 2026-11-01    その日以降のものだけ
  python3 tools/check-advisories.py --min-severity High   重大度が High 以上だけ
  python3 tools/check-advisories.py --markdown            docs/advisories.md に書き出す
  python3 tools/check-advisories.py --file page.html      保存した助言のページから読む(通信しない)

「入っているパッケージ」は docs/licenses.tsv(tools/license-scan.sh が作る名前と版の一覧)から読む。
一覧に出る助言は、「その名前のパッケージについて、LFS/BLFS が助言を出した」ということだけを示す。
助言の一覧には「どの版で直ったか」が載っていないので、入っている版が直った版かどうかは、
ID の詳しい内容(助言のページで、パッケージ名で検索する)と、docs/licenses.tsv の版を見て、人が判断する。
LFS の本は、助言が出ると、直った版に差し替わる。だから、本が出た(版 13.1 の)後に集めたソースなら、
古い日付の助言はたいてい直っている。基準は --since で決める。

通信するのは、助言のページへの POST 1 回だけ(パッケージの名前や、利用者の情報は送らない)。
"""
import argparse
import datetime
import html
import os
import re
import sys
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
URL = "https://www.linuxfromscratch.org/advisories/index.php"
SEVERITY = {"Low": 0, "Medium": 1, "High": 2, "Critical": 3}
# 助言の名前と、ソースの名前が違うもの(助言の名前は小文字にして引く)
ALIAS = {
    "linux-kernel": "linux", "kernel": "linux", "glib2": "glib", "gtk3": "gtk", "gtk4": "gtk", "gtk2": "gtk",
    "python3": "python", "libjpeg-turbo": "libjpeg-turbo", "openssh": "openssh", "xorg-server": "xorg-server",
    "networkmanager": "networkmanager", "tzdata": "tzdata2026f", "tcl": "tcl8.6.18-src", "expect": "expect5.45.4",
    "pcre2": "pcre2", "libxml2": "libxml2", "xz": "xz", "xz-utils": "xz",
}


def norm(s):
    return re.sub(r"[^a-z0-9]", "", s.lower())


def fetch(release):
    data = urllib.parse.urlencode({"stype": "Book", "release": release, "submit": "Search"}).encode()
    req = urllib.request.Request(URL, data=data, headers={"User-Agent": "sashimono-check-advisories"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return r.read().decode("utf-8", "replace")


def parse(page):
    rows = re.findall(r"<tr><td>(sa-[^<]+)</td>\s*<td>([^<]*)</td>\s*<td>([^<]*)</td>\s*<td>([^<]*)</td></tr>", page)
    return [(html.unescape(i).strip(), html.unescape(p).strip(), d.strip(), s.strip()) for i, p, d, s in rows]


def installed(tsv):
    pk = {}
    with open(tsv, encoding="utf-8") as f:
        for ln in f:
            c = ln.rstrip("\n").split("\t")
            if len(c) >= 2:
                pk[norm(c[0])] = (c[0], c[1])
    return pk


def main():
    ap = argparse.ArgumentParser(description="入っているパッケージの、LFS/BLFS のセキュリティ助言")
    ap.add_argument("--release", default="13.1", help="LFS/BLFS の版(既定: 13.1)")
    ap.add_argument("--since", help="この日付(YYYY-MM-DD)以降のものだけ")
    ap.add_argument("--min-severity", choices=list(SEVERITY), default="Low")
    ap.add_argument("--tsv", default=os.path.join(REPO, "docs", "licenses.tsv"))
    ap.add_argument("--file", help="保存した助言のページ(通信しない)")
    ap.add_argument("--markdown", action="store_true", help="docs/advisories.md に書き出す")
    a = ap.parse_args()

    page = open(a.file, encoding="utf-8").read() if a.file else fetch(a.release)
    rows = parse(page)
    if not rows:
        sys.exit("check-advisories: 助言の表が読めませんでした(ページの形が変わったかもしれません)")
    pk = installed(a.tsv)

    hit, other = [], set()
    for i, p, d, s in rows:
        key = norm(ALIAS.get(p.lower(), p))
        if a.since and d < a.since:
            continue
        if SEVERITY.get(s, 0) < SEVERITY[a.min_severity]:
            continue
        if key in pk:
            hit.append((i, pk[key][0], pk[key][1], d, s))
        else:
            other.add(p)
    hit.sort(key=lambda r: (r[3], r[0]), reverse=True)

    lines = []
    for i, name, ver, d, s in hit:
        lines.append((i, name, ver, d, s))

    if a.markdown:
        out = os.path.join(REPO, "docs", "advisories.md")
        with open(out, "w", encoding="utf-8", newline="\n") as f:
            f.write(f"# 入っているパッケージの、セキュリティ助言(LFS/BLFS {a.release})\n\n")
            f.write("`python3 tools/check-advisories.py --markdown` が作る。助言の一覧は <https://www.linuxfromscratch.org/advisories/> から取る。\n\n")
            cond = [f"対象: 版 {a.release}"]
            if a.since:
                cond.append(f"{a.since} 以降")
            if a.min_severity != "Low":
                cond.append(f"重大度 {a.min_severity} 以上")
            f.write(f"作成日: {datetime.date.today()}。条件: " + "、".join(cond) + f"。助言の全体 {len(rows)} 件のうち、入っているパッケージのものは {len(hit)} 件。\n\n")
            f.write("入っている版は docs/licenses.tsv の版。助言の一覧には「直った版」が載っていないので、"
                    "直っているかは、助言のページでパッケージ名を検索して、人が確かめる。\n\n")
            f.write("| ID | パッケージ | 入っている版 | 日付 | 重大度 |\n|---|---|---|---|---|\n")
            for i, name, ver, d, s in lines:
                f.write(f"| {i} | {name} | {ver} | {d} | {s} |\n")
        print(f"{len(hit)} 件を {out} に書きました")
        return

    print(f"助言 {len(rows)} 件のうち、入っているパッケージのものは {len(hit)} 件"
          f"(入っていないパッケージのもの: {len({o for o in other})} 種類)")
    print(f"{'ID':<14} {'パッケージ':<16} {'入っている版':<16} {'日付':<11} 重大度")
    for i, name, ver, d, s in lines:
        print(f"{i:<14} {name:<16} {ver:<16} {d:<11} {s}")


if __name__ == "__main__":
    main()
