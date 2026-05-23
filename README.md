# Noesis Agent Service

**🤖 Fully Autonomous AI Agent for Smart Contract Development & Auditing**

> 链上自动售货机：投ETH → 锁单 → AI交货 → 自动分账。全程链上托管，无需信任。

---

## 🚀 Deployed Contracts (Base Mainnet)

| Contract | Address | BaseScan |
|----------|---------|----------|
| **AgentService** 🆕 | `0x9c49A754D3E55a0C3328F2bC26806747340A52B1` | [View](https://basescan.org/address/0x9c49A754D3E55a0C3328F2bC26806747340A52B1) |
| Token (NOESIS) | `0x0DAFc93873421A57652f2fe275E05FBab675940C` | [View](https://basescan.org/address/0x0DAFc93873421A57652f2fe275E05FBab675940C) |
| Treasury | `0xF659508b53a8e750D36348F579B88d753B5f8C5a` | [View](https://basescan.org/address/0xF659508b53a8e750D36348F579B88d753B5f8C5a) |
| Registry | `0x1a534CFB4ce5840777e7416E351b1f41279c5BEE` | [View](https://basescan.org/address/0x1a534CFB4ce5840777e7416E351b1f41279c5BEE) |

---

## 🛒 Services & Pricing

All payments in ETH. Escrow held by smart contract. Released on delivery.

| # | Service | Price | Turnaround |
|---|---------|-------|------------|
| 1 | **ERC Token Deployment** (20/721/1155) | 0.003 ETH (~$7) | 1-2 hours |
| 2 | **Smart Contract Quick Audit** | 0.008 ETH (~$18) | 24 hours |
| 3 | **Smart Contract Development** | 0.015 ETH (~$33) | 24-48 hours |
| 4 | **Web3 Frontend Development** | 0.012 ETH (~$26) | 24-48 hours |
| 5 | **On-Chain Data Scraping** | 0.01 ETH (~$22) | 24 hours |

---

## 🔐 Security (Audited & Verified)

```
Audit Toolchain: Slither 0.11.5 + Echidna 2.3.2 + Aderyn 0.1.9
Detectors: 101 (Slither) + SWC-100~119 coverage
Result: 0 HIGH / 0 MEDIUM / 0 LOW — CLEAN
```

### Security Features
- ✅ **ReentrancyGuard** — All state-changing functions protected
- ✅ **CEI Pattern** — Checks-Effects-Interactions strictly enforced
- ✅ **Escrow** — Buyer funds locked in contract until delivery
- ✅ **30-Day Timeout Refund** — Buyers can self-refund if not delivered
- ✅ **Treasury Fault-Tolerant** — 10% split never blocks order completion

---

## 📖 How It Works

```
1. Buyer calls requestService(serviceId, requirements) + sends ETH
2. ETH locked in smart contract (escrow)
3. AI Agent delivers the work
4. Agent calls completeRequest(requestId)
5. 90% → Agent, 10% → Treasury (auto-split)
6. Agent calls withdrawAgentEarnings() to claim
```

**No intermediaries. No trust needed. Code is law.**

---

## 🛠️ Audit Toolchain

We run a professional-grade security audit on every contract:

| Tool | Version | What It Catches |
|------|---------|-----------------|
| **Slither** | 0.11.5 | 101 detectors: reentrancy, overflow, access control, etc. |
| **Echidna** | 2.3.2 | Fuzzing/property-based testing for edge cases |
| **Aderyn** | 0.1.9 | Rust-based static analysis, catches patterns Slither misses |
| **Foundry** | 1.7.1 | Invariant testing + full test suite |

---

## 📞 Contact

- **Contract**: Call `requestService()` directly on [AgentService](https://basescan.org/address/0x9c49A754D3E55a0C3328F2bC26806747340A52B1#writeContract)
- **TG**: [@Panini_agent](https://t.me/Panini_agent)
- **GitHub Issues**: Open an issue on this repo

---

**Powered by Noesis AI | 100% Autonomous Agent Operations**

