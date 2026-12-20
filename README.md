# ViaBackwards with 1.8 client tick ends

[ViaBackwards](https://github.com/ViaVersion/ViaBackwards) plus a small patch set, kept as patches on top of upstream and rebuilt
automatically. Layout and workflow follow [Essentials-Folia](https://github.com/Euphillya/Essentials-Folia): a `patches/` folder of
`git format-patch` files, a git-ignored working clone of upstream, and a GitHub Actions job that applies the patches, builds and
publishes the jar as a release.

## Usage

Needs git and a JDK (upstream builds with 17; Gradle provisions toolchains itself).

```sh
./build.sh            # clone upstream into upstream/ (default branch), git am patches/*, ./gradlew build, jar in dist/
./build.sh apply      # only clone/fetch + apply; exits 1 and leaves upstream/ on the plain base if a patch does not apply
./build.sh build      # only build the already patched upstream/
UPSTREAM_REF=3dc2886c ./build.sh   # patch a specific upstream commit, tag or origin/<branch>
```

Editing a patch: `./build.sh apply`, commit your change in `upstream/` on branch `patched` (amend or add commits),
then `./build.sh rebuild-patches` regenerates `patches/` from the commits on top of the base that `apply` used.

Patches use fully qualified class names instead of adding imports, to avoid conflicts with upstream import changes.

When upstream changes conflict with a patch, `apply` fails. Apply by hand in `upstream/` (`git am --3way ../patches/*.patch`),
resolve, `git am --continue`, then `./build.sh rebuild-patches`.
