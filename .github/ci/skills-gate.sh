#!/usr/bin/env bash
# Every skill that this site publishes is exactly the one that its security reading names, or nothing is published
# (condition SK1 of cl-3.security-accountant, 30 Dec 2026). Run after build.mjs, on _site: what is checked is what is
# published. Called by .github/workflows/pages.yml, in the job that publishes and that runs nothing from npm, and by
# tools/check.sh. The program is cl-1.skills.conductor's; PyYAML comes by its hash, into a folder of its own.
set -euo pipefail
cd "$(dirname "$0")/../.."
stop() { echo "::error::skills: $1"; exit 1; }
[ -d _site ] || stop "there is no _site: build first"
# The reviewed program, and the public key whose yes counts, byte for byte. A new version of either is a new hash here,
# read by security.
sha256sum --check --quiet --strict <<'HASHES' || stop "skill_check.py or the key of security is not the reviewed one"
97c6c805a258aa6812397ce09d54f57b5d3def0e8803c62dab61f0f334a0b48b  .github/ci/skill_check.py
b3823fb7d0e4c2fbb978668d8e1c9d93862d1036deca45f8b2fd2592a1ee28c4  .github/ci/skills-keys/cl-1.security.semgrep.json
HASHES
# A skill, or a package that could hold one, anywhere else on the site would not be checked, so it stops the run. A ZIP can
# hide behind a picture, so each file is opened, whatever its name.
python3 -I - <<'ELSEWHERE' || stop "outside skills/, where nothing checks it (see the files above)"
import os, sys, zipfile
def fail(e): raise e
bad = []
for d, dirs, files in os.walk("_site", onerror=fail):
    if d == "_site" and "skills" in dirs: dirs.remove("skills")
    for f in (os.path.join(d, n) for n in files):
        if f.lower().endswith((".skill", ".zip", ".tar", ".tgz", ".gz")) or os.path.basename(f).lower() == "skill.md" or zipfile.is_zipfile(f): bad.append(f)
for f in bad: print("  - " + ascii(f))
sys.exit(1 if bad else 0)
ELSEWHERE
if [ ! -e site/skills ] && [ ! -L site/skills ]; then
  [ ! -e _site/skills ] || stop "_site/skills does not come from site/skills"
  echo "No skills yet (site/skills)."; exit 0
fi
[ -d site/skills ] && [ ! -L site/skills ] || stop "site/skills is not a folder"
# upload-pages-artifact leaves these out without a word, so the skill would go out with a part missing.
left=$(find site/skills \( -name .git -o -name .github \) -print -quit)
[ -z "$left" ] || stop "a skill has a folder or file that the upload leaves out: $left"
# The build puts a bar, a chip and ?v= in pages and scripts. A skill goes out as it was read: the source again, byte for byte.
rm -rf _site/skills
cp -RP site/skills _site/skills
diff -r --no-dereference site/skills _site/skills >/dev/null || stop "_site/skills is not the same as site/skills"
v=$(mktemp -d); trap 'rm -rf "$v"' EXIT
python3 -m venv "$v"
"$v/bin/python" -I -m pip install -q --disable-pip-version-check --no-deps --require-hashes --only-binary=:all: -r .github/ci/skills-requirements.txt || stop "PyYAML did not come, or not with its hash"
"$v/bin/python" -I .github/ci/skill_check.py site _site/skills .github/ci/skills-keys || stop "a skill is not as its listing or its security reading says"
