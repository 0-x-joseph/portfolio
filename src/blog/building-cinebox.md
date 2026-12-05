% Building CineBox: Four Developers, Three and a Half Months

*My experience as backend developer and technical lead on our ft_transcendence project at 1337.*

When someone rates a movie in CineBox, several things happen behind that small interaction. The backend saves the rating, a background worker delivers it to our AI service, and that activity becomes a signal for future recommendations.

Making this work involves the interface, the API, two databases, background jobs, and the infrastructure connecting them.

It also involves four people.

Over three and a half months, my teammates and I built **CineBox**, a movie and TV discovery platform, for our **ft_transcendence project at 1337, part of the 42 network**. I worked as the **backend developer and technical lead**.

This is how we built it—and how our individual responsibilities became a shared application.

## The idea: connect discovery, personal taste, and conversation

Finding something to watch can involve jumping between recommendations, watchlists, reviews, and conversations with friends. We wanted to bring those activities together.

In CineBox, users can discover titles, organize watchlists, leave ratings, join discussions, and message each other. An AI assistant helps them explore the catalog, while personalized recommendations draw on their activity.

The connection between those features mattered. A movie saved to a watchlist could also inform recommendations. The same account could participate in the community and explore its own viewing preferences.

That product idea gave us an engineering challenge: make information move between features and services in a consistent, understandable way.

## Four areas of ownership

We divided the work according to four main responsibilities:

- **moraouf** built the frontend: discovery pages, profiles, watchlists, messaging, and the AI chat interface.
- **abounade** built the AI service: catalog ingestion, recommendations, retrieval, conversational generation, and analytics.
- **moirhira** built the infrastructure: containers, routing, storage, monitoring, logging, and CI/CD.
- **I, ybouryal,** built the Django backend and coordinated architecture and cross-service contracts as technical lead.

We also shared project-management responsibilities. **abounade** was Product Owner, and **moirhira** acted as Project Manager and Scrum Master.

We tracked work in Trello, communicated through Discord, and held weekly or bi-weekly planning and review meetings. Changes went through GitHub pull requests, with the affected service owner reviewing cross-service work and CI checks required before merging.

This structure gave us clear ownership while keeping integration a shared responsibility.

## Building a backend my teammates could work with

My backend work covered authentication, profiles, social relationships, watchlists, ratings, discussions, messaging, notifications, data exports, and the gateway to the AI service.

I used **Django and Django REST Framework**, with **PostgreSQL** for application data.

Across those features, a recurring concern was predictability. The frontend needed clear answers to questions such as:

- What does a successful response contain?
- How are validation errors represented?
- What happens when a session expires?
- How does an endpoint handle an action the user cannot perform?

I implemented a common response structure for standard JSON endpoints, including data or errors, status information, and metadata such as a request ID. That gave us a consistent starting point for frontend integration and debugging.

We also worked through authentication together. Django issued HttpOnly, Secure JWT cookies; cookie-authenticated writes required CSRF protection; and the frontend handled session recovery and user-facing errors.

Those details required agreement between **moraouf** and me. An endpoint’s behavior had to make sense all the way through to what someone saw on screen.

### Keeping data correct under concurrent requests

Some problems only become visible when more than one request arrives at once.

For example, two requests might try to add the same movie to the same watchlist. An application-level check can pass in both requests before either finishes saving.

We used PostgreSQL constraints, transactions, and row locking where appropriate to enforce those rules. This protected invariants such as unique watchlist entries and one rating per user and title.

It was a practical reminder to decide which guarantees belong in the database.

## Letting the AI service catch up

The integration with **abounade’s** AI service was one of the most interesting parts of my work.

His service used **FastAPI** and a separate **PostgreSQL database with pgvector**. It owned the AI catalog, recommendations, conversation history, and analytics.

Our services shared an identity contract: user UUIDs and titles identified by their TMDB ID and content type. Each service managed its own data.

The next question was how to send user activity across that boundary.

Saving a rating should not depend on the AI service being available at that exact moment. I built a **durable outbox**: the application records an interaction locally, and Celery workers deliver it to the AI service in the background.

Workers claim batches, track delivery state, and retry failures with bounded backoff.

This gives us **eventual consistency**. The rating can be saved before the recommendation system receives the signal. Delivery can also repeat, because the system follows an at-least-once model.

The integration depended on smaller agreements, too. CineBox accepts ratings from 1 to 5, while the AI interaction format uses 0 to 10. We explicitly mapped between those scales.

A detail like that is easy to overlook. Getting it right is part of making two independently developed services work together.

## One streaming answer, four contributors

The AI assistant shows how much collaboration can sit behind one interface.

A prompt travels through this path:

**Browser → Next.js proxy → Django gateway → FastAPI**

Each of us owned part of the experience.

**abounade** built the retrieval and generation pipeline. The assistant retrieves relevant catalog entries and uses them to ground its answer, with references to titles.

**I** built the backend gateway, including permission checks, input validation, internal identity tokens, and the streaming relay.

**moraouf** built the interface that reconstructs streamed events and displays the answer as it arrives.

**moirhira** configured Nginx to pass the stream through without buffering the entire response.

We had to agree on how a conversation was identified, how events were formatted, how cancellation worked, and what happened when a dependency failed.

The feature became usable when those agreements held across the whole request path.

## Chat needed to survive a lost connection

For member-to-member messaging, we used **Django Channels**, **WebSockets**, and **Redis**.

Sending a live message was only part of the work. We also needed to preserve conversations when connections dropped.

The backend checks access and saves a message in PostgreSQL before broadcasting it. If live delivery is interrupted, the frontend can fetch recent history through the REST API after reconnecting.

**moraouf** handled connection states, heartbeats, reconnection attempts, and updating the conversation interface. My work covered persistence, authorization, broadcasting, and the history endpoints.

Presence introduced another small but important case: multiple tabs.

If someone has CineBox open twice, closing one tab should leave them online. We tracked connection IDs per user in Redis so presence reflected their remaining connections.

These ordinary situations—closing a tab, losing Wi-Fi, reconnecting—helped define what the feature needed to support.

## Infrastructure shaped how we worked

**moirhira’s** infrastructure work gave us a repeatable way to run and inspect the application.

Docker Compose brought the services together. Nginx handled routing and HTTPS. SeaweedFS provided object storage. Monitoring and centralized logs helped us understand what was happening inside the stack.

Startup ordering needed particular attention. A running database container does not necessarily mean the application can use it yet. Migrations, storage policies, and other initialization tasks needed health checks and explicit dependencies.

The CI pipeline brought another concrete constraint: **runner disk space**.

Building and scanning our container images exhausted the available storage. The solution was to process images sequentially and clean up images and build caches between stages.

That change made resource management part of our delivery workflow.

Observability also required contributions from the application owners. **moirhira** configured Prometheus, Grafana, Alertmanager, and the ELK stack; the backend and AI services supplied metrics and structured logs.

Together with tests and CI checks, those tools gave us evidence to work from when investigating problems.

## What technical leadership meant in practice

Alongside implementing the backend, I worked on the decisions connecting our services: API contracts, identity, data ownership, authentication, and failure behavior.

Three lessons stand out from that work.

**Agree on failure paths early.**

A contract should explain what happens when access is denied, validation fails, a session expires, or a dependency becomes unavailable.

**Make ownership and integration responsibilities clear.**

Each person needs room to build their part. Shared features need review from the people whose services they touch.

**Make the system inspectable.**

Request IDs, logs, metrics, tests, and documented contracts give the team a common way to understand behavior.

Those principles showed up repeatedly, whether we were connecting authentication, delivering activity to the AI service, or recovering a disconnected chat.

## What we built together

Over three and a half months, I worked on APIs, database constraints, authentication, background jobs, and real-time communication. I also gained experience coordinating those pieces with other developers’ work.

CineBox brought together **moraouf’s interface, abounade’s AI system, moirhira’s infrastructure, and my backend**.

The connections between them took reviews, discussions, debugging, and shared decisions. That effort deserves as much recognition as the individual implementations.

For me, it is the most useful story to carry forward from this project: how four areas of ownership became an application we built together.

**[Explore the CineBox repository on GitHub →](https://github.com/0-x-joseph/cinebox.dev)**

[View the original ft_transcendence project on GitHub](https://github.com/bneayoub/ft_transcendence)
