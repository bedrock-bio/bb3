# bb3 CI and releases

All four interfaces use the name `bb3`. See the [installation commands](README.md#install-bb3).

**Current status** — Infra and repository protections are active. The local workflows still need a hosted PR run and registry setup before rollout.

## What runs when

| Event | Lint and validation | Build | Test | Publish |
|---|---|---|---|---|
| Push to a branch other than main, or push a tag | Yes | — | — | — |
| PR into main | Yes | All | Full | — |
| Merge to main | Yes | All | Full | Dev |
| Publish a GitHub prerelease such as `3.0.0-rc.0` | Yes | All | Full | QA |
| Publish a stable GitHub release such as `3.0.0` | Yes | All | Full | Prod |

GitHub requires an up-to-date PR with the individual checks below on main. Run the same full suite on the PR, the merged commit and each published release. A tag alone never publishes. Build the merged commit for dev and the tagged commit for QA and prod. Stable builds need their own tests because their version metadata changes.

## What gets tested

Build each distribution once per run. Cargo repackages the crate on publication, so compare the published checksum with the tested crate. Use **Linux x64, macOS ARM64 and Windows x64** for all four interfaces. Before publishing, run the CLI binary and install each local package in isolation. Check the reported versions.

| Interface | Lint | Build | Install checks | Tests |
|---|---|---|---|---|
| [Python](.github/workflows/python.yml) | Ruff across the repository | One abi3 wheel and one sdist per OS | Install each wheel and import the native module. Build and install each platform’s own sdist. | Run pytest against both the wheel and the sdist on Python 3.11–3.16 on each OS |
| [R](.github/workflows/r.yml) | Air and Jarl | 9 platform-specific binaries | Install the local binary, load bb3 and check its version with testthat | Run testthat against each installed build on R 4.5, 4.6 and R-devel on each OS |
| [Rust](.github/workflows/rust.yml) | rustfmt and workspace Clippy | One crate with library and CLI targets | Install the CLI from the extracted crate on each OS outside the checkout and verify its version | Test the checkout with default and bindings-only features on Rust 1.88.0 and stable Rust on each OS. |
| [CLI](.github/workflows/cli.yml) | ShellCheck for the installer, Rust lint for the binary | Linux and macOS tarballs, Windows ZIP | Extract the build archive and run `bb3 --version` | Run the hosted installer after publication and check the installed version |

The CLI installer, Python wheels and R binaries must work without Rust installed. Cargo builds the Rust library with the consuming project. Running the resulting executable requires no Rust toolchain.

Keep unit tests with their packages and artifact checks in the [smoke workflow](.github/workflows/smoke.yml). Only test distribution through the hosted installer and R package repository after publication.

## Workflows

- [bb3](.github/workflows/bb3.yml) is the entry point for branch and tag pushes, PRs into main and published releases. After all four interfaces pass on main pushes and releases, CI calls [smoke](.github/workflows/smoke.yml) to check local artifacts, then [publish](.github/workflows/publish.yml) for R2 uploads and [verify](.github/workflows/verify.yml) for hosted installation checks. Run [pypi.yml](.github/workflows/pypi.yml) and [cratesio.yml](.github/workflows/cratesio.yml) manually after publication if needed.
- CI resolves all versions in `version`, then calls the four interface workflows. Interface workflows run lint, builds and package tests. R builds and uploads each binary from `r/` with `R CMD INSTALL --build .` and the artifact action. Each matching test job installs that binary and runs testthat. The publish workflow creates the R repository indexes after the smoke checks pass.
- The PR suite has 54 checks including validation, four linters, 16 builds and 33 tests. GitHub prefixes each reusable workflow job with its caller.
- The `tag` ruleset restricts creation of version-like tags to repository administrators. It allows changes and deletions before publication. GitHub’s native release immutability locks the tag and attached assets when a release is published. The ruleset does not restrict who can publish a release against an existing tag.
- Give builds and tests read-only access. After all interfaces pass, grant each publisher only the credentials it needs. Use pinned provider actions and keep steps unnamed.

## Versions and promotion

[Version derivation](.github/workflows/bb3.yml#L37) reads the stable target from `workspace.package.version` in the root `Cargo.toml`. CI computes the environment and all package versions once and passes them to the builds and publishers.

The Rust and CLI builds set the workspace version and run `cargo update --workspace` in their checkouts. Python uses `uv version` and R sets `Version` in DESCRIPTION. The CLI and Rust builds share a version.

| Environment | Rust and CLI | Python | R |
|---|---|---|---|
| Dev | `3.0.1-dev.1` | `3.0.1.dev1` | `3.0.0.9000.1` |
| QA | `3.0.1-rc.0` | `3.0.1rc0` | `3.0.0.9001.0` |
| Prod | `3.0.1` | `3.0.1` | `3.0.1` |

- Dev numbering starts at zero on the first main commit after each stable tag. Before the first release, the initial commit is zero. Each first-parent commit advances the counter by one, including a merge commit. A retry of a push uses the tag history through the commit’s parent so tagging the commit itself does not change its dev version.
- Bump the target in `Cargo.toml` on the first main commit after a stable release to avoid reusing Python and Rust dev versions.
- R dev and QA versions use the nearest first-parent tag without a hyphen, or `2.0.0` before the first stable tag. R appends the zero-based dev counter after `.9000.` or the RC number after `.9001.`. Keep RC numbers increasing until the next stable tag to avoid reusing an R archive path.
- For a prerelease, use `<target>-rc.N` and check the prerelease box. For a stable release, use the exact target. CI checks the tag format and target.
- Before publishing a prerelease, confirm the dev installer checks passed on the chosen main commit. Before publishing stable, confirm the QA installer checks passed for that same commit. CI does not check release history or branch membership.

## Distribution

| Environment | R2 host | Python registry | Rust |
|---|---|---|---|
| Dev | `pkgs-dev.bedrock.bio` | TestPyPI | R2 only |
| QA | `pkgs-qa.bedrock.bio` | PyPI prerelease | R2 and crates.io prerelease |
| Prod | `pkgs.bedrock.bio` | PyPI | R2 and crates.io |

Each R2 host serves immutable releases under `archive/<interface>/<version>/` and current copies under `cli/`, `python/`, `r/` and `rust/`. GitHub release notes can link to those downloads and the qualifying QA run.

- **CLI** — Serve [install.sh](install.sh) and [install.ps1](install.ps1) once per environment at the host root. Default each script to its environment and allow `BB3_REPOSITORY` for tests. Each platform supplies one `archive/cli/<version>/bb3-<platform>` archive and its `.sha256` file. Cargo links DuckDB into the executable. Include the executable and both licenses in the archive. Linux builds run directly on `ubuntu-latest` and may require a newer glibc than older distributions provide. Default installs use the stable filenames under `cli/`. Set `BB3_VERSION` to install from `archive/cli/<version>/` and check the reported version. The checksum detects corruption. It cannot authenticate a compromised host.
- **Python** — Archive all three tested wheels and the Linux-built sdist under `archive/python/<python-version>/` in each environment. Include SHA256SUMS so the PyPI workflow can download and verify the four files by name. No separate R2 package index is needed.
- **Rust** — Archive the tested crate at `archive/rust/<version>/bb3-<version>.crate` on each host. Use crates.io for Cargo installation of QA and production versions.
- **R** — Each R smoke test downloads the matching `r-<OS>-<R version>` artifact, installs the binary directly and loads the package. The `prepare-r` job in the publish workflow indexes each tested binary for upload as `r-repo-<OS>-<R version>`. The publisher merges these repositories. Archive it under `archive/r/<version>/` and promote the same files to `r/`. Windows and macOS use R’s native binary paths. Linux x64 uses Ubuntu-built binary tarballs under `r/linux-x86_64/<R major.minor>/src/contrib`. Linux R detects the installed package from its `Built` metadata. Verify compatibility before advertising additional distributions. We publish no standalone R source tarball.

## Publish and recover

The [publish workflow](.github/workflows/publish.yml) starts only after the CLI binary check and the Python, R and Rust installation jobs pass. All four archive uploads must succeed before any current paths are updated. After promotion, verify installs the CLI, Python wheel and sdist, R binary and Rust crate over HTTPS on all three platforms. Dev pins installs to the archived versions for that commit so a concurrent push cannot change the result. QA and production use the current paths. Each stage can partially succeed, so check individual jobs when recovering a release.

Publishing uses the organization variables `AWS_ACCOUNT_ID`, `AWS_REGION` and `CLOUDFLARE_ACCOUNT_ID`. Infra owns the buckets, domains, publishing roles and secrets.

For R2, omit the GitHub Actions `environment` field. AWS checks the repository and Git ref in the OIDC subject. The dev role trusts main, QA trusts RC tags and prod trusts release tags without a hyphen. CI validates the release tag syntax. The [setup-r2 action](.github/actions/setup-r2/action.yml) uses `id-token: write` and `aws-actions/configure-aws-credentials` to assume `bb3-<environment>-github-iam-role` via OIDC. Its temporary session can read only `bedrock-bio/bb3/<environment>/publish-r2`. After reading the secret, the action replaces the AWS session credentials with masked R2 keys in the job environment, clears the session token and sets the region to `auto`. The publish workflow defines the R2 endpoint, bucket, package versions and permissions once. Every publish job can request an OIDC token. Only the two R2 jobs run setup and retrieve storage credentials. Keep R2 credentials out of GitHub secrets.

Each environment has a separate Cloudflare token with `Workers R2 Storage Bucket Item Write` on its own package bucket. Secrets Manager stores only the derived S3 access key ID and secret access key. CI uses the [AWS CLI](https://developers.cloudflare.com/r2/examples/aws/aws-cli/) and checks public downloads over HTTPS. Wait for the infrastructure apply before switching the workflows.

Each `publish-r2` matrix job uploads the tested packages with `aws s3 cp`. An indefinite [bucket lock](https://developers.cloudflare.com/r2/buckets/bucket-locks/) on `archive/` prevents deletion and overwrites while enabled. Uploads go directly to R2. Reusing an existing key fails even when the bytes match.

Each `publish-latest` job [downloads and promotes](.github/workflows/publish.yml) the archived files. Promotions queue per interface and environment. A late dev build keeps the newer version in place. QA and production reject rollbacks. Publish packages before R indexes or CLI installers. Recursive copies refresh same-size files. Cloudflare caches archives for one year, bypasses the cache for current downloads and sends `Cache-Control: no-cache` on those downloads. After public byte checks, run `aws s3 sync --delete` within the current interface prefix to retire superseded packages. Write the current version to `<interface>/manifest.txt` last. Rerun interrupted promotions to complete the update.

**Registries** — Both workflows download from the versioned archive over HTTPS without AWS credentials. PyPI uploads the archived distributions. Cargo packages the release checkout with the same toolchain and version as the build. Require a byte-for-byte match with the archived crate before requesting the crates.io token.

**Recovery** — For a partial dev upload, advance to the next main commit. For partial QA, publish the next RC and require the verify workflow to pass for that RC. For a partial production archive, issue a new version. If archiving succeeded, rerun only failed promotions. Check the registry for existing files before retrying a manual publication. If artifacts have expired or a public build is defective, issue a new version.

## Remaining rollout work

### Before the first merge

- On the first PR, verify that GitHub reports all 54 checks required by the main ruleset and that a failing matrix job blocks merging.
- Configure [TestPyPI trusted publishing](https://docs.pypi.org/trusted-publishers/creating-a-project-through-oidc/) for `pypi.yml` and the `testpypi` environment. Run it manually on main with the archived dev version.

### Dev verification

- Confirm GitHub OIDC access and the public downloads in a real run. Test a clean CLI install, an upgrade, a pinned install and recovery from an interrupted upload. Install R from the generated repository and Python from TestPyPI. Verify the Python and Rust archives on R2 by digest.

### Before QA and production

- Configure PyPI trusted publishing for `pypi.yml` and the `pypi` environment and establish ownership of `bb3` on crates.io. Arrange the first crate upload and authorize `bedrock-bio/bb3`, `cratesio.yml` and the `crates-io` GitHub environment on crates.io. The workflow uses the [official crates.io authentication action](https://github.com/rust-lang/crates-io-auth-action) for short-lived credentials.
- Exercise public installs and partial-upload recovery with the first RC before publishing stable.
