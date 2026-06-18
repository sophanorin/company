---
name: "capacity"
description: "Discovers available Azure OpenAI model capacity across regions and projects. Analyzes quota limits, compares availability, and recommends optimal deployment locations based on capacity requirements. USE FOR: find capacity, check quota, where can I deploy, capacity discovery, best region for capacity, multi-project capacity search, quota analysis, model availability, region comparison, check TPM availability. DO NOT USE FOR: actual deployment (hand off to preset or customize after discovery), quota increase requests (direct user to Azure Portal), listing existing deployments."
slug: "capacity"
metadata:
  sources:
    -
      kind: "github-dir"
      commit: "325091fc44bafebc11330a442af58039248c9f29"
      path: ".github/plugins/azure-skills/skills/microsoft-foundry/models/deploy-model/capacity"
      repo: "microsoft/skills"
      trackingRef: "main"
      url: "https://github.com/microsoft/skills"
key: "microsoft/skills/capacity"
---

