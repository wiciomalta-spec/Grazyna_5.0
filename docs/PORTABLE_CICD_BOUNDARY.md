# PORTABLE-first CI/CD boundary

This repository is a cloud/legacy integration candidate. Its runtime is **not** proven to be the installed GRAZYNA 5.0 PORTABLE on Windows. The canonical PORTABLE project must be inventoried and hash-verified separately before any transfer. No local project contents or hardware credentials were read in this stage.

## Default policy

- READ_ONLY: source inventory, static analysis, tests with synthetic data, and no backend service execution during the compiler check.
- No ECU_WRITE, ECU_FLASH, HARDWARE_IO, REMOTE_EXECUTION, Windows service changes, local deployment or production deployment is authorized by a CI pass.
- A GitHub PASS is evidence for its exact commit and job only; it is not proof of a functioning local bridge, Ollama model, Control Center or verified memory engine.
- The Kubernetes workflow validates on pushes and pull requests. Its deployment job requires a manual dispatch from main with explicit confirmation and successful Kubernetes, frontend and backend gates.
- Other existing workflows have independent deployment paths. Do not merge this candidate before their triggers and permissions are reconciled. This document does not modify those paths.

## CI/CD-02 findings and evidence

- `backend/src/utils/GRAZYNA_LARGE_OBJECT_DIAG.ts` is a historical directory listing, not TypeScript. It references the old project root. Retain the tracked artifact unchanged and exclude only its exact path from the backend compiler. No imports referencing it were found in the other 23 tracked TypeScript files.
- All 23 remaining source files passed static type-syntax parsing in isolation. That is not a successful TypeScript typecheck.
- Backend package scripts `lint`, `test`, and `build` are placeholders. They are not acceptable PASS evidence. The compiler gate executes the locked local TypeScript compiler with `--noEmit` and propagates its actual exit code. Missing dependencies and type errors must not be hidden.
- A missing submodule mapping remains a repository integrity issue; the prior checkout workaround is temporary and uses a read-only token removed immediately after checkout.

## Handoff to PORTABLE

1. Re-establish the approved local MCP bridge and verify the actual root, SYSTEM_MAP hash, gates, runtime version and working baseline.
2. Compare candidate files against local source with exact paths and SHA-256; do not copy this repository wholesale onto the portable installation.
3. Stage only validated, narrowly scoped candidates in the existing quarantine, with tests and rollback evidence. Record the outcome in the existing verified project journal rather than creating a second memory engine.
4. Production, local mutation, hardware access or remote execution requires a separate authorized stage. A successful cloud check does not enable these gates.
