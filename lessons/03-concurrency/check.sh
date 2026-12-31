#!/usr/bin/env bash
# Run the tests that wait in virtual time. They need Blood's virtual machine.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
blood test . --engine vm --tag vm
