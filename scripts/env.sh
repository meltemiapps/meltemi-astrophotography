# Shared paths. Everything a build writes stays in build/ next to the source, on the same disk as the project.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="$ROOT/build"
export TMPDIR="$BUILD/tmp/" CLANG_MODULE_CACHE_PATH="$BUILD/ModuleCache"
mkdir -p "$BUILD/logs" "$TMPDIR"
XC_PATHS=(-project "$ROOT/SKYatNight.xcodeproj" -derivedDataPath "$BUILD/DerivedData" -clonedSourcePackagesDirPath "$BUILD/SourcePackages")
