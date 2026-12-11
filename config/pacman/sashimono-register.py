#!/usr/bin/env python3
"""ビルドのときに記録した「ソフトごとの、入れたファイル」から、pacman の記録(ローカルのデータベース)を作る。

  sashimono-register.py [--root /] [--track DIR] [--dry-run]

段階4のパッケージ管理の第 2 段階(docs/stage4-pacman.md)。ビルドの中で scripts/lfs/track.sh が、
ソフトを 1 つ入れるごとに、そのとき変わったファイルの一覧を /var/lib/sashimono/track/ に書く。
ここでは、その一覧を順に読んで、各ファイルの持ち主を決め、/var/lib/pacman/local/ に、pacman が読む形で書く。
パッケージのファイル(*.pkg.tar.zst)は作らない(中身は、すでにシステムの上にあるため)。記録だけを作る。

持ち主の決め方
  - ファイルとリンクは、最後に書いたソフトのもの(あとで入れ直したら、そちらが持ち主)
  - ディレクトリは、最初に作ったソフトのもの
  - config/pacman/shared-files.txt に書いたパターンに合うもの(いくつものソフトが作り直すキャッシュなど)は、sashimono-base のもの
  - どの記録にもないファイル(設定、ブランディング、サービスの有効化など)も、sashimono-base のもの
  - システムの上に、いまは無いものは、載せない
同じ道具で何度でも作り直せる(pacman の記録は、毎回、初めから作る)。
"""
import argparse
import fnmatch
import glob
import os
import re
import stat
import sys
import time

EXCLUDE_TREES = ["dev", "proc", "sys", "run", "tmp", "mnt", "media", "home", "root", "sources", "lost+found",
                 "var/log", "var/cache", "var/tmp", "var/lib/sashimono", "var/lib/blfs-built", "var/lib/pacman",
                 # カーネルの決まった名前のリンク。13-iso.sh とインストーラーが作り、更新のフックが付け替える。
                 # パッケージに入れると、入れた機械にもうあるリンクとぶつかって、更新が失敗する
                 "boot/vmlinuz", "boot/initrd.img", "boot/vmlinuz.old", "boot/initrd.img.old"]
BASE = "sashimono-base"

# 記録の名前(ステップの名前)が、ソフトの名前と違うもの。キー: 名前を小文字にして記号を除いたもの
ALIAS = {
    "dbus": "dbus", "libelf": "elfutils", "pcre2": "pcre2", "iana-etc": "iana-etc",
    "flitcore": "flit_core", "mpdecimal": "mpdecimal",
    "locales": "glibc", "kernel": "linux", "kernelconfig": "linux", "kernelbuild": "linux",
    "d-bus": "dbus", "procpsng": "procps-ng", "utillinux": "util-linux", "manpages": "man-pages",
}


def norm(s):
    return re.sub(r"[^a-z0-9]", "", s.lower())


def split_tarball(base):
    """tarball の名前(拡張子なし)を、(名前, 版) に分ける。"""
    if base.endswith(".orig"):                       # Debian 形式: fakeroot_1.37.1.1.orig
        base = base[:-5].replace("_", "-", 1)
    m = re.match(r"^(.+)-([0-9v][0-9A-Za-z._+~-]*)$", base)
    if m:
        return m.group(1), m.group(2)
    m = re.match(r"^([A-Za-z]+)(\d[0-9.]*[a-z]?)(?:-src)?$", base)    # tcl8.6.18-src、expect5.45.4、tzdata2026c
    if m:
        return m.group(1), m.group(2)
    return base, None


def load_sources(src_dirs):
    """/sources と /sources/blfs の tarball から、{正規化した名前: (名前, 版)} を作る。"""
    table = {}
    for d in src_dirs:
        for f in sorted(glob.glob(os.path.join(d, "*.tar.*")) + glob.glob(os.path.join(d, "*.tgz"))):
            b = os.path.basename(f)
            b = re.sub(r"\.(tar\.[a-z0-9]+|tgz)$", "", b)
            name, ver = split_tarball(b)
            if ver:
                table.setdefault(norm(name), (name, ver))
    return table


def resolve(step, table):
    """記録の名前から、(パッケージ名, 版) を決める。分からなければ (sashimono-base, None)。"""
    # BLFS の pkg() は「名前-版」で、LFS のステップは chNN-名前(-build、-install など)
    m = re.match(r"^ch\d+-(.+)$", step)
    if m:
        base = re.sub(r"-(build|install|pass-\d)$", "", m.group(1))
        key = norm(base)
        key = norm(ALIAS.get(key, ALIAS.get(base, base)))
        if key in table:
            return table[key]
        cands = sorted((k for k in table if k.startswith(key) and key), key=len)
        return table[cands[0]] if cands else (BASE, None)
    name, ver = split_tarball(step)
    return (name, ver) if ver else (name, "0")


def clean_ver(v):
    v = re.sub(r"^v(?=\d)", "", v)                # GitLab などの tarball の「v1.91.3」は「1.91.3」に
    return re.sub(r"[^0-9A-Za-z._+~]", "_", v)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default="/")
    ap.add_argument("--track")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--base-version", default="0", help="sashimono-base の版(distro.conf の DISTRO_VERSION)")
    ap.add_argument("--shared", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "shared-files.txt"))
    a = ap.parse_args()
    root = os.path.abspath(a.root)
    track = a.track or os.path.join(root, "var/lib/sashimono/track")
    recs = sorted(glob.glob(os.path.join(track, "[0-9]*.list")))
    if not recs:
        sys.exit(f"sashimono-register: {track} に記録がありません(ビルドのときに、記録が取られていません)")
    shared = [l.strip() for l in open(a.shared, encoding="utf-8") if l.strip() and not l.startswith("#")]
    table = load_sources([os.path.join(root, "sources"), os.path.join(root, "sources/blfs")])

    owner = {}        # パス -> (パッケージ名, 版)
    kind = {}         # パス -> f / l / d
    multi = {}        # ファイル -> 持ち主だったパッケージのリスト(違うソフトが上書きしたもの)
    unresolved = set()
    latest = {}       # 名前 -> いちばん後の記録の版(同じツリーで新しい版を作り直したときは、それにまとめる)
    for rec in recs:
        step = re.sub(r"^\d+-", "", os.path.basename(rec)[:-5])
        pkg = resolve(step, table)
        latest[pkg[0]] = pkg[1]
        if pkg[0] == BASE:
            unresolved.add(step)
        for ln in open(rec, encoding="utf-8", errors="replace"):
            ln = ln.rstrip("\n")
            if len(ln) < 3:
                continue
            t, p = ln[0], ln[2:]
            if any(p == e or p.startswith(e + "/") for e in EXCLUDE_TREES):
                continue
            if t == "d":
                if p not in owner:
                    owner[p], kind[p] = pkg, "d"
                continue
            if any(fnmatch.fnmatchcase(p, pat) for pat in shared):
                owner[p], kind[p] = (BASE, None), t
                continue
            prev = owner.get(p)
            if prev and prev[0] != pkg[0] and kind.get(p) != "d":
                multi.setdefault(p, [prev[0]]).append(pkg[0])
            owner[p], kind[p] = pkg, t

    # システムの上にあるものだけにする。記録にないものは sashimono-base へ
    present = {}
    for dp, dn, fn in os.walk(root, topdown=True, followlinks=False):
        rel_dir = os.path.relpath(dp, root)
        rel_dir = "" if rel_dir == "." else rel_dir
        keep = []
        for d in dn:
            rel = f"{rel_dir}/{d}" if rel_dir else d
            full = os.path.join(dp, d)
            if os.path.islink(full):
                present[rel] = "l"
                continue
            present[rel] = "d"
            if not any(rel == e or rel.startswith(e + "/") for e in EXCLUDE_TREES):
                keep.append(d)
        dn[:] = keep
        for f in fn:
            rel = f"{rel_dir}/{f}" if rel_dir else f
            if any(rel == e or rel.startswith(e + "/") for e in EXCLUDE_TREES):
                continue
            present[rel] = "l" if os.path.islink(os.path.join(dp, f)) else "f"

    pkgs = {}         # (名前, 版) -> {"files": [...], "size": n}
    unowned = 0
    for p, t in present.items():
        if any(p == e or p.startswith(e + "/") for e in EXCLUDE_TREES):
            continue
        if p in owner:
            own = owner[p]
            if own[0] != BASE:
                # 古い版の記録にだけ残ったもの(ディレクトリなど)も、新しい版のパッケージに入れる
                # (pacman は同じ名前のパッケージを 2 つ持てない)
                own = (own[0], latest.get(own[0], own[1]))
        else:
            own = (BASE, None)
            unowned += 1
        key = (own[0], own[1] or (a.base_version if own[0] == BASE else "0"))
        ent = pkgs.setdefault(key, {"files": [], "size": 0})
        ent["files"].append(p + "/" if t == "d" else p)
        if t == "f":
            try:
                ent["size"] += os.lstat(os.path.join(root, p)).st_size
            except OSError:
                pass

    # 報告
    nfiles = sum(len(e["files"]) for e in pkgs.values())
    report = [f"記録 {len(recs)} 件、パッケージ {len(pkgs)} 個、ファイルとディレクトリ {nfiles} 個(記録になく sashimono-base に入れたもの {unowned} 個)",
              "", "# 名前を、ソフトに結びつけられなかった記録(sashimono-base に入れた)"] + sorted(unresolved)
    report += ["", "# 別のソフトが上書きしたファイル(最後のものが持ち主。共有のものなら shared-files.txt に足す)"]
    for p, who in sorted(multi.items()):
        report.append(f"{p}: {' -> '.join(who)}")
    rpt = os.path.join(root, "sources/blfs/logs/register-report.txt")
    if not a.dry_run:
        os.makedirs(os.path.dirname(rpt), exist_ok=True)
        open(rpt, "w", encoding="utf-8").write("\n".join(report) + "\n")
    print("\n".join(report[:1]))
    print(f"(詳しい報告: {rpt})" if not a.dry_run else "(dry-run)")
    if a.dry_run:
        return

    # pacman の記録を、初めから作る
    local = os.path.join(root, "var/lib/pacman/local")
    if os.path.isdir(local):
        import shutil
        shutil.rmtree(local)
    os.makedirs(local)
    open(os.path.join(local, "ALPM_DB_VERSION"), "w").write("9\n")
    now = int(time.time())
    for (name, ver), ent in sorted(pkgs.items()):
        v = f"{clean_ver(ver)}-1"
        d = os.path.join(local, f"{name}-{v}")
        os.makedirs(d)
        desc = (f"%NAME%\n{name}\n\n%VERSION%\n{v}\n\n%BASE%\n{name}\n\n"
                f"%DESC%\n{'Sashimono の基本システム(設定とブランディング)' if name == BASE else name}\n\n"
                f"%ARCH%\nx86_64\n\n%BUILDDATE%\n{now}\n\n%INSTALLDATE%\n{now}\n\n"
                f"%PACKAGER%\nSashimono\n\n%SIZE%\n{ent['size']}\n\n")
        open(os.path.join(d, "desc"), "w", encoding="utf-8").write(desc)
        open(os.path.join(d, "files"), "w", encoding="utf-8").write("%FILES%\n" + "\n".join(sorted(ent["files"])) + "\n")
    print(f"=== {len(pkgs)} 個のパッケージを {local} に登録しました ===")


if __name__ == "__main__":
    main()
