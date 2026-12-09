#!/usr/bin/env bash
set -euo pipefail

# Runs golangci-lint built by the Go this module selects, cached in build/bin
# under a name carrying both versions. A prebuilt release binary breaks once the
# machine's Go is newer than the one it was built with (ENG-1169).
#
# `run` waits for the lock golangci-lint holds in the shared temp directory.

GOLANGCI_LINT_VERSION="v2.15.0"

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
go_version="$(go env GOVERSION)"
bin_dir="${root}/build/bin"
bin="${bin_dir}/golangci-lint-${GOLANGCI_LINT_VERSION}-${go_version}"

if [[ ! -x "${bin}" ]]; then
    echo "Installing golangci-lint ${GOLANGCI_LINT_VERSION} with ${go_version} into build/bin..." >&2
    tmp="$(mktemp -d)"
    trap 'rm -rf "${tmp}"' EXIT
    GOBIN="${tmp}" GOTOOLCHAIN="${go_version}" go install \
        "github.com/golangci/golangci-lint/v2/cmd/golangci-lint@${GOLANGCI_LINT_VERSION}"
    mkdir -p "${bin_dir}"
    rm -f "${bin_dir}"/golangci-lint-v*
    mv "${tmp}/golangci-lint" "${bin}"
    rm -rf "${tmp}"
    trap - EXIT
fi

if [[ "${1:-}" == run ]]; then
    shift
    set -- run --allow-serial-runners "$@"
fi

exec "${bin}" "$@"
