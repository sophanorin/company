---
name: "claude-api"
description: "Build, debug, and optimize Claude API / Anthropic SDK apps. Apps built with this skill should include prompt caching. Also handles migrating existing Claude API code between Claude model versions (4.5 → 4.6, 4.6 → 4.7, retired-model replacements). TRIGGER when: code imports `anthropic`/`@anthropic-ai/sdk`; user asks for the Claude API, Anthropic SDK, or Managed Agents; user adds/modifies/tunes a Claude feature (caching, thinking, compaction, tool use, batch, files, citations, memory) or model (Opus/Sonnet/Haiku) in a file; questions about prompt caching / cache hit rate in an Anthropic SDK project. SKIP: file imports `openai`/other-provider SDK, filename like `*-openai.py`/`*-generic.py`, provider-neutral code, general programming/ML."
slug: "claude-api"
metadata:
  sources:
    -
      kind: "github-dir"
      commit: "690f15cac7f7b4c055c5ab109c79ed9259934081"
      path: "skills/claude-api"
      repo: "anthropics/skills"
      trackingRef: "main"
      url: "https://github.com/anthropics/skills"
key: "anthropics/skills/claude-api"
---

