---
name: "security-ownership-map"
description: "Analyze git repositories to build a security ownership topology (people-to-file), compute bus factor and sensitive-code ownership, and export CSV/JSON for graph databases and visualization. Trigger only when the user explicitly wants a security-oriented ownership or bus-factor analysis grounded in git history (for example: orphaned sensitive code, security maintainers, CODEOWNERS reality checks for risk, sensitive hotspots, or ownership clusters). Do not trigger for general maintainer lists or non-security ownership questions."
slug: "security-ownership-map"
metadata:
  sources:
    -
      kind: "github-dir"
      commit: "b0401f07213a66414d84a65cb50c1d226f99485a"
      path: "skills/.curated/security-ownership-map"
      repo: "openai/skills"
      trackingRef: "main"
      url: "https://github.com/openai/skills.git"
key: "openai/skills/security-ownership-map"
---

