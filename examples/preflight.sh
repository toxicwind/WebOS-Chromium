#!/usr/bin/env bash
set -euo pipefail
bazel build //:preflight_amber //:reconcile_gow
