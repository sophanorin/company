---
name: "insecure-defaults"
description: "Detects fail-open insecure defaults (hardcoded secrets, weak auth, permissive security) that allow apps to run insecurely in production. Use when auditing security, reviewing config management, or analyzing environment variable handling."
slug: "insecure-defaults"
metadata:
  sources:
    -
      kind: "github-dir"
      commit: "a56045e9ae00b3506cacefea0f672aab0a1a6e3c"
      path: "plugins/insecure-defaults/skills/insecure-defaults"
      repo: "trailofbits/skills"
      trackingRef: "main"
      url: "https://github.com/trailofbits/skills.git"
key: "trailofbits/skills/insecure-defaults"
---

