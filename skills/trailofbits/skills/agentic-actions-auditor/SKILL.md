---
name: "agentic-actions-auditor"
description: "Audits GitHub Actions workflows for security vulnerabilities in AI agent integrations including Claude Code Action, Gemini CLI, OpenAI Codex, and GitHub AI Inference. Detects attack vectors where attacker-controlled input reaches AI agents running in CI/CD pipelines, including env var intermediary patterns, direct expression injection, dangerous sandbox configurations, and wildcard user allowlists. Use when reviewing workflow files that invoke AI coding agents, auditing CI/CD pipeline security for prompt injection risks, or evaluating agentic action configurations."
slug: "agentic-actions-auditor"
metadata:
  sources:
    -
      kind: "github-dir"
      commit: "a56045e9ae00b3506cacefea0f672aab0a1a6e3c"
      path: "plugins/agentic-actions-auditor/skills/agentic-actions-auditor"
      repo: "trailofbits/skills"
      trackingRef: "main"
      url: "https://github.com/trailofbits/skills.git"
key: "trailofbits/skills/agentic-actions-auditor"
---

