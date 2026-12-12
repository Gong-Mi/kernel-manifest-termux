#!/data/data/com.termux/files/usr/bin/bash
# Bootstrap an AOSP common-android16-6.12 Kleaf workspace on native Termux (aarch64).
# Usage:
#   mkdir -p ~/ack-android16-termux && cd ~/ack-android16-termux
#   bash /path/to/bootstrap-termux.sh [--install-deps] [--sync]
set -euo pipefail

P=${PREFIX:-/data/data/com.termux/files/usr}
MANIFEST_URL=${MANIFEST_URL:-https://github.com/Gong-Mi/kernel-manifest-termux}
MANIFEST_BRANCH=${MANIFEST_BRANCH:-common-android16-6.12-aarch64-termux}
INSTALL_DEPS=0
DO_SYNC=0
for arg in "$@"; do
  case "$arg" in
    --install-deps) INSTALL_DEPS=1 ;;
    --sync) DO_SYNC=1 ;;
    *) printf 'Unknown option: %s\n' "$arg" >&2; exit 2 ;;
  esac
done

[ -n "${PREFIX:-}" ] || { echo "This script must run inside Termux." >&2; exit 1; }
[ "$(uname -m)" = "aarch64" ] || { echo "Only aarch64 Termux is supported." >&2; exit 1; }

if [ "$INSTALL_DEPS" = 1 ]; then
  pkg install -y tur-repo
  pkg install -y repo git python clang make patch openjdk-21 bazel8 dwarves rust-bindgen \
    dtc bc bison flex m4 openssl-tool lz4 xz-utils zip unzip libarchive termux-exec
fi

missing=()
for cmd in repo git python3 clang make patch java; do
  command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
done
[ -x "$P/bin/bazel-8.9.0" ] || [ -x "$P/bin/bazel" ] || missing+=("bazel8 (TUR)")
for cmd in pahole bindgen dtc bc bison flex m4 openssl lz4 xz; do
  command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
done
if [ "${#missing[@]}" -gt 0 ]; then
  printf 'Missing Termux tools: %s\nRun with --install-deps first.\n' "${missing[*]}" >&2
  exit 1
fi

llvm_ver=$(dpkg-query -W -f='${Version}' llvm-rust-system 2>/dev/null || true)
case "$llvm_ver" in
  24.0.0git+rust1.102.0*) ;;
  *)
    cat >&2 <<EOF
llvm-rust-system 24.0.0git+rust1.102.0+mold3.0.0-24 is required (found: ${llvm_ver:-none}).
Install it from:
  https://github.com/Gong-Mi/termux-llvm-rust-mold
EOF
    exit 1
    ;;
esac

if [ ! -x "$P/bin/depmod" ] || [ ! -x "$P/bin/modinfo" ]; then
  cat >&2 <<EOF
Native kmod (depmod / modinfo) is required. Install kmod_34.2-1_aarch64.deb from:
  https://github.com/Gong-Mi/termux-llvm-rust-mold/releases/tag/kmod-34.2-1
EOF
  exit 1
fi

if [ ! -d .repo ]; then
  echo "=== repo init: $MANIFEST_URL ($MANIFEST_BRANCH) ==="
  repo init -u "$MANIFEST_URL" -b "$MANIFEST_BRANCH" --no-repo-verify
fi

# Upstream repo's ssh.py checks only existence of /tmp, not writability; Android's
# /tmp exists (shell:shell 771) but is not writable by Termux.
if [ -e /tmp ] && [ ! -w /tmp ] && [ -f .repo/repo/ssh.py ]; then
  python3 - <<'PY'
from pathlib import Path
p = Path(".repo/repo/ssh.py")
s = p.read_text()
old = "            if not os.path.exists(tmp_dir):\n"
if old in s:
    p.write_text(s.replace(old, "            if not os.path.isdir(tmp_dir) or not os.access(tmp_dir, os.W_OK):\n"))
    print("Patched .repo/repo/ssh.py for non-writable Android /tmp")
PY
fi

if [ "$DO_SYNC" = 1 ]; then
  echo "=== repo sync ==="
  synced=0
  for attempt in 1 2 3 4 5; do
    if repo sync -j"${SYNC_JOBS:-1}" --no-tags --force-sync; then
      synced=1
      break
    fi
    printf 'repo sync attempt %d failed; retrying in 3s...\n' "$attempt" >&2
    sleep 3
  done
  [ "$synced" = 1 ] || { echo "repo sync failed after 5 attempts" >&2; exit 1; }
  echo "=== staging Termux host providers ==="
  python3 build/kernel/kleaf/termux/setup_host.py
  cat <<EOF

Workspace ready. Build the GKI kernel and distribution with:
  build/kernel/kleaf/termux/bazel.sh build //common:kernel_aarch64
  build/kernel/kleaf/termux/bazel.sh run //common:kernel_aarch64_dist -- --destdir="$PWD/dist"
EOF
else
  echo "Initialized. Run 'repo sync -j4 --no-tags' then 'python3 build/kernel/kleaf/termux/setup_host.py' (or re-run with --sync)."
fi
