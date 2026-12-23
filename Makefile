# golangci-lint version; CI pins the same one in .github/workflows/ci.yml.
GOLANGCI_LINT_VERSION ?= 2.16.0
IMAGE ?= ghcr.io/noderings/external-dns-noderings-webhook
VERSION ?= $(shell git describe --tags --always --dirty 2>/dev/null || echo dev)

.PHONY: build test lint image check fmt tidy-check hooks golangci-version

build:
	CGO_ENABLED=0 go build -trimpath -ldflags "-s -w -X main.version=$(VERSION)" -o bin/webhook ./cmd/webhook

test:
	go test -race ./...

# Lint and format check.
lint: golangci-version
	golangci-lint run

# Full local gate, the same commands CI runs.
check: lint tidy-check test

# Rewrites files with gofumpt and goimports.
fmt: golangci-version
	golangci-lint fmt

tidy-check:
	go mod tidy -diff

image:
	docker build --build-arg VERSION=$(VERSION) -t $(IMAGE):$(VERSION) .

# Run once per clone: lint before every push.
hooks:
	git config core.hooksPath .githooks

golangci-version:
	@v=$$(golangci-lint version --short 2>/dev/null) || { echo "golangci-lint is not installed; install v$(GOLANGCI_LINT_VERSION): https://golangci-lint.run/docs/welcome/install/"; exit 1; }; \
	[ "$$v" = "$(GOLANGCI_LINT_VERSION)" ] || { echo "golangci-lint v$(GOLANGCI_LINT_VERSION) is required (the version CI runs), found v$$v"; exit 1; }
