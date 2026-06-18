---
name: "entry-point-analyzer"
description: "Analyzes smart contract codebases to identify state-changing entry points for security auditing. Detects externally callable functions that modify state, categorizes them by access level (public, admin, role-restricted, contract-only), and generates structured audit reports. Excludes view/pure/read-only functions. Use when auditing smart contracts (Solidity, Vyper, Solana/Rust, Move, TON, CosmWasm) or when asked to find entry points, audit flows, external functions, access control patterns, or privileged operations."
slug: "entry-point-analyzer"
metadata:
  sources:
    -
      kind: "github-dir"
      commit: "a56045e9ae00b3506cacefea0f672aab0a1a6e3c"
      path: "plugins/entry-point-analyzer/skills/entry-point-analyzer"
      repo: "trailofbits/skills"
      trackingRef: "main"
      url: "https://github.com/trailofbits/skills.git"
key: "trailofbits/skills/entry-point-analyzer"
---

