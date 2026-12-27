# Releasing the Open client

[Client](.github/workflows/client.yml) runs on pull requests to main, pushes to main and manual dispatch. It builds production wheels, a Python source distribution, an offline R source package and Linux CLI packages. Fixture builds stay on the runner. The `python-lint` and `r-lint` jobs can be marked as required checks in branch protection.

[Release](.github/workflows/release.yml) runs manually on a version tag whose commit belongs to main. It validates package and Homebrew versions and runs Client on that tag. Each dispatch selects one destination. The default `verify` runs checks only. A push, merge or GitHub release alone does not upload packages to registries.

## Before the first release

- Verify live named-table reads with an approved public Iceberg fixture and check discovery against a publisher example. The synthetic CI suite cannot verify these.
- Check both crate names, the PyPI version, the CRAN version and possible conflicts with `bb`. Review the distribution files and licenses.
- Configure protected GitHub environments for `crates-io`, `pypi` and `github-releases`. Limit them to release tags. Keep the Cargo token in the `crates-io` environment. Configure the existing PyPI project's trusted publisher for `bedrock-bio/bb3`, `release.yml` and environment `pypi`.
- Keep the Cargo workspace, R binding workspace, Python project, R DESCRIPTION, CLI dependency, Homebrew tag and installed examples in sync. Run `python3 .github/scripts/version.py v3.0.0` with Python 3.11 or newer.

## Verify a tag

```sh
gh workflow run release.yml --ref v3.0.0 -f destination=verify
```

Review every platform and the R check logs. R errors fail CI and warnings appear as annotations. Confirm that production distributions contain no fixture routing. For a local Rust rehearsal with the matching DuckDB library configured, run `cargo publish --locked --dry-run -p bedrock-bio -p bedrock-bio-cli`.

## Destinations

Repeat the dispatch with the intended destination after review.

| Destination | Result |
|---|---|
| `crates.io` | Cargo publishes the library and CLI in dependency order using `CARGO_REGISTRY_TOKEN`. Verify the registry state before retrying a partial upload. |
| `PyPI` | The publication job uses OIDC to upload the tested Linux, macOS and Windows abi3 wheels and source distribution from this run. |
| `CRAN candidate` | The summary shows the SHA-256 of the checked R archive. Download the `cran` artifact and review the R logs before the maintainer submits it. |
| `Linux packages` | Attach the tested Debian, RPM and Arch packages and SHA256SUMS to an existing GitHub release for the tag. Existing assets are never overwritten. |

The [Homebrew formula](Formula/bedrock-bio.rb) builds the tagged CLI and installs a private copy of the matching DuckDB library. The client repository itself is the tap. Linux users install the downloaded files with apt, dnf, yum or pacman. No signed Linux package repositories are hosted by this workflow.

## CRAN review

Run a full `R CMD check --as-cran` with a TeX installation before submitting. CI uses `--no-manual`. Verify third-party Rust authorship and copyright information in DESCRIPTION, review the compiled-code warning, and explain the size of the vendored source in the submission comments. Request a size exception if necessary. The [Rust guidance](https://cran.r-project.org/web/packages/using_rust.html) and [repository policy](https://cran.r-project.org/web/packages/policies.html) cover these checks.

Submit the reviewed archive through the [CRAN form](https://CRAN.R-project.org/submit.html). The maintainer must confirm the submission by email. Check the package page after review before announcing availability.
