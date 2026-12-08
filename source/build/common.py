# common.py: shared parts of the build scripts in this folder: fetching and checking the public sources, laying them out in the work folder, the compiler's path maps, and the comparison with the released files.
"""
Every build script here works the same way:

  1. The public sources it needs are listed in its deps_<part>.json: an archive with its address and SHA-256, or a
     git repository with its address and commit. fetch() gets each one into a cache folder (or takes it from a folder
     given with --local / --git, after the same check) and place() unpacks it into the work folder.
  2. The work folder has a fixed layout: each source sits at the relative path its "place" names. Some programs
     carry the relative paths of the files they were compiled from (a library's own file names, used in its error
     messages), so the layout is part of the result: a different layout gives a working program with different bytes.
  3. The build compiles into <work>/out and compare() checks every output against expected.sha256.

Only the Python standard library is used.
"""
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tarfile
import urllib.request
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE = os.path.dirname(HERE)          # the repository's source folder
REPO = os.path.dirname(SOURCE)          # the repository


class Failed(Exception):
    pass


def say(text):
    print(text, flush=True)


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def load_deps(name):
    with open(os.path.join(HERE, name), encoding="utf-8") as f:
        return json.load(f)


def options(argv):
    """--work <folder> (required), --cache <folder> (default <work>/cache), --local <folder> (repeatable),
    --git <name>=<folder> (repeatable), --zig <zig executable>, --cmake <cmake executable>, --ninja <ninja executable>,
    and the rest as plain words."""
    opts = {"work": None, "cache": None, "local": [], "git": {}, "zig": "zig", "cmake": "cmake", "ninja": "ninja",
            "words": []}
    i = 0
    while i < len(argv):
        a = argv[i]
        if a in ("--work", "--cache", "--zig", "--cmake", "--ninja"):
            opts[a[2:]] = os.path.abspath(argv[i + 1]) if a in ("--work", "--cache") else argv[i + 1]
            i += 2
        elif a == "--local":
            opts["local"].append(os.path.abspath(argv[i + 1]))
            i += 2
        elif a == "--git":
            name, _, folder = argv[i + 1].partition("=")
            opts["git"][name] = os.path.abspath(folder)
            i += 2
        else:
            opts["words"].append(a)
            i += 1
    if not opts["work"]:
        raise Failed("--work <folder> is required")
    opts["cache"] = opts["cache"] or os.path.join(opts["work"], "cache")
    return opts


def _find_local(filename, folders):
    for folder in folders:
        for base, _dirs, files in os.walk(folder):
            if filename in files:
                yield os.path.join(base, filename)


def fetch(dep, opts):
    """The archive file or the git repository of one dependency, checked. Returns its path."""
    os.makedirs(opts["cache"], exist_ok=True)
    if dep["kind"] == "archive":
        filename = dep["url"].rsplit("/", 1)[1]
        target = os.path.join(opts["cache"], filename)
        if os.path.isfile(target) and sha256(target) == dep["sha256"]:
            return target
        for candidate in _find_local(filename, opts["local"]):
            if sha256(candidate) == dep["sha256"]:
                shutil.copyfile(candidate, target)
                say("FETCH %s: taken from %s" % (dep["name"], candidate))
                return target
        say("FETCH %s: downloading %s" % (dep["name"], dep["url"]))
        with urllib.request.urlopen(dep["url"]) as r, open(target + ".part", "wb") as f:
            shutil.copyfileobj(r, f)
        os.replace(target + ".part", target)
        got = sha256(target)
        if got != dep["sha256"]:
            raise Failed("%s: SHA-256 %s, expected %s" % (filename, got, dep["sha256"]))
        return target
    if dep["kind"] == "git":
        repo = opts["git"].get(dep["name"]) or os.path.join(opts["cache"], dep["name"] + ".git")
        if not os.path.isdir(repo):
            say("FETCH %s: cloning %s" % (dep["name"], dep["url"]))
            subprocess.run(["git", "clone", "--bare", "--quiet", dep["url"], repo], check=True)
        p = subprocess.run(["git", "-C", repo, "cat-file", "-e", dep["commit"] + "^{commit}"], capture_output=True)
        if p.returncode:
            subprocess.run(["git", "-C", repo, "fetch", "--quiet", dep["url"], dep["commit"]], check=True)
        return repo
    raise Failed("unknown kind " + dep["kind"])


def place(dep, source, work):
    """Unpacks one dependency into work/<place>. An archive's single top folder is dropped when "strip" is set."""
    dest = os.path.join(work, *dep["place"].split("/"))
    if os.path.isdir(dest):
        shutil.rmtree(dest)
    os.makedirs(dest)
    if dep["kind"] == "git":
        p = subprocess.run(["git", "-C", source, "archive", "--format=tar", dep["commit"]], capture_output=True, check=True)
        import io
        with tarfile.open(fileobj=io.BytesIO(p.stdout)) as t:
            _extract_tar(t, dest, None)
        return dest
    strip = dep.get("strip")
    if source.endswith(".zip"):
        with zipfile.ZipFile(source) as z:
            for info in z.infolist():
                name = _strip(info.filename, strip)
                if not name or info.is_dir():
                    continue
                out = os.path.join(dest, *name.split("/"))
                os.makedirs(os.path.dirname(out), exist_ok=True)
                with open(out, "wb") as f:
                    f.write(z.read(info))
    else:
        with tarfile.open(source) as t:
            _extract_tar(t, dest, strip)
    return dest


def _strip(name, strip):
    name = name.replace("\\", "/")
    if strip:
        if not name.startswith(strip + "/"):
            return None
        name = name[len(strip) + 1:]
    if name.startswith("/") or ".." in name.split("/"):
        raise Failed("unsafe path in archive: " + name)
    return name


def _extract_tar(t, dest, strip):
    for m in t.getmembers():
        name = _strip(m.name, strip)
        if not name:
            continue
        out = os.path.join(dest, *name.split("/"))
        if m.isdir():
            os.makedirs(out, exist_ok=True)
        elif m.isfile():
            os.makedirs(os.path.dirname(out), exist_ok=True)
            with open(out, "wb") as f:
                f.write(t.extractfile(m).read())
            if m.mode & 0o111:
                os.chmod(out, 0o755)
        # links are not needed by any build here and are skipped


def prepare(deps_file, opts, only=None):
    """Fetches and places every dependency of one deps file (or the names in `only`). Returns {name: folder}."""
    placed = {}
    for dep in load_deps(deps_file):
        if only and dep["name"] not in only:
            continue
        placed[dep["name"]] = place(dep, fetch(dep, opts), opts["work"])
        say("PLACED %s -> %s" % (dep["name"], dep["place"]))
    return placed


def copy_in(src_rel, work_rel, work):
    """A file or folder of this repository copied to a path in the work folder. src_rel is relative to the
    repository's source folder."""
    src = os.path.join(SOURCE, *src_rel.split("/"))
    dst = os.path.join(work, *work_rel.split("/"))
    if os.path.isdir(src):
        if os.path.isdir(dst):
            shutil.rmtree(dst)
        shutil.copytree(src, dst)
    else:
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copyfile(src, dst)
    return dst


def prefix_maps(*folders):
    """Each folder, with backslashes and with forward slashes, mapped to "." for __FILE__ and for debug information,
    so that no path of the computer that builds is compiled in."""
    maps = []
    for f in folders:
        for form in (f, f.replace("\\", "/")):
            for opt in ("-ffile-prefix-map", "-fmacro-prefix-map"):
                m = "%s=%s=." % (opt, form)
                if m not in maps:
                    maps.append(m)
    return maps


def zig_dir(zig):
    path = shutil.which(zig) or zig
    return os.path.dirname(os.path.abspath(path))


def zig_env(work):
    return dict(os.environ, ZIG_LOCAL_CACHE_DIR=os.path.join(work, "zig-cache"),
                ZIG_GLOBAL_CACHE_DIR=os.path.join(work, "zig-cache-global"))


def run(cmd, env=None, cwd=None):
    p = subprocess.run(cmd, env=env, cwd=cwd, capture_output=True, text=True)
    if p.returncode:
        raise Failed("command failed (%d): %s\n%s" % (p.returncode, " ".join(cmd)[:400], (p.stdout + p.stderr)[-4000:]))
    return p.stdout


def compare(outputs):
    """outputs: {name in expected.sha256: built file}. Prints MATCH or DIFFERENT per file; returns True when all match."""
    expected = {}
    with open(os.path.join(HERE, "expected.sha256"), encoding="ascii") as f:
        for line in f:
            if line.strip():
                h, name = line.split(None, 1)
                expected[name.strip()] = h
    ok = True
    for name, path in outputs.items():
        got = sha256(path)
        want = expected.get(name)
        if got == want:
            say("MATCH     %s  %s" % (got, name))
        else:
            say("DIFFERENT %s  %s (released: %s)" % (got, name, want))
            ok = False
    return ok


def main_wrapper(fn):
    try:
        ok = fn(options(sys.argv[1:]))
    except Failed as e:
        say("FAILED: %s" % e)
        return 1
    return 0 if ok else 1
