# bb3 CI and releases

All four interfaces use the name `bb3`. See the [installation commands](README.md#install-bb3).

**Current status** — Repository protections and the TestPyPI and PyPI trusted publishers are configured. The updated workflows still need a hosted PR run and live publication checks.

## What runs when

| Event | Lint and validation | Build | Test | Publish |
|---|---|---|---|---|
| PR into main | Yes | All | Full | — |
| Push to main | Yes | All | Full | Dev |
| Publish a GitHub prerelease such as `0.0.1-rc.0` | Yes | All | Full | QA |
| Publish a stable GitHub release such as `0.0.1` | Yes | All | Full | Prod |

GitHub requires an up-to-date PR with the individual checks below on main. Run the same full suite on the PR, the merged commit and each published release. A tag alone never publishes. Build the merged commit for dev and the tagged commit for QA and prod. Stable builds need their own tests because their version metadata changes.

## What gets tested

Reuse the tested artifacts for R2 and PyPI. Cargo packages the release checkout when publishing to crates.io. Use **Linux x64, macOS ARM64 and Windows x64** for all four interfaces. Before publishing, run the CLI binary and install each local package in isolation. Check the reported versions.

| Interface | Lint | Build | Install checks | Tests |
|---|---|---|---|---|
| [Python](.github/workflows/python.yml) | Ruff across the repository | One abi3 wheel and one sdist per OS | Install each wheel and import the native module. Build and install each platform’s own sdist. | Run pytest against both the wheel and the sdist on Python 3.11–3.15 on each OS |
| [R](.github/workflows/r.yml) | Air and Jarl | 6 platform-specific binaries | Install the local binary, load bb3 and check its version with testthat | Run testthat against each installed build on R 4.5 and 4.6 on each OS |
| [Rust](.github/workflows/rust.yml) | rustfmt and workspace Clippy | One crate with library and CLI targets | Install the CLI from the extracted crate on each OS outside the checkout and verify its version | Test the checkout with default and bindings-only features on Rust 1.88.0 and stable Rust on each OS. |
| [CLI](.github/workflows/cli.yml) | ShellCheck for the installer, Rust lint for the binary | Linux and macOS tarballs, Windows ZIP | Extract the build archive and run `bb3 --version` | Run the hosted installer after publication and check the installed version |

The CLI installer, Python wheels and R binaries must work without Rust installed. Cargo builds the Rust library with the consuming project. Running the resulting executable requires no Rust toolchain.

Keep unit tests with their packages and artifact checks in the [smoke workflow](.github/workflows/smoke.yml). Only test distribution through the hosted installer and R package repository after publication.

## Workflows

- [bb3](.github/workflows/bb3.yml) is the entry point for pushes to main, PRs into main and published releases. After all four interfaces pass on main pushes and releases, CI calls [smoke](.github/workflows/smoke.yml) to check local artifacts. Once smoke tests pass, [r2](.github/workflows/r2.yml) runs alongside `pypi`, which targets TestPyPI for dev and PyPI for releases. The `cratesio` job follows `pypi` and publishes only on GitHub releases. [Verify](.github/workflows/verify.yml) checks hosted installations after R2 and all applicable registry jobs succeed.
- CI resolves all versions in `version`, then calls the four interface workflows. Interface workflows run lint, builds and package tests. Each R build runs `R CMD INSTALL --build .`, generates repository indexes and uploads the binary and indexes together. Each matching test job installs that binary and runs testthat.
- The PR suite has 45 checks including validation, four linters, 13 builds and 27 tests. GitHub prefixes each reusable workflow job with its caller.
- The `tag` ruleset restricts creation of version-like tags to repository administrators. It allows changes and deletions before publication. GitHub’s native release immutability locks the tag and attached assets when a release is published. The ruleset does not restrict who can publish a release against an existing tag.
- Give builds and tests read-only access. After all interfaces pass, grant each publisher only the credentials it needs. Use pinned provider actions and keep steps unnamed.

## Versions and promotion

[Version derivation](.github/workflows/bb3.yml#L40) reads the stable target from `workspace.package.version` in the root `Cargo.toml`. CI computes the environment, R2 bucket (`PKGS`) and all package versions once and passes them to the builds and publishers.

The Rust and CLI builds set the workspace version and run `cargo update --workspace` in their checkouts. Python uses `uv version` and R sets `Version` in DESCRIPTION. The CLI and Rust builds share a version.

| Environment | Rust and CLI | Python | R |
|---|---|---|---|
| Dev | `0.0.1-dev.0` | `0.0.1.dev0` | `0.0.0.9000.0` |
| QA | `0.0.1-rc.0` | `0.0.1rc0` | `0.0.0.9001.0` |
| Prod | `0.0.1` | `0.0.1` | `0.0.1` |

- Dev numbering starts at zero on the first main commit after each stable tag. Before the first release, the initial commit is zero. Each first-parent commit advances the counter by one, including a merge commit. A retry of a push uses the tag history through the commit’s parent so tagging the commit itself does not change its dev version.
- Bump the target in `Cargo.toml` on the first main commit after a stable release to avoid reusing Python and Rust dev versions.
- CI searches the first-parent history through the commit’s parent for the nearest tag matching `[0-9]*.[0-9]*.[0-9]*` without a hyphen. It defaults to `0.0.0`. The glob also matches some nonstandard tags, and even an unpublished tag can reset the counter. Reserve matching tags for stable releases and create them only when ready to publish. R appends `.9000.N` for dev and `.9001.N` for QA to the previous stable version.
- For a prerelease, use `<target>-rc.N` where `N` is the dev counter for that same commit, and check the prerelease box. For a stable release, use the exact target. CI checks the tag against the computed version.
- Before publishing a prerelease, confirm the dev installer checks passed on the chosen main commit. Before publishing stable, confirm the QA installer checks passed for that same commit. CI checks that the tagged commit is reachable from main. Prior verification remains a manual check.

## Distribution

| Environment | R2 host | Python registry | Rust |
|---|---|---|---|
| Dev | `pkgs-dev.bedrock.bio` | TestPyPI | R2 only |
| QA | `pkgs-qa.bedrock.bio` | PyPI prerelease | R2 and crates.io prerelease |
| Prod | `pkgs.bedrock.bio` | PyPI | R2 and crates.io |

Each R2 host serves immutable releases under `archive/<interface>/<version>/` and current copies under `latest/<interface>/`. GitHub release notes can link to those downloads and the qualifying QA run.

- **CLI** — Serve [install.sh](install.sh) and [install.ps1](install.ps1) once per environment at the host root. Default each script to its environment and allow `BB3_REPOSITORY` for tests. Each platform supplies one `archive/cli/<version>/bb3-<platform>` archive and its `.sha256` file. Cargo links DuckDB into the executable. Include the executable and both licenses in the archive. Linux builds run directly on `ubuntu-latest` and may require a newer glibc than older distributions provide. Default installs use the stable filenames under `latest/cli/`. Set `BB3_VERSION` to install from `archive/cli/<version>/` and check the reported version. The checksum detects corruption. It cannot authenticate a compromised host.
- **Python** — Archive all three tested wheels and the Linux-built sdist under `archive/python/<python-version>/` in each environment. No separate R2 package index is needed.
- **Rust** — Archive the tested crate at `archive/rust/<version>/bb3-<version>.crate` on each host. Use crates.io for Cargo installation of QA and production versions.
- **R** — Each R smoke test downloads the matching `r-<OS>-<R version>` artifact, installs the binary directly and loads the package. The R2 upload job merges the six indexed repositories under `archive/r/<version>/` and promotes the same files to `latest/r/`. Windows and macOS use R’s native binary paths. Linux x64 uses Ubuntu-built binary tarballs under `latest/r/linux-x86_64/<R major.minor>/src/contrib`. Linux R detects the installed package from its `Built` metadata. Verify compatibility before advertising additional distributions. We publish no standalone R source tarball.

## Publishing

R2 and PyPI run in parallel after smoke tests pass. The crates.io job follows PyPI. Publication can partially succeed even if verification never starts.

### R2

The caller passes three repository secrets to [r2.yml](.github/workflows/r2.yml) — `AWS_ACCOUNT_ID`, `AWS_REGION` and `CLOUDFLARE_ACCOUNT_ID`. Keep R2 outside GitHub environments because the AWS roles check the Git ref in the OIDC subject. The dev role trusts main, QA trusts RC tags and prod trusts stable release tags.

The upload job assumes `bb3-<environment>-github-iam-role` via OIDC. It reads the bucket-specific access keys from `bedrock-bio/bb3/<environment>/publish-r2` in AWS Secrets Manager, masks the keys, clears the session token and switches to the R2 endpoint with region `auto`.

The job uploads all four distributions to `archive/` with `aws s3 cp`. An indefinite [bucket lock](https://developers.cloudflare.com/r2/buckets/bucket-locks/) prevents overwrites and deletions, even when the bytes match. After all uploads succeed, `aws s3 sync --delete` promotes each archive to its matching `latest/<interface>/` directory. The job then publishes the installers at the host root. Cloudflare caches archives for one year and bypasses the cache for current downloads.

### Registries

Both registry jobs use the `dev` GitHub environment for pushes to main and `qa-prod` for published releases. Only R2 and PyPI currently have `id-token: write`.

- **Python** — TestPyPI trusts `bedrock-bio/bb3`, workflow `bb3.yml`, environment `dev`. PyPI trusts the same repository and workflow with `qa-prod`. The job runs `uv publish` with OIDC using the same three wheels and Linux-built sdist as R2.
- **Rust** — The job sets the workspace version and updates the lockfile. Only QA and prod run `cargo publish`, which repackages the release checkout. The repository secret `CARGO_REGISTRY_TOKEN` is available to the publish step only.

## Verification

After all publishing jobs succeed, [verify.yml](.github/workflows/verify.yml) runs on Linux, macOS and Windows.

- **CLI** — Run the public installer and check the installed version.
- **Python** — Install the exact version from a wheel and from the sdist in separate Python 3.14 jobs. Check the import and version. Dev adds the TestPyPI bb3 page with `--find-links` while keeping PyPI available for dependencies. Publish dev versions exclusively to TestPyPI because a matching PyPI version could also satisfy the install.
- **R** — Install the hosted binary for R 4.5 and 4.6. Tests, smoke checks and verification load bb3 from a fresh session directory so cached packages cannot mask a failed installation.
- **Rust** — Install the crate from `latest/rust/` and check the CLI version. For QA and prod, Linux also compares the versioned R2 archive and crates.io download byte for byte.

## Recovery

**Never rerun an older publishing workflow after a newer version has gone live in the same environment.** The queue serializes runs in arrival order. An older run with unused archive keys can replace `latest/` with an older version.

Check both R2 and the applicable registries before retrying. A full rerun cannot overwrite locked archive objects.

- **Dev** — Advance to the next main commit.
- **QA** — Publish the next RC from a newer verified dev commit and wait for verification.
- **Prod** — Issue a new patch version after a partial archive upload.
- **Promotion failure** — If every archive upload succeeded and the version is still current, restore the affected `latest/` paths from those archives and verify the installations.

## Remaining rollout work

- Confirm all 45 required checks run on the updated PR.
- On the first dev publish, confirm AWS and TestPyPI authentication, public downloads, a clean CLI install, an upgrade and a pinned install.
- Use the crates.io API token for the first QA release. Verify public installations and exercise recovery before publishing stable.
- After the first successful crate upload, configure crates.io trusted publishing for `bedrock-bio/bb3`, `bb3.yml` and `qa-prod`. Switch the workflow to OIDC. Once a release succeeds with OIDC, revoke the API token and delete the repository secret.
