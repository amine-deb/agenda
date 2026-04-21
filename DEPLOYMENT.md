# 🚀 Deployment Guide

This guide covers deploying **Agenda** to production environments.

## Table of Contents

1. [Local Docker Deployment](#local-docker-deployment)
2. [Cloud Deployments](#cloud-deployments)
3. [Security Hardening](#security-hardening)
4. [Monitoring & Logging](#monitoring--logging)
5. [Backup & Recovery](#backup--recovery)

---

## Local Docker Deployment

### Prerequisites

- Docker Desktop or Docker Engine (20.10+)
- Docker Compose (1.29+)
- 4GB RAM minimum
- 5GB disk space

### Step 1: Clone & Configure

```bash
git clone https://github.com/yourusername/agenda.git
cd agenda

# Copy and edit environment
cp .env.example .env
nano .env  # Update passwords and secrets
```

### Step 2: Start Services

```bash
# Build and start (first time takes 2-3 minutes)
docker-compose up --build -d

# Verify all containers are running
docker-compose ps

# Expected output:
# NAME              STATUS
# agenda_postgres   Up (healthy)
# agenda_memcached  Up (healthy)
# agenda_backend    Up (healthy)
# agenda_frontend   Up
```

### Step 3: Verify Installation

```bash
# Check API health
curl http://localhost:8080/health
# {"status":"ok","timestamp":"2024-04-21T10:30:00Z"}

# Visit frontend
open http://localhost
```

### Step 4: Register User

Use the web UI at `http://localhost` to create an account.

---

## Cloud Deployments

### AWS (ECS + RDS + ElastiCache)

#### 1. Create RDS PostgreSQL Instance

```bash
# Using AWS CLI
aws rds create-db-instance \
  --db-instance-identifier agenda-db \
  --db-instance-class db.t3.micro \
  --engine postgres \
  --engine-version 16 \
  --master-username agenda_user \
  --master-user-password "YOUR_SECURE_PASSWORD" \
  --allocated-storage 20 \
  --backup-retention-period 7
```

#### 2. Create ElastiCache Redis/Memcached

```bash
aws elasticache create-cache-cluster \
  --cache-cluster-id agenda-cache \
  --cache-node-type cache.t3.micro \
  --engine memcached \
  --num-cache-nodes 1
```

#### 3. Push Docker Images to ECR

```bash
# Authenticate
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin 123456789.dkr.ecr.us-east-1.amazonaws.com

# Tag images
docker tag agenda:backend 123456789.dkr.ecr.us-east-1.amazonaws.com/agenda-backend:latest
docker tag agenda:frontend 123456789.dkr.ecr.us-east-1.amazonaws.com/agenda-frontend:latest

# Push
docker push 123456789.dkr.ecr.us-east-1.amazonaws.com/agenda-backend:latest
docker push 123456789.dkr.ecr.us-east-1.amazonaws.com/agenda-frontend:latest
```

#### 4. Deploy to ECS

Create `ecs-task-definition.json`:

```json
{
  "family": "agenda-task",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "512",
  "memory": "1024",
  "containerDefinitions": [
    {
      "name": "agenda-backend",
      "image": "123456789.dkr.ecr.us-east-1.amazonaws.com/agenda-backend:latest",
      "portMappings": [{ "containerPort": 8080 }],
      "environment": [
        { "name": "APP_ENV", "value": "production" },
        { "name": "POSTGRES_HOST", "value": "agenda-db.xxxxx.rds.amazonaws.com" },
        { "name": "POSTGRES_DB", "value": "agenda" },
        { "name": "MEMCACHED_HOST", "value": "agenda-cache.xxxxx.ng.0001.use1.cache.amazonaws.com" }
      ]
    },
    {
      "name": "agenda-frontend",
      "image": "123456789.dkr.ecr.us-east-1.amazonaws.com/agenda-frontend:latest",
      "portMappings": [{ "containerPort": 80 }],
      "dependsOn": [
        { "containerName": "agenda-backend", "condition": "START" }
      ]
    }
  ]
}
```

```bash
# Register task definition
aws ecs register-task-definition --cli-input-json file://ecs-task-definition.json

# Create service
aws ecs create-service \
  --cluster agenda-cluster \
  --service-name agenda-service \
  --task-definition agenda-task \
  --desired-count 2 \
  --launch-type FARGATE \
  --network-configuration "awsvpcConfiguration={subnets=[subnet-xxx],securityGroups=[sg-xxx],assignPublicIp=ENABLED}"
```

---

### Google Cloud Run

```bash
# Build and push to Artifact Registry
gcloud builds submit --tag gcr.io/PROJECT/agenda-backend

# Deploy backend
gcloud run deploy agenda-backend \
  --image gcr.io/PROJECT/agenda-backend \
  --platform managed \
  --region us-central1 \
  --memory 512Mi \
  --set-env-vars POSTGRES_HOST=cloudsql-instance,MEMCACHED_HOST=memorystore-instance
```

---

### Heroku (with PostgreSQL add-on)

```bash
# Create app
heroku create agenda-app

# Add PostgreSQL
heroku addons:create heroku-postgresql:standard-0

# Add Memcached
heroku addons:create memcachier

# Configure environment
heroku config:set JWT_SECRET="your_secret_key"

# Deploy
git push heroku main
```

---

## Security Hardening

### 1. Environment Secrets

**Never commit `.env` to Git:**

```bash
echo ".env" >> .gitignore
echo ".env.*.local" >> .gitignore
```

**Use secrets manager instead:**

```bash
# AWS Secrets Manager
aws secretsmanager create-secret \
  --name agenda/prod \
  --secret-string '{"JWT_SECRET":"...","POSTGRES_PASSWORD":"..."}'

# In docker-compose.yml
# environment:
#   JWT_SECRET: ${JWT_SECRET}  # loaded from .env or secrets manager
```

### 2. Database Security

```sql
-- Create restricted role (not superuser)
CREATE ROLE agenda_app WITH LOGIN PASSWORD 'strong_password';
GRANT USAGE ON SCHEMA public TO agenda_app;
GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA public TO agenda_app;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA public TO agenda_app;

-- Enforce SSL
ALTER SYSTEM SET ssl = on;
ALTER SYSTEM SET ssl_cert_file = '/var/lib/postgresql/server.crt';
ALTER SYSTEM SET ssl_key_file = '/var/lib/postgresql/server.key';

-- Select reload-config in PostgreSQL
SELECT pg_reload_conf();
```

### 3. Nginx HTTPS

```nginx
server {
  listen 443 ssl http2;
  ssl_certificate /etc/letsencrypt/live/agenda.com/fullchain.pem;
  ssl_certificate_key /etc/letsencrypt/live/agenda.com/privkey.pem;

  # Strong ciphers
  ssl_ciphers HIGH:!aNULL:!MD5;
  ssl_protocols TLSv1.2 TLSv1.3;

  # HSTS
  add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;

  # Security headers
  add_header Content-Security-Policy "default-src 'self'; script-src 'self' 'unsafe-inline'";
  add_header X-Frame-Options "DENY";
  add_header X-Content-Type-Options "nosniff";
}

# Redirect HTTP to HTTPS
server {
  listen 80;
  return 301 https://$host$request_uri;
}
```

### 4. Application Security

In `backend/cmd/server/main.go`:

```go
// Rate limiting
import "github.com/gin-contrib/ratelimit"

r.Use(ratelimit.RateLimit(ratelimit.NewRedisStore(redisClient), func(c *gin.Context) string {
  return c.ClientIP()
}))

// Timeout middleware
r.Use(timeout.Middleware(timeout.WithTimeout(5 * time.Second)))
```

---

## Monitoring & Logging

### Prometheus Metrics

Add to `backend/cmd/server/main.go`:

```go
import (
  "github.com/prometheus/client_golang/prometheus"
  "github.com/prometheus/client_golang/prometheus/promhttp"
)

var (
  httpRequestsTotal = prometheus.NewCounterVec(
    prometheus.CounterOpts{Name: "http_requests_total"},
    []string{"method", "endpoint", "status"},
  )
)

func init() {
  prometheus.MustRegister(httpRequestsTotal)
}

// In main()
r.GET("/metrics", gin.WrapH(promhttp.Handler()))
```

Scrape config in Prometheus:

```yaml
scrape_configs:
  - job_name: "agenda"
    static_configs:
      - targets: ["localhost:8080"]
    metrics_path: "/metrics"
```

### ELK Stack (Elasticsearch, Logstash, Kibana)

Add to `docker-compose.yml`:

```yaml
elasticsearch:
  image: docker.elastic.co/elasticsearch/elasticsearch:8.0.0
  environment:
    - discovery.type=single-node
  volumes:
    - elasticsearch_data:/usr/share/elasticsearch/data

logstash:
  image: docker.elastic.co/logstash/logstash:8.0.0
  volumes:
    - ./logstash.conf:/usr/share/logstash/pipeline/logstash.conf

kibana:
  image: docker.elastic.co/kibana/kibana:8.0.0
  ports:
    - "5601:5601"
```

---

## Backup & Recovery

### Automated PostgreSQL Backups

```bash
# Add to crontab (runs daily at 2 AM)
0 2 * * * docker-compose exec -T postgres pg_dump -U agenda_user agenda > /backups/agenda-$(date +\%Y\%m\%d).sql
```

### Restore from Backup

```bash
# Stop containers
docker-compose down

# Restore database
docker-compose up -d postgres
docker-compose exec postgres psql -U agenda_user agenda < /backups/agenda-20240421.sql

# Restart services
docker-compose up -d
```

### Volume Snapshots (AWS)

```bash
aws ec2 create-snapshot \
  --volume-id vol-xxx \
  --description "Agenda DB backup - 2024-04-21"
```

---

## Performance Tuning

### PostgreSQL

```sql
-- In postgresql.conf
shared_buffers = 256MB
effective_cache_size = 1GB
maintenance_work_mem = 64MB
checkpoint_completion_target = 0.9
wal_buffers = 16MB
default_statistics_target = 100
max_worker_processes = 4
max_parallel_workers = 4
```

### Memcached

```bash
# Increase memory limit
docker run -d \
  -p 11211:11211 \
  memcached:latest \
  memcached -m 1024 -c 4096 -t 8
```

### Nginx

```nginx
# In nginx.conf
worker_processes auto;
worker_connections 4096;
http {
  sendfile on;
  tcp_nopush on;
  tcp_nodelay on;
  keepalive_timeout 65;
  types_hash_max_size 2048;
}
```

---

## Rollback Procedures

```bash
# If new deployment fails, rollback to previous image
docker-compose down
git checkout HEAD~1  # Previous commit
docker-compose build --no-cache
docker-compose up -d

# Or use blue-green deployment
docker-compose -f docker-compose.blue.yml up -d
# Test, then switch NGINX upstream to green
```

---

**For questions, refer to the main README.md or open an issue on GitHub.**
