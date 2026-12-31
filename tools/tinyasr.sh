#!/bin/zsh
# Build the TinyASR and TinyLID C APIs and bundle their offline models.
set -euo pipefail
resources=${1:?Pass the app Resources directory}
resources=${resources:a}/TinyASR
cd "${0:A:h:h}"

revision=c2e03f26442ab2e4b9e14c3919a85eede2f86d84
cache="$PWD/build/tinyasr"
src="$cache/$revision"
models=(vi.tzf en-es-it-pt.tzf silero_vad.onnx tinypar.tpar tinylid.bin)

if ! command -v cargo >/dev/null; then
  export PATH="$HOME/.cargo/bin:$HOME/.rustup/toolchains/stable-aarch64-apple-darwin/bin:$PATH"
fi
if ! command -v cargo >/dev/null; then
  echo 'Building TinyASR requires a current Rust toolchain (cargo). See https://rustup.rs/' >&2
  exit 1
fi

mkdir -p "$cache" "$resources"
if [[ ! -d "$src" ]]; then
  # Skip the other 1.3 GB of model files. Fetch code and weights from one pinned Git tree.
  tmp=$(mktemp -d "$cache/fetch.XXXXXXXX")
  trap 'rm -rf "$tmp"' EXIT
  (
    cd "$tmp"
    git init -q
    git remote add origin https://github.com/dkaraush/tinyasr.git
    git fetch --quiet --depth=1 --filter=blob:none origin "$revision"
    paths=(/Cargo.toml /LICENSE /include/ /src/)
    for model in "${models[@]}"; do paths+=("/models/$model.gz"); done
    git sparse-checkout set --no-cone "${paths[@]}"
    git checkout --quiet --detach "$revision"
  )
  mv "$tmp" "$src"
fi

if [[ $(git -C "$src" rev-parse HEAD) != "$revision" ]] || ! git -C "$src" diff --quiet HEAD --; then
  echo "Unexpected TinyASR source changes. Remove $src to fetch it again." >&2
  exit 1
fi
# An existing sparse checkout at this revision may predate language detection.
missing=()
for model in "${models[@]}"; do
  [[ -f "$src/models/$model.gz" ]] || missing+=("/models/$model.gz")
done
if (( ${#missing[@]} )); then
  git -C "$src" sparse-checkout add "${missing[@]}"
fi
cargo build --offline --release --features c-api --manifest-path "$src/Cargo.toml" --target-dir "$cache/target"
cp -p "$cache/target/release/libtinyasr.a" "$cache/"
mkdir -p "$cache/include"
cp -p "$src/include/tinylid.h" "$cache/include/"
# The app and tests may import this header concurrently. Publish it atomically
# and leave the timestamp alone when another build has already prepared it.
header=$(mktemp "$cache/include/.tinyasr.XXXXXXXX")
cat "$src/include/tinyasr.h" > "$header"
printf '\n#include "tinylid.h"\n' >> "$header"
if cmp -s "$header" "$cache/include/tinyasr.h"; then
  rm "$header"
else
  mv "$header" "$cache/include/tinyasr.h"
fi
for model in "${models[@]}"; do
  gzip -dc "$src/models/$model.gz" > "$resources/$model"
  [[ -s "$resources/$model" ]] || { echo "Empty TinyASR model: $model" >&2; exit 1; }
done
cp "$src/LICENSE" "$resources/LICENSE-TinyASR.txt"
cp tools/tinyasr-notices.txt "$resources/NOTICE.txt"
