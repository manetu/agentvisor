# Manetu AgentVisor™

**Controlled Autonomous Runtime Environment** — Containment and Observability for AI agents.

Agents don't just process data—they act across systems. They call APIs, access databases, invoke tools, and make hundreds of autonomous decisions per session. Traditional access control governs request-time decisions at the front door. Agents operate across execution boundaries — each action carries its own authorization context: who initiated the session, what the agent is doing, which tools it's invoking, and on whose behalf. This requires **continuous, contextual authorization at the execution boundary**.

AgentVisor™ is the secure runtime that integrates sandbox isolation, credential brokering, policy-based governance, and comprehensive observability into a coherent execution layer. Every agent action flows through policy evaluation. Every credential is mediated at the host boundary. Every operation is auditable — from syscall to application.

## Quick Start

```bash
# 1. Install AgentVisor CLI
curl -fsSL https://raw.githubusercontent.com/manetu/agentvisor/main/install.sh | sh

# 2. Create a new agent project
agentvisor template create chatbot-agent
cd chatbot-agent

# 3. Start development services (Temporal, Ollama)
docker compose up -d

# 4. Run the agent
agentvisor serve .
```

The API is available at `http://localhost:8090` (Swagger UI at `/swagger-ui/`).

## How It Works

AgentVisor embeds policy enforcement at the runtime boundary, evaluating every agent action in real-time—no code changes required. Standard HTTP libraries work transparently with continuous authorization.

```
┌─────────────────────────────────────────────────────────────┐
│  Host Container                                              │
│  ┌────────────────────────────────────────────────────────┐ │
│  │  Guest Sandbox (network=none)                          │ │
│  │  ┌──────────────┐     ┌─────────────────────────────┐  │ │
│  │  │    Agent     │────▶│ Guest Runtime (Go)          │  │ │
│  │  │ HTTPS_PROXY  │     │ - TLS termination + gRPC    │  │ │
│  │  │ SSL_CERT_FILE│     │ - Ephemeral CA for MITM     │  │ │
│  │  └──────────────┘     │ - Hostlink Client           │  │ │
│  │                       └─────────────┬───────────────┘  │ │
│  └─────────────────────────────────────┼──────────────────┘ │
│                                        │ Single hostlink      │
│                                        │ session (UDS or      │
│                                        │ TCP+mTLS)            │
│  ┌─────────────────────────────────────┼──────────────────┐ │
│  │  Host Runtime (Go)                  ▼                  │ │
│  │  ┌───────────────┐ ┌──────────┐ ┌──────────────────────┐ │ │
│  │  │Hostlink Server│ │ Temporal │ │ Manetu PolicyEngine  │ │ │
│  │  │ HostService   │ │ Worker   │ │ (MPE / Rego)         │ │ │
│  │  │ GuestService  │ └──────────┘ └──────────────────────┘ │ │
│  │  │ HTTP Proxy    │                                       │ │
│  │  │ Cred Subst    │                                       │ │
│  │  └───────────────┘                                       │ │
│  └────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

## Key Capabilities

### Secure by Design
- **Complete host isolation** — Agents run in [gVisor](https://gvisor.dev) sandboxes with no network, no filesystem access, no visibility into other processes
- **Credential protection** — Real API keys never enter the sandbox; [symbolic tokens](https://agentvisor.dev/concepts/credential-brokering) are substituted at the host boundary
- **Policy-based access control** — Every HTTP request, tool call, and MCP operation is authorized via Rego policies using [Manetu PolicyEngine](https://github.com/manetu/policyengine)
- **Defense-in-depth** — Multiple independent security layers: gVisor, network isolation, read-only filesystem, privilege separation, per-agent UIDs, resource limits

### Production-Ready
- **Durable execution** — Built on [Temporal](https://temporal.io) for crash recovery, automatic checkpointing, and horizontal scaling
- **Observable** — OpenTelemetry distributed tracing and Prometheus metrics
- **Multi-tenant** — OIDC authentication with owner-based resource isolation
- **Encrypted workflows** — AES-256-GCM encryption for Temporal workflow data

### Multi-Protocol
- **Inbound transports** — Expose agents via REST (LangGraph Protocol), MCP (Claude Desktop, Cursor), and A2A (Google Agent-to-Agent Protocol) simultaneously
- **Outbound gateways** — Agents access external MCP servers, A2A agents, and HTTP APIs through policy-enforced gateway connections
- **Exec mode** — Run interactive AI tools (Claude Code, Cursor, Aider, shells) inside policy-enforced sandboxes via `agentvisor exec`

### Developer-Friendly
- **Drop-in compatibility** — LangGraph API compatible REST endpoints for threads, runs, state, and streaming
- **Transparent proxying** — Standard HTTP libraries work without modification
- **MCP integration** — Host-side MCP servers with credential isolation and per-tool policy enforcement
- **Human-in-the-loop** — Built-in `interrupt()` and resume for approval workflows

## Documentation

**[https://agentvisor.dev](https://agentvisor.dev)**

- [Introduction](https://agentvisor.dev/) - What is AgentVisor?
- [Getting Started](https://agentvisor.dev/getting-started/) - Prerequisites and installation
- [Tutorial](https://agentvisor.dev/tutorial/) - Build your first agent step-by-step
- [Concepts](https://agentvisor.dev/concepts/) - Architecture, sandboxing, policies
- [Examples](https://agentvisor.dev/examples/) - Complete working agents
- [Guides](https://agentvisor.dev/guides/) - Agent frameworks, human-in-the-loop, streaming
- [Deployment](https://agentvisor.dev/deployment/) - Docker and Kubernetes guides
- [Reference](https://agentvisor.dev/reference/cli/) - CLI, HTTP API, SDKs
