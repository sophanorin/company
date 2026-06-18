---
name: "zeroize-audit"
description: "Detects missing zeroization of sensitive data in source code and identifies zeroization removed by compiler optimizations, with assembly-level analysis, and control-flow verification. Use for auditing C/C++/Rust code handling secrets, keys, passwords, or other sensitive data."
slug: "zeroize-audit"
metadata:
  sources:
    -
      kind: "github-dir"
      commit: "a56045e9ae00b3506cacefea0f672aab0a1a6e3c"
      path: "plugins/zeroize-audit/skills/zeroize-audit"
      repo: "trailofbits/skills"
      trackingRef: "main"
      url: "https://github.com/trailofbits/skills.git"
key: "trailofbits/skills/zeroize-audit"
---

