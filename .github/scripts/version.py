import sys
import tomllib
from pathlib import Path


def version(path):
    manifest = tomllib.loads(Path(path).read_text())
    if "project" in manifest:
        return manifest["project"]["version"]
    return manifest["workspace"]["package"]["version"]


versions = {
    path: version(path)
    for path in ["Cargo.toml", "r/src/rust/Cargo.toml", "python/pyproject.toml"]
}
versions["r/DESCRIPTION"] = next(
    line.split()[1]
    for line in Path("r/DESCRIPTION").read_text().splitlines()
    if line.startswith("Version:")
)
formula = Path("Formula/bedrock-bio.rb").read_text()
if f'tag: "{sys.argv[1]}"' not in formula:
    sys.exit("Homebrew formula tag does not match the release tag")
if any(f"v{v}" != sys.argv[1] for v in versions.values()):
    sys.exit(f"Tag {sys.argv[1]} does not match {versions}")
