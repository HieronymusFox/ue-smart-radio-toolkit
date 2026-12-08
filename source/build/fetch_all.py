# fetch_all.py: downloads and checks every external source the build scripts and check_changes.py need, into one cache folder, so that each build can then run with --cache <that folder> and no network
"""
    python fetch_all.py --cache <folder> [--local <folder>]... [--git <name>=<clone>]... [--offline] [--list]

Reads every deps_*.json in this folder and the crates.io packages of source/toolkit/Cargo.lock, and puts each source
in the cache under the name the build scripts look for:

  archives, zips, images    <cache>/<last part of the address> (the firmware zip and the wolfSSL archive under the
                            names their scripts use), checked by SHA-256
  an archive checked by its unpacked files ("tree_sha256")     unpacked once and checked by that hash
  git repositories          <cache>/<name>.git, a bare clone holding every pinned commit
  single files ("file")     <cache>/files/<component>/<file name>, checked by SHA-256
  crates.io packages        <cache>/crates/<name>-<version>.crate, checked by the Cargo.lock checksum
  the SiriusXM reference    <cache>/sxm.py (no download address: give it in a --local folder)
  the Toolkit's crates      <cache>/cargo-home, filled by `cargo fetch --locked` (build_toolkit.cmd --cache <folder>)

Each source is taken from the cache when it is already there (CACHED), else from a --local folder (found by file
name) or a --git clone (LOCAL), else downloaded (FETCHED). One line per source, then the count; FAILED lines say
why. --offline never downloads. --list prints what would be fetched and changes nothing.
Exit code 0 only when nothing failed.
"""
import glob
import hashlib
import os
import re
import shutil
import subprocess
import sys
import urllib.request

import common

CRATES = "https://static.crates.io/crates/"
SHARED_CLONE = {"standalone-base-0.7.0": "standalone-base", "standalone-base-0.7.2": "standalone-base"}


def options(argv):
    opts = {"cache": None, "local": [], "git": {}, "offline": False, "list": False}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "--cache":
            opts["cache"] = os.path.abspath(argv[i + 1])
            i += 2
        elif a == "--local":
            opts["local"].append(os.path.abspath(argv[i + 1]))
            i += 2
        elif a == "--git":
            name, _, folder = argv[i + 1].partition("=")
            opts["git"][name] = os.path.abspath(folder)
            i += 2
        elif a in ("--offline", "--list"):
            opts[a[2:]] = True
            i += 1
        else:
            raise common.Failed("unknown option: %s" % a)
    if not opts["cache"]:
        raise common.Failed("--cache <folder> is required")
    return opts


# ---------------------------------------------------------------- what is needed
def needed():
    """[{kind, label, ...}] of every source, one per cache entry, with the deps files that use it."""
    items, by_key = [], {}

    def add(key, item, user):
        if key in by_key:
            old = by_key[key]
            old["users"].add(user)
            old.setdefault("commits", set()).update(item.get("commits", ()))
            old["names"].update(item.get("names", ()))
            return
        item["users"] = {user}
        by_key[key] = item
        items.append(item)

    for path in sorted(glob.glob(os.path.join(common.HERE, "deps_*.json"))):
        user = os.path.basename(path)
        for d in common.load_deps(user):
            kind, name = d["kind"], d["name"]
            if kind == "git":
                clone = SHARED_CLONE.get(name, name)
                add(("git", clone), {"kind": "git", "label": clone, "url": d["url"], "commits": {d["commit"]},
                                     "names": {name, clone}, "target": clone + ".git"}, user)
            elif kind == "image" and d.get("archive_file"):
                add(("file", d["archive_file"]), {"kind": "file", "label": name, "url": d["url"],
                                                  "sha256": d["archive_sha256"], "names": {d["archive_file"]},
                                                  "target": d["archive_file"]}, user)
            elif kind == "image":
                url = d["url"] if not d["url"].endswith("/") else None
                add(("file", d["file"]), {"kind": "file", "label": name, "url": url, "sha256": d["sha256"],
                                          "names": {d["file"]}, "target": d["file"],
                                          "where": d["url"]}, user)
            elif kind in ("archive", "zip") and d.get("sha256"):
                urlname = d["url"].rsplit("/", 1)[1]
                names = {urlname} | {d[k] for k in ("file", "file_name") if d.get(k)}
                add(("file", urlname), {"kind": "file", "label": name, "url": d["url"], "sha256": d["sha256"],
                                        "names": names, "target": urlname}, user)
            elif kind == "archive" and d.get("tree_sha256"):
                urlname = d["url"].rsplit("/", 1)[1]
                add(("file", urlname), {"kind": "tree", "label": name, "url": d["url"], "dep": d,
                                        "names": {urlname}, "target": urlname}, user)
            elif kind == "file":
                for fpath, sha in d["files"].items():
                    base = fpath.rsplit("/", 1)[-1]
                    add(("member", name, fpath), {"kind": "member", "label": "%s %s" % (name, fpath), "url": None,
                                                  "sha256": sha, "names": {base},
                                                  "target": "files/%s/%s" % (name, base),
                                                  "covered": [a["component"] for a in d.get("same_bytes_in", [])],
                                                  "where": d["url"]}, user)
            elif kind == "crates":
                for cname, version, checksum in cargo_lock():
                    crate = "%s-%s.crate" % (cname, version)
                    add(("file", "crates/" + crate), {"kind": "file", "label": "crate " + crate,
                                                      "url": "%s%s/%s" % (CRATES, cname, crate), "sha256": checksum,
                                                      "names": {crate}, "target": "crates/" + crate}, user)
            else:
                add(("unknown", name), {"kind": "unknown", "label": name, "names": set(), "target": ""}, user)
    add(("sxm",), {"kind": "sxm", "label": "sxm-reference (sxm.py of https://github.com/andrew0/SiriusXM)",
                   "names": {"sxm.py", "andrew0_sxm.py"}, "target": "sxm.py"}, "build_helpers.py")
    add(("cargo",), {"kind": "cargo", "label": "toolkit crates (cargo fetch --locked)", "names": set(),
                     "target": "cargo-home"}, "build_toolkit.cmd")
    return items


def cargo_lock():
    text = open(os.path.join(common.SOURCE, "toolkit", "Cargo.lock"), encoding="utf-8").read()
    out = []
    for block in text.split("[[package]]")[1:]:
        get = lambda k: (re.search(r'^%s = "([^"]*)"' % k, block, re.M) or [None, None])[1]
        if get("source") and get("checksum"):
            out.append((get("name"), get("version"), get("checksum")))
    return out


# ---------------------------------------------------------------- getting each
class Index:
    def __init__(self, folders):
        self.files = {}
        for folder in folders:
            for base, dirs, names in os.walk(folder):
                dirs[:] = [d for d in dirs if d != ".git"]
                for n in names:
                    self.files.setdefault(n, []).append(os.path.join(base, n))

    def find(self, names):
        for n in sorted(names):
            for p in self.files.get(n, []):
                yield p


def download(url, target):
    os.makedirs(os.path.dirname(target), exist_ok=True)
    req = urllib.request.Request(url, headers={"User-Agent": "fetch_all"})
    with urllib.request.urlopen(req) as r, open(target + ".part", "wb") as f:
        shutil.copyfileobj(r, f)
    os.replace(target + ".part", target)


def get_file(item, opts, index):
    target = os.path.join(opts["cache"], *item["target"].split("/"))
    want = item["sha256"]
    if os.path.isfile(target) and common.sha256(target) == want:
        return "CACHED", target
    for cand in index.find(item["names"]):
        if common.sha256(cand) == want:
            os.makedirs(os.path.dirname(target), exist_ok=True)
            shutil.copyfile(cand, target)
            return "LOCAL", cand
    if not item.get("url"):
        return "FAILED", "no download address (%s); put %s in a --local folder" % (
            item.get("where", "none recorded"), " or ".join(sorted(item["names"])))
    if opts["offline"]:
        return "FAILED", "not in a --local folder, and --offline (%s)" % item["url"]
    download(item["url"], target)
    got = common.sha256(target)
    if got != want:
        os.remove(target)
        return "FAILED", "%s gave SHA-256 %s, expected %s" % (item["url"], got, want)
    return "FETCHED", item["url"]


def get_tree(item, opts, index):
    import build_images
    target = os.path.join(opts["cache"], item["target"])
    how, where = "CACHED", target
    if not os.path.isfile(target):
        found = next(index.find(item["names"]), None)
        if found:
            os.makedirs(opts["cache"], exist_ok=True)
            shutil.copyfile(found, target)
            how, where = "LOCAL", found
        elif opts["offline"]:
            return "FAILED", "not in a --local folder, and --offline (%s)" % item["url"]
        else:
            download(item["url"], target)
            how, where = "FETCHED", item["url"]
    check = dict(item["dep"], kind="archive", place=".tree_check")
    dest = common.place(check, target, opts["cache"])
    got = build_images.tree_hash(dest)
    shutil.rmtree(dest)
    if got != item["dep"]["tree_sha256"]:
        os.remove(target)
        return "FAILED", "%s: tree SHA-256 %s, expected %s" % (where, got, item["dep"]["tree_sha256"])
    return how, where


def git(*args, check=False):
    env = dict(os.environ, GIT_NO_LAZY_FETCH="1")
    return subprocess.run(["git", "-c", "safe.directory=*"] + list(args), capture_output=True, text=True, env=env,
                          check=check)


def get_git(item, opts, index):
    target = os.path.join(opts["cache"], item["target"])

    def missing():
        return [c for c in sorted(item["commits"]) if git("-C", target, "cat-file", "-e", c + "^{commit}").returncode]

    how, where = "CACHED", target
    if not os.path.isdir(target):
        src = next((opts["git"][n] for n in sorted(item["names"]) if n in opts["git"]), None)
        if src:
            p = git("clone", "--bare", "--quiet", src, target)
            if p.returncode:
                # a partial clone cannot be cloned (objects it never fetched are missing): its git folder is copied
                if os.path.isdir(target):
                    shutil.rmtree(target)
                d = git("-C", src, "rev-parse", "--absolute-git-dir")
                if d.returncode:
                    return "FAILED", "git clone %s: %s" % (src, p.stderr.strip()[-300:])
                shutil.copytree(d.stdout.strip(), target)
                git("-C", target, "config", "core.bare", "true")
                src += " (its git folder copied)"
            how, where = "LOCAL", src
        elif opts["offline"]:
            return "FAILED", "no --git %s=<clone>, and --offline (%s)" % (item["label"], item["url"])
        else:
            p = git("clone", "--bare", "--quiet", item["url"], target)
            if p.returncode:
                return "FAILED", "git clone %s: %s" % (item["url"], p.stderr.strip()[-300:])
            how, where = "FETCHED", item["url"]
    lack = missing()
    if lack and not opts["offline"]:
        for c in lack:
            git("-C", target, "fetch", "--quiet", item["url"], c)
        lack = missing()
        how = "FETCHED" if not lack else how
    if lack:
        return "FAILED", "%s lacks commit %s" % (where, ", ".join(c[:12] for c in lack))
    return how, "%s (%s)" % (where, ", ".join(c[:12] for c in sorted(item["commits"])))


def get_sxm(item, opts, index):
    import build_helpers
    target = os.path.join(opts["cache"], "sxm.py")
    for cand in ([target] if os.path.isfile(target) else []) + list(index.find(item["names"])):
        try:
            with open(cand, encoding="utf-8") as f:
                m = re.search(r"HLS_AES_KEY\s*=\s*base64\.b64decode\('([A-Za-z0-9+/=]+)'\)", f.read())
        except OSError:
            continue
        if m and hashlib.sha256(m.group(1).encode("ascii")).hexdigest() == build_helpers.SXM_KEY_SHA256:
            if cand == target:
                return "CACHED", target
            os.makedirs(opts["cache"], exist_ok=True)
            shutil.copyfile(cand, target)
            return "LOCAL", cand
    return "FAILED", "no download address; put sxm.py (with the stream constant HELPERS.md names) in a --local folder"


def get_cargo(item, opts, index):
    home = os.path.join(opts["cache"], "cargo-home")
    if opts["offline"]:
        return "FAILED", "cargo fetch needs crates.io, and --offline"
    cargo = shutil.which("cargo")
    if not cargo:
        return "FAILED", "cargo is not on PATH (TOOLKIT.md)"
    manifest = os.path.join(common.SOURCE, "toolkit", "Cargo.toml")
    p = subprocess.run([cargo, "fetch", "--locked", "--manifest-path", manifest], capture_output=True, text=True,
                       env=dict(os.environ, CARGO_HOME=home))
    if p.returncode:
        return "FAILED", "cargo fetch: " + (p.stdout + p.stderr).strip()[-300:]
    return "FETCHED", home


def get_member(item, opts, index, results):
    how, where = get_file(dict(item, url=None), opts, index)
    if how != "FAILED":
        return how, where
    ok = [c for c in item["covered"] if results.get(c) not in (None, "FAILED")]
    if ok:
        return "COVERED", "the same bytes are in " + ", ".join(ok)
    return how, where


# ---------------------------------------------------------------- main
def main(opts):
    items = needed()
    if opts["list"]:
        for it in items:
            src = it.get("url") or ("--git %s=<clone>" % it["label"] if it["kind"] == "git" else "no address")
            common.say("WOULD    %-48s %s -> %s  [%s]" % (it["label"], src, it["target"], ", ".join(sorted(it["users"]))))
        common.say("fetch_all: %d sources" % len(items))
        return True
    os.makedirs(opts["cache"], exist_ok=True)
    index = Index(opts["local"])
    counts, results = {}, {}
    for it in sorted(items, key=lambda i: i["kind"] == "member"):     # files that others may cover come last
        try:
            if it["kind"] == "file":
                how, where = get_file(it, opts, index)
            elif it["kind"] == "tree":
                how, where = get_tree(it, opts, index)
            elif it["kind"] == "git":
                how, where = get_git(it, opts, index)
            elif it["kind"] == "member":
                how, where = get_member(it, opts, index, results)
            elif it["kind"] == "sxm":
                how, where = get_sxm(it, opts, index)
            elif it["kind"] == "cargo":
                how, where = get_cargo(it, opts, index)
            else:
                how, where = "FAILED", "unknown kind in %s" % ", ".join(sorted(it["users"]))
        except Exception as e:                         # a download or unpacking error is reported, not fatal
            how, where = "FAILED", "%s: %s" % (type(e).__name__, e)
        for n in it["names"] | {it["label"]}:
            results[n] = how
        counts[how] = counts.get(how, 0) + 1
        common.say("%-8s %s: %s" % (how, it["label"], where))
    common.say("fetch_all: %d sources: %s" % (len(items), ", ".join(
        "%d %s" % (counts.get(k, 0), k) for k in ("FETCHED", "CACHED", "LOCAL", "COVERED", "FAILED"))))
    return not counts.get("FAILED")


if __name__ == "__main__":
    try:
        sys.exit(0 if main(options(sys.argv[1:])) else 1)
    except common.Failed as e:
        common.say("FAILED: %s" % e)
        sys.exit(1)
