# RepoGuard AI (NightGuard QA & Auto-PR)

RepoGuard AI is an autonomous agent team built on `@future-agi/omega-core`, `@future-agi/omega-memory`, and `@future-agi/omega-sdk`, powered by Google Gemini 3.5 Flash Lite (free tier, zero extra paid APIs).

## Features

1. **Security & Quality Scanning (`security_scan`)**: Automatically scans the codebase for quality metrics, vulnerabilities, and hardcoded secrets, ensuring compliance with SonarQube Cloud automatic analysis.
2. **Crash-Recovery State Checkpointing (`state_checkpoint`)**: Persists agent execution state and memory checkpoints using Omega memory backend, passing pull-the-plug crash recovery tests.
3. **Auto-PR Evidence Generation (`create_pr_evidence`)**: Packages clean validation proofs and PR artifacts ready to push to `Samratsynth/my-night-shift`.

## Quick Start

```bash
# Install dependencies
npm install

# Run quickstart agent workflow
npm start

# Validate agent spec and framework bundle
npm run validate
npm run framework
```

## SonarQube Cloud & CI Setup

This repository is pre-configured with Omega workflows and framework check gates (`omega.workflow.json`, `omega.framework.json`). Push to `Samratsynth/my-night-shift` to activate automatic analysis.
