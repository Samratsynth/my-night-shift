import { EchoModelProvider, OmegaRuntime, ProviderRegistry, SkillRegistry, ToolRegistry, type AgentSpec } from "@future-agi/omega-core";
import agentJson from "./omega.agent.json" with { type: "json" };
import { repoguardTools } from "./tools.js";
import { scaffoldSkills } from "./skills.js";

const agent = agentJson as AgentSpec;
const providers = new ProviderRegistry().register(new EchoModelProvider());
const tools = new ToolRegistry();
for (const tool of repoguardTools) {
  tools.register(tool);
}
const skills = new SkillRegistry();
for (const skill of scaffoldSkills) {
  skills.register(skill);
}
const runtime = new OmegaRuntime({ providers, tools, skills });

console.log("=== RepoGuard AI Agent Team Execution ===");

// 1. Run security & quality scan tool
const scanResult = await tools.execute("security_scan", { targetDir: "." }, {
  agentId: agent.id,
  sessionId: "repoguard-session-01",
  userId: "local-user",
  workspaceId: "local-workspace",
  traceId: "trace-scan-01"
});
console.log("1. Security Scan Result:", JSON.stringify(scanResult, null, 2));

// 2. Persist crash-recovery checkpoint using Omega memory
const checkpointResult = await tools.execute("state_checkpoint", {
  sessionId: "repoguard-session-01",
  stateData: { lastScan: scanResult, status: "healthy" }
}, {
  agentId: agent.id,
  sessionId: "repoguard-session-01",
  userId: "local-user",
  workspaceId: "local-workspace",
  traceId: "trace-checkpoint-01"
});
console.log("2. State Checkpoint Result:", JSON.stringify(checkpointResult, null, 2));

// 3. Generate clean Auto-PR artifact for Samratsynth/my-night-shift
const prResult = await tools.execute("create_pr_evidence", {
  title: "RepoGuard AI NightGuard & Auto-PR Ready",
  description: "Automated codebase quality scan, crash-recovery memory checkpointing, and SonarQube Cloud CI setup."
}, {
  agentId: agent.id,
  sessionId: "repoguard-session-01",
  userId: "local-user",
  workspaceId: "local-workspace",
  traceId: "trace-pr-01"
});
console.log("3. Auto-PR Evidence Result:", JSON.stringify(prResult, null, 2));

// 4. Run full agent runtime turn
const output = await runtime.run(agent, {
  input: "Run RepoGuard AI quality scan, persist checkpoint, and prepare Auto-PR for Samratsynth/my-night-shift",
  sessionId: "repoguard-session-01",
  userId: "local-user",
  workspaceId: "local-workspace"
});

console.log("4. Agent Runtime Output:", output.content);
console.log("RepoGuard AI successfully initialized and verified!");
