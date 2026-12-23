# external-dns-noderings-webhook

ExternalDNS webhook provider for NodeRings DNS.

## Commands

- `make check`: full gate (lint, `go mod tidy -diff`, `go test -race ./...`). Run before finishing.
- `make lint`: golangci-lint v2.16.0. Format problems are lint findings.
- `make fmt`: fix formatting (gofumpt, goimports).
- One package: `golangci-lint run ./internal/provider` and `go test -race ./internal/provider`
- `make hooks`: enable the pre-push lint hook (once per clone).

`hack/e2e.sh` calls the real NodeRings API and needs `NODERINGS_TOKEN`. Do not run it unless asked.
Unit tests use the in-memory API in `internal/nrdns/nrdnstest`.

## Layout

- No generated Go code.
- `internal/nrdns` is shared with cert-manager-webhook-noderings: a fix there belongs in both
  repositories, so say so in your summary.

## Rules

- Never silence a check (nolint, eslint-disable, noqa, type: ignore, `as any`, rubocop:disable) to get
  green. Fix the cause. A suppression needs the specific rule name and a reason, for example
  `//nolint:gosec // G404: retry jitter needs no cryptographic randomness`.
