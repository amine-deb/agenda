# Architecture Overview

## System Design

### High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                        Client Layer                          │
│  ┌──────────────────────────────────────────────────────┐   │
│  │         React SPA (Vite + Tailwind CSS)              │   │
│  │  - Authentication (Login/Register)                   │   │
│  │  - Calendar Views (Monthly/Weekly)                   │   │
│  │  - Event Management (CRUD)                           │   │
│  │  - Real-time State (Zustand)                         │   │
│  └──────────────────────────────────────────────────────┘   │
└─────────────────────┬──────────────────────────────────────┘
                      │ HTTP/REST
         ┌────────────▼────────────┐
         │   Nginx Reverse Proxy   │
         │  - SPA Routing          │
         │  - API Proxying         │
         │  - Static File Serving  │
         └────────────┬────────────┘
                      │ HTTP
┌─────────────────────▼────────────────────────────────────────┐
│                   Application Layer                           │
│  ┌──────────────────────────────────────────────────────┐    │
│  │      Go Backend (Gin Framework)                      │    │
│  │                                                       │    │
│  │  Routes:                                             │    │
│  │  ├─ POST   /auth/register                            │    │
│  │  ├─ POST   /auth/login                               │    │
│  │  ├─ GET    /me                                       │    │
│  │  ├─ GET    /events (with filters)                    │    │
│  │  ├─ POST   /events                                   │    │
│  │  ├─ GET    /events/{id}                              │    │
│  │  ├─ PUT    /events/{id}                              │    │
│  │  └─ DELETE /events/{id}                              │    │
│  │                                                       │    │
│  │  Middleware:                                         │    │
│  │  ├─ JWT Authentication                               │    │
│  │  ├─ CORS Handling                                    │    │
│  │  ├─ Error Recovery                                   │    │
│  │  └─ Request Logging                                  │    │
│  └──────────────────────────────────────────────────────┘    │
└──────┬─────────────────────────────────────────────────────┬──┘
       │ SQL + Cache                                         │
       │                                                      │
┌──────▼──────────────────┐                      ┌───────────▼──┐
│   PostgreSQL Database   │                      │   Memcached  │
│  (Port 5432)            │                      │ (Port 11211) │
│                         │                      │              │
│ Tables:                 │                      │ Cache Keys:  │
│ ├─ users                │                      │ ├─ user:*    │
│ ├─ events               │                      │ ├─ event:*   │
│ ├─ calendars            │                      │ └─ events:*  │
│ └─ migrations           │                      │              │
└─────────────────────────┘                      └──────────────┘
```

---

## Directory Structure

```
agenda/
├── README.md                          # Main documentation
├── DEPLOYMENT.md                      # Deployment guide
├── CONTRIBUTING.md                    # Contributing guidelines
├── Makefile                           # Development commands
├── quickstart.sh                      # Quick setup script
├── docker-compose.yml                 # Multi-container orchestration
├── .env.example                       # Environment template
├── .gitignore                         # Git ignore rules
│
├── backend/                           # Go Backend
│   ├── cmd/
│   │   └── server/
│   │       └── main.go                # Application entry point
│   │
│   ├── config/
│   │   └── config.go                  # Configuration loading
│   │
│   ├── internal/                      # Private packages
│   │   ├── cache/
│   │   │   └── cache.go               # Memcached wrapper
│   │   │
│   │   ├── handlers/
│   │   │   └── handlers.go            # HTTP request handlers
│   │   │                              # - Auth handlers
│   │   │                              # - Event CRUD handlers
│   │   │
│   │   ├── middleware/
│   │   │   └── auth.go                # JWT auth middleware
│   │   │
│   │   ├── models/
│   │   │   └── models.go              # Data models
│   │   │                              # - User, Event, Calendar
│   │   │                              # - Request/Response DTOs
│   │   │
│   │   └── repository/
│   │       └── repository.go          # Database access layer
│   │                                  # - UserRepository
│   │                                  # - EventRepository
│   │
│   ├── migrations/
│   │   └── 001_init.sql               # Database schema
│   │                                  # - Tables
│   │                                  # - Indexes
│   │                                  # - Triggers
│   │
│   ├── Dockerfile                     # Multi-stage Go build
│   ├── go.mod                         # Dependency list
│   └── .dockerignore                  # Docker build ignore
│
├── frontend/                          # React Frontend
│   ├── src/
│   │   ├── components/
│   │   │   ├── EventCard.tsx          # Event display card
│   │   │   ├── EventForm.tsx          # Create/edit modal form
│   │   │   └── ProtectedRoute.tsx     # Auth guard component
│   │   │
│   │   ├── pages/
│   │   │   ├── CalendarPage.tsx       # Main calendar view
│   │   │   ├── LoginPage.tsx          # Login form
│   │   │   └── RegisterPage.tsx       # Registration form
│   │   │
│   │   ├── store/
│   │   │   └── authStore.ts           # Zustand auth state
│   │   │                              # - Token & user storage
│   │   │                              # - Persistence to localStorage
│   │   │
│   │   ├── types/
│   │   │   └── index.ts               # TypeScript interfaces
│   │   │                              # - API response types
│   │   │                              # - Form data types
│   │   │
│   │   ├── utils/
│   │   │   └── api.ts                 # Axios HTTP client
│   │   │                              # - API interceptors
│   │   │                              # - Error handling
│   │   │
│   │   ├── App.tsx                    # Main router component
│   │   ├── main.tsx                   # React DOM entry
│   │   └── index.css                  # Global styles + Tailwind
│   │
│   ├── public/                        # Static assets
│   │   └── (favicon, etc)
│   │
│   ├── index.html                     # HTML template
│   ├── vite.config.ts                 # Vite configuration
│   ├── tsconfig.json                  # TypeScript config
│   ├── tailwind.config.js             # Tailwind customization
│   ├── postcss.config.js              # PostCSS plugins
│   ├── package.json                   # Dependencies & scripts
│   ├── Dockerfile                     # Node + Nginx build
│   ├── nginx.conf                     # Nginx configuration
│   └── .dockerignore                  # Docker build ignore
│
└── docker/                            # Docker related files
    └── (reserved for additional configs)
```

---

## Data Flow

### Event Creation Flow

```
User Input (React Form)
    ↓
EventForm Component (validation)
    ↓
POST /api/v1/events (axios)
    ↓
[Nginx: Route to backend]
    ↓
EventHandler.Create (handlers.go)
    ↓
Validate Request Data
    ↓
Create Event Model
    ↓
EventRepository.Create (SQL INSERT)
    ↓
PostgreSQL Database
    ↓
Invalidate Cache (eventList:{userID})
    ↓
HTTP 201 Created + Event JSON
    ↓
React State Update + Zustand
    ↓
Calendar Refetch + Display
```

### Event Retrieval Flow

```
User Views Calendar (React)
    ↓
CalendarPage useQuery Hook
    ↓
GET /api/v1/events?from=...&to=... (axios)
    ↓
[Nginx: Route to backend]
    ↓
EventHandler.List (handlers.go)
    ↓
Middleware: JWT Auth Check
    ↓
EventRepository.List (SQL SELECT)
    ↓
Apply Filters & Pagination
    ↓
PostgreSQL Query with Indexes
    ↓
Format Response (PaginatedResponse)
    ↓
HTTP 200 + Events JSON
    ↓
React Query Cache + Display
    ↓
EventCard Components Render
```

---

## Authentication Flow

```
┌─ Registration ─────────────────┐
│                                │
│ User fills register form        │
│ POST /auth/register             │
│   ├─ Hash password (bcrypt)    │
│   ├─ Create user record        │
│   ├─ Generate JWT token        │
│   └─ Return {token, user}      │
│                                │
│ Store token in localStorage    │
│ Redirect to /                  │
└────────────────────────────────┘

┌─ Login ────────────────────────┐
│                                │
│ User enters email/password     │
│ POST /auth/login               │
│   ├─ Find user by email       │
│   ├─ Compare password (bcrypt) │
│   ├─ Generate JWT token        │
│   └─ Return {token, user}      │
│                                │
│ Store token in localStorage    │
│ Redirect to /                  │
└────────────────────────────────┘

┌─ Authenticated Requests ───────┐
│                                │
│ Client adds header:            │
│ Authorization: Bearer {token}  │
│                                │
│ Middleware:                    │
│   ├─ Extract token from header │
│   ├─ Verify JWT signature      │
│   ├─ Check expiration          │
│   ├─ Extract userID from claims│
│   └─ Attach to context         │
│                                │
│ Handler accesses userID:       │
│ userID := middleware.GetUserID │
└────────────────────────────────┘
```

---

## Caching Strategy

### Cache Layers

```
Client (Browser)
    ↓ React Query Cache (5 min)
    ↓ Network Request
Server
    ↓ Memcached (5 min TTL)
    ├─ HIT: Return cached data
    └─ MISS: Query database
    ↓ PostgreSQL (indexes)
```

### Cache Keys & TTL

| Key Pattern | TTL | Invalidation |
|---|---|---|
| `user:{userID}` | 5 min | On user update |
| `event:{eventID}` | 5 min | On event CRUD |
| `events:list:{userID}` | Custom | On event create/update/delete |

### Invalidation

When updating data:
```go
// Update event
event.Title = newTitle
repository.Update(ctx, event)

// Invalidate caches
cache.Delete("event:" + eventID.String())
cache.Delete("events:list:" + userID.String())
```

---

## Database Design

### Entity Relationships

```
┌──────────────────┐
│     users        │
├──────────────────┤
│ id (PK)          │
│ email (UNIQUE)   │
│ password_hash    │
│ created_at       │
│ updated_at       │
│ deleted_at       │ ◄─┐ Soft Delete
└─────────┬────────┘   │
          │ (1:many)   │
          ▼            │
┌──────────────────┐   │
│     events       │   │
├──────────────────┤   │
│ id (PK)          │   │
│ user_id (FK) ────┼───┘
│ title            │
│ start_at (IDX)   │
│ end_at (IDX)     │
│ priority (IDX)   │
│ tags (GIN IDX)   │
│ created_at       │
│ updated_at       │
│ deleted_at       │ ◄─ Soft Delete
└──────────────────┘

┌──────────────────┐
│    calendars     │
├──────────────────┤
│ id (PK)          │
│ user_id (FK)     │
│ name             │
│ color            │
│ is_default       │
└──────────────────┘
```

### Indexes

```sql
-- Performance optimizations
CREATE INDEX idx_users_email ON users(email) WHERE deleted_at IS NULL;
CREATE INDEX idx_events_user ON events(user_id) WHERE deleted_at IS NULL;
CREATE INDEX idx_events_start ON events(start_at) WHERE deleted_at IS NULL;
CREATE INDEX idx_events_priority ON events(priority) WHERE deleted_at IS NULL;
CREATE INDEX idx_events_tags ON events USING GIN(tags);
```

---

## Deployment Architecture

### Docker Containers

| Container | Image | Port | Purpose |
|---|---|---|---|
| `postgres` | `postgres:16-alpine` | 5432 | Primary datastore |
| `memcached` | `memcached:1.6-alpine` | 11211 | Query cache |
| `backend` | `go:1.22` → `alpine` | 8080 | API server |
| `frontend` | `node:20` → `nginx:alpine` | 80 | Web UI |

### Network

```
All containers on `agenda_net` bridge network
- Backend connects to Postgres & Memcached via DNS names
- Frontend (Nginx) proxies requests to backend
```

---

## Performance Considerations

### Database
- Indexes on all WHERE/JOIN columns
- Soft deletes (no vacuum bloat)
- Connection pooling (25 max)
- Parameterized queries (SQL injection prevention)

### API
- Pagination (default 50 items)
- Memcached layer (5 min TTL)
- Gzip compression
- Proper HTTP caching headers

### Frontend
- Code splitting via Vite
- Tree-shaking unused code
- Image optimization
- React Query for network state

---

## Security Architecture

### Authentication
- JWT tokens (HS256)
- 72-hour expiration
- Extracted from Authorization header

### Authorization
- Middleware validates JWT before handler
- User ID attached to context
- Events filtered by user_id in queries

### Data Protection
- Bcrypt password hashing (cost 10)
- Soft deletes preserve audit trail
- CORS restricted to configured origins
- HTTPS ready (TLS/SSL support)

---

## Development Workflow

```
Developer
    ↓
Feature Branch (git checkout -b feature/x)
    ↓
Code Changes + Tests
    ↓
make test && make lint && make format
    ↓
Git Commit (conventional format)
    ↓
Push to Fork
    ↓
Create Pull Request
    ↓
CI Checks (tests, lint, coverage)
    ↓
Code Review
    ↓
Squash & Merge
    ↓
Production Deployment
```

---

**For detailed implementation, see code comments and type definitions in the source files.**
