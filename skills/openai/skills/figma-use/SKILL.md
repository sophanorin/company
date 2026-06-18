---
name: "figma-use"
description: "**MANDATORY prerequisite** — you MUST invoke this skill BEFORE every `use_figma` tool call. NEVER call `use_figma` directly without loading this skill first. Skipping it causes common, hard-to-debug failures. Trigger whenever the user wants to perform a write action or a unique read action that requires JavaScript execution in the Figma file context — e.g. create/edit/delete nodes, set up variables or tokens, build components and variants, modify auto-layout or fills, bind variables to properties, or inspect file structure programmatically."
slug: "figma-use"
metadata:
  sources:
    -
      kind: "github-dir"
      commit: "b0401f07213a66414d84a65cb50c1d226f99485a"
      path: "skills/.curated/figma-use"
      repo: "openai/skills"
      trackingRef: "main"
      url: "https://github.com/openai/skills.git"
key: "openai/skills/figma-use"
---

