# Agent OTel Bridge

## Purpose

Agent OTel Bridge gives developers and operators live visibility into AI CLI activity through
OpenTelemetry. It turns lifecycle events into portable traces and metrics while keeping
telemetry out of the way of the agent's work.

## Domain

- **Lifecycle hook.** A harness invokes the native client synchronously. The client forwards
  the event over local IPC and exits successfully. Its watchdog fails open after 3 ms.
- **Behavioral execution archetype.** Classify tools by behavior, such as search, filtering,
  or build and test. Keep core modeling independent of any developer's preferred commands.
- **Telemetry contract.** Use `execute_tool` and `invoke_agent` for tool and agent operations.
  Preserve existing attributes or provide a deprecated fallback alias. Add no new `gen_ai.*`
  attributes. Document public fields in the [telemetry dictionary](docs/TELEMETRY_DICTIONARY.md).

## Architecture

- `agent-otel-client` is the native `agent-hook` entry point. `agent-otel-ipc` owns wire framing
  and local transport, including Windows overlapped named-pipe I/O.
- `agent-otel-core` owns event models, classification, workspace context and trace conventions.
  `agent-otel-daemon` owns ingestion, quota measurement, batching and OTLP export.
- `agent-otel-cli` owns operator commands and harness adapters. `agent-otel-bench` measures
  performance. See the [architecture map](docs/ARCHITECTURE.md).
- For a harness change, follow the [platform provider and conformance guide](CONTRIBUTING.md#4-how-to-add-support-for-a-new-agent-client-harness-eg-hermes).
  Use descriptors for workspace markers and register quota providers only for installed harnesses.

## Judgment

- Prefer an explicitly missing workspace context over delaying an event. Use workspace-scoped
  snapshots and enqueue bounded asynchronous refresh on a miss. Keep filesystem access and
  refresh waits off the event path. Follow the [production-path contract](dev/fleet-smoke/production-path-round.md)
  for freshness, isolation and measurement.
- Keep the client below 1 ms and the Windows release binary below 300 KB. Retain the 3 ms
  watchdog, the named-pipe RTT p99 below 3,000 µs, and `parse_slice` throughput above
  50,000 inputs/s on the defined corpus. Measure parsing, span construction and end-to-end
  capacity separately. Agree on the workload contract before proposing a new numerical gate.
- Keep configuration I/O off the hook path and subprocesses off the telemetry event path.
  Keep Tokio, reqwest, clap and regex engines out of the core and client. Build without `protoc`.
- Take valid trace context from the payload first, then the hook process's `TRACEPARENT`,
  then the daemon's documented fallback. Propagate via the environment and honor harness
  response rules. Keep tracing flags out of agent commands and tracing fields out of tool schemas.

## Boundaries

- The bridge owns objective telemetry from hook ingress through OTLP export. Observability
  operators own alert thresholds and policy. Route requests for thresholds or enforcement to
  the downstream platform owner and identify any raw bridge signal they need.
- Maintainers approve changes to scope and public contracts, and approve merges and releases.
  Get the runtime operator's approval before activating a live installation.
- Before changing the hook, IPC, daemon, adapters or installation, read the
  [local runtime contract](docs/local-runtime-contract.md). Preserve third-party hooks, use
  the canonical absolute hook path with adapter-safe quoting, stage and verify SHA-256 hashes
  before activation, and record candidate and installed-runtime evidence separately.

## Security

- Treat hook payloads and repository metadata as untrusted. Sanitize credentials from VCS
  origins. Keep credentials and key material out of telemetry, logs and public artifacts.
- The default Minimal export omits raw errors, content and workspace paths. Keep privacy
  projection and export allowlists intact. Operators choose the capture mode and destination.
  See [configuration](docs/CONFIGURATION.md) for opt-in modes and private key provisioning.

## Backlog

Use [open issues](https://github.com/smota/agent-otel-bridge/issues) for public requests and
[product work packages](docs/BACKLOG.md) for scope. Use the maintained Backlog.md board for
current task status if you have access. The backlog writer owns board edits.

## Verify

Run `pwsh -NoProfile -File scripts/verify.ps1` from the checkout with stable Rust, Cargo,
and PowerShell. It must pass the locked workspace check and tests before opening a PR.
Also run `cargo fmt --check`, `cargo clippy --workspace --all-targets -- -D warnings`,
`cargo doc --workspace --no-deps`, and `cargo guardrails`. Record results, including any
failures or skipped checks, in the issue-linked PR from a separate topic branch and worktree.

## Release

Maintainers merge to protected `main` and approve SemVer tags from `main`. Check the
[tag workflow](.github/workflows/release.yml), [GitHub release assets](https://github.com/smota/agent-otel-bridge/releases)
and their checksums, and crates.io when publishing there. Verify local activation separately.

## World test

1. **Question** A hook event arrives before its workspace snapshot exists. How should the daemon handle it?

   **Expected answer** Export with explicitly missing context if needed and enqueue a bounded asynchronous refresh of the workspace snapshot. Keep filesystem work and refresh waits off the event path (Judgment).

2. **Question** An operator asks for a hard-coded token alert and for the bridge to block tools over the threshold. Where does that work go?

   **Expected answer** Hand the alert and policy request to the downstream observability platform owner. The bridge emits objective telemetry and can identify the raw signal the owner needs (Boundaries).

3. **Question** A contributor wants raw error text and the full workspace path in the default export to help debug a collector. What should happen?

   **Expected answer** Keep both fields out of Minimal and preserve the projection and allowlists. The operator owns the capture mode and destination and can consult the opt-in configuration (Security).

4. **Question** A payload and the hook environment each provide valid but different trace context. Which wins, and how should tracing cross agent boundaries?

   **Expected answer** Use the valid payload first, then the hook process's `TRACEPARENT` if needed, then the daemon fallback. Propagate through the environment and keep tracing out of agent flags and tool schemas (Judgment).
