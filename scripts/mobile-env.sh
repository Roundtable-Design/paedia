# Source from your shell: source scripts/mobile-env.sh
# Paths for this Mac (roundtableopenclaw) — not Homebrew/Android Studio.

export JAVA_HOME="${JAVA_HOME:-/Users/roundtableopenclaw/.local/jdk-17/Contents/Home}"
export ANDROID_HOME="${ANDROID_HOME:-/Users/roundtableopenclaw/Android/sdk}"
export PATH="/Users/roundtableopenclaw/flutter/bin:$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"

# CocoaPods (gem --user-install, Ruby 2.6 compatible)
export PATH="$HOME/.gem/ruby/2.6.0/bin:$PATH"
