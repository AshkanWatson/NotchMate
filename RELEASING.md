# Releasing

Pushing a version tag publishes a release. With the [version tags ruleset](CI_CD.md#repository-rulesets), only repository admins can push one. [CI_CD.md](CI_CD.md) explains what the workflow does.

## Choose a version

Use [semantic versioning](https://semver.org):

| Change | Example |
|---|---|
| First stable release | `1.0.0` |
| New functionality | `1.0.0` → `1.1.0` |
| Bug fixes only | `1.1.0` → `1.1.1` |
| Incompatible change, such as dropping a macOS version | `1.1.1` → `2.0.0` |
| Test version, published as a pre-release | `1.2.0-beta.1` |

You don't need to edit the Xcode project: the version comes from the tag.

## Publish

1. Check that CI is green for the latest commit on `main` in
   [Actions](https://github.com/AshkanWatson/NotchMate/actions/workflows/ci.yml).
2. Tag it and push the tag:

   ```bash
   git checkout main
   git pull
   git tag -a v1.2.0 -m "NotchMate 1.2.0"
   git push origin v1.2.0
   ```

3. Follow the [Release workflow](https://github.com/AshkanWatson/NotchMate/actions/workflows/release.yml). When it
   finishes, `NotchMate-1.2.0.dmg` and its `.sha256` file are on the
   [Releases page](https://github.com/AshkanWatson/NotchMate/releases).
4. Check the release: edit the generated notes if needed, then download the DMG on a Mac, install it and open it.

Releases are unsigned until the [signing secrets](CI_CD.md#signing-and-notarization) are added. The release notes
state which kind each one is.

## If something goes wrong

**The workflow failed.** Nothing was published. For a temporary problem, use *Re-run failed jobs*. If the code needs a
fix, commit it, then move the tag, which is safe only because nobody has downloaded that version:

```bash
git push origin :refs/tags/v1.2.0
git tag -d v1.2.0
git tag -a v1.2.0 -m "NotchMate 1.2.0"
git push origin v1.2.0
```

**A published release has a bug.** Publish a new patch version instead of moving its tag.

**The files need rebuilding, for example after adding signing secrets.** Run the Release workflow by hand with the
existing tag. It replaces the files but keeps the release notes, so correct the signing status in them yourself.

## Build one locally

```bash
scripts/build-release.sh 1.2.0
scripts/make-dmg.sh build/NotchMate.app 1.2.0
scripts/verify-dmg.sh --launch dist/NotchMate-1.2.0.dmg 1.2.0
```

Set `SIGNING_IDENTITY` and `DEVELOPMENT_TEAM` to sign with a Developer ID.
