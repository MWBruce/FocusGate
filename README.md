# FocusGate

FocusGate is a minimal iOS app foundation. It intentionally contains no feature
components yet and depends on the AppModulesLib source revision for 1.0.0
([commit](https://github.com/MWBruce/AppModulesLib/commit/7a105f68b724f7d60c19c224bd87484d37d5b940))
through Swift Package Manager. The 1.0.0 tag is present locally but is not
published to GitHub, so the dependency is pinned directly to that commit.

## Build and install

Boot an iPhone or iPad simulator, then run:

```sh
./install.sh
```

Run the launch smoke test on an available iPhone simulator with:

```sh
./test.sh
```

The Xcode project is generated from `project.yml` using XcodeGen.
