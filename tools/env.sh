# Finds Blood and Clang for the other scripts: in ~/.blood or on the PATH.
bloodbit="$PWD"
[ -f "$bloodbit/tools/env.sh" ] || bloodbit="$PWD/bloodbit"
export PATH="$HOME/.blood/bin:$PATH:$HOME/.blood/cmake/bin:$HOME/.blood/ninja/bin"
if [ -z "$BLOOD_CC" ] && [ -x "$HOME/.blood/cc/clang" ]; then export BLOOD_CC="$HOME/.blood/cc/clang"; fi
# The files of macOS that belong to the chosen compiler: an older Xcode cannot read those of newer Command Line Tools ("unknown architecture").
if [ "$(uname)" = Darwin ] && [ -z "$SDKROOT" ]; then SDKROOT=$(xcrun --sdk macosx --show-sdk-path 2>/dev/null) && export SDKROOT || unset SDKROOT; fi
missing=""
command -v blood >/dev/null || missing="$missing blood (sh tools/setup.sh gets it)"
[ -n "$BLOOD_CC" ] || command -v clang >/dev/null || missing="$missing clang"
if [ -n "$missing" ]; then echo "Install first:$missing" >&2; exit 1; fi
