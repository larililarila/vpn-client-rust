#!/bin/sh
# Build the Rust core as a static library for iOS (run from repo root, macOS).
set -e
rustup target add aarch64-apple-ios aarch64-apple-ios-sim
cargo build --release --target aarch64-apple-ios
cargo build --release --target aarch64-apple-ios-sim
mkdir -p ios/VPNClientApp/lib
# Merge device + simulator slices into one fat .a for simpler Xcode linking:
xcrun lipo -create \
  target/aarch64-apple-ios/release/libvpn_client.a \
  target/aarch64-apple-ios-sim/release/libvpn_client.a \
  -output ios/VPNClientApp/lib/libvpn_client.a
echo "OK: ios/VPNClientApp/lib/libvpn_client.a"
