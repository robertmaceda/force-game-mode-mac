#!/bin/sh
# Checks game detection, the on/off rules and the crash reset. Does not touch Game Mode.
set -eu
cd "$(dirname "$0")"
mkdir -p build
cat rules.swift rules_test.swift > build/rules_check.swift
swift build/rules_check.swift
