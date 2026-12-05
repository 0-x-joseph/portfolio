% Projects

A selection of projects I've worked on during hackathons, personal exploration, and my studies at 1337 Coding School (42 Network).

## CineBox

Movie and TV social platform with AI recommendations, built as our **1337 capstone project (ft_transcendence)** by a team of four.

CineBox lets users discover titles, build watchlists, rate and discuss films, follow other members, and chat in real time, while a separate AI service provides semantic recommendations and a streaming movie assistant grounded in the catalog.

**My role**

- **Technical Lead & Backend Developer**: architecture, cross-service API contracts, and the Django backend
- Secure authentication: JWT in HttpOnly/Secure cookies, CSRF protection, OAuth 2.0 (Google, 42), TOTP 2FA, recovery codes, and WebAuthn passkeys
- Real-time direct and group messaging with presence over WebSockets
- Durable outbox delivering user activity to the AI service through Celery, with retries and backoff
- Security hardening: ownership and visibility checks, server-side validation, re-encoded avatar uploads, token revocation, and a backend pentest with fixes

**Stack**

- Django REST Framework, Django Channels, Celery
- FastAPI, pgvector (AI service)
- Next.js, React, TypeScript (frontend)
- PostgreSQL, Redis, Docker Compose, Nginx
- Prometheus, Grafana, ELK

**Links**

- [CineBox on GitHub](https://github.com/0-x-joseph/cinebox.dev)
- [Original ft_transcendence project on GitHub](https://github.com/bneayoub/ft_transcendence)

## FreelanceOS

Client portal for freelancers built during the **Bolt $1M Hackathon**.

FreelanceOS helps freelancers manage client projects through a simple portal that tracks milestones, deliverables, updates, and timelines.

**Stack**

- Next.js
- Supabase
- TailwindCSS

**Links**

- [GitHub](https://github.com/0-x-joseph/freelanceros)
- [Live Demo](https://freelanceros.netlify.app)

---

## Igudar

Fintech marketplace concept developed during the **AIWA Hackathon (Morocco)**.

The platform connects **small farmers with buyers**, improving price discovery and enabling more transparent agricultural markets.

**Highlights**

- Built with a small team during the hackathon
- Focused on product architecture and business model
- **2nd place at AIWA Hackathon**

**Links**

- [GitHub](https://github.com/0-x-joseph/igudar)
- [Website](https://igudar.tech)

---

## Ethereum Block Explorer

A minimal **Ethereum blockchain explorer** for querying blocks, transactions, and addresses.

Built to better understand **blockchain infrastructure and Web3 data indexing**.

**Features**

- Block lookup
- Transaction lookup
- Address inspection

**Tech**

- React
- Alchemy SDK
- Ethereum JSON-RPC

**Links**

- [GitHub](https://github.com/0-x-joseph/block-explorer)

---

## 42SDS

Adaptation of the **Redis SDS (Simple Dynamic Strings)** library for use in the **42 Network curriculum**.

The original SDS implementation used in Redis was refactored to comply with **42 coding standards (Norminette)** so students can use a battle-tested dynamic string library in their projects.

**Focus**

- systems programming
- memory management
- low-level C

**Links**

- [GitHub](https://github.com/0-x-joseph/42sds)

---

## Other Work

Some other things I experiment with:

- systems programming projects in C/C++
- shell implementations
- networking experiments
- smart contracts in Solidity

---

[← Back to Home](../index.html)
