---
name: "azure-deploy"
description: "Execute Azure deployments for ALREADY-PREPARED applications that have existing .azure/deployment-plan.md and infrastructure files. DO NOT use this skill when the user asks to CREATE a new application — use azure-prepare instead. This skill runs azd up, azd deploy, terraform apply, and az deployment commands with built-in error recovery. Requires .azure/deployment-plan.md from azure-prepare and validated status from azure-validate. WHEN: \"run azd up\", \"run azd deploy\", \"execute deployment\", \"push to production\", \"push to cloud\", \"go live\", \"ship it\", \"bicep deploy\", \"terraform apply\", \"publish to Azure\", \"launch on Azure\". DO NOT USE WHEN: \"create and deploy\", \"build and deploy\", \"create a new app\", \"set up infrastructure\", \"create and deploy to Azure using Terraform\" — use azure-prepare for these."
slug: "azure-deploy"
metadata:
  sources:
    -
      kind: "github-dir"
      commit: "325091fc44bafebc11330a442af58039248c9f29"
      path: ".github/plugins/azure-skills/skills/azure-deploy"
      repo: "microsoft/skills"
      trackingRef: "main"
      url: "https://github.com/microsoft/skills"
key: "microsoft/skills/azure-deploy"
---

