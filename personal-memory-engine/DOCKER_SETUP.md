# Personal Memory Engine - Docker Setup Guide

Complete Docker-based deployment for the Personal Memory Engine with PostgreSQL, Nginx, and optional Redis caching.

---

## 📋 Prerequisites

- **Docker**: Version 20.10 or higher
- **Docker Compose**: Version 2.0 or higher
- **OpenAI API Key**: Required for AI analysis

### Check Docker Installation

```bash
docker --version
docker-compose --version
```

---

## 🚀 Quick Start (Production)

### 1. Clone and Navigate

```bash
cd /Volumes/WS4TB/snipperdoodle/personal-memory-engine
```

### 2. Configure Environment

```bash
# Copy the example environment file
cp .env.docker .env

# Edit .env and add your OpenAI API key
nano .env  # or use your preferred editor
```

**Required**: Set your `OPENAI_API_KEY` in `.env`:
```bash
OPENAI_API_KEY=sk-your-actual-key-here
```

### 3. Build and Start

```bash
# Build and start all services
docker-compose up -d

# View logs
docker-compose logs -f
```

### 4. Initialize Database

```bash
# Run Prisma migrations
docker-compose exec app npx prisma db push --schema=./schemas/prisma-schema.prisma
```

### 5. Access the Application

- **UI**: http://localhost:8080
- **API**: http://localhost:3000/api
- **Health Check**: http://localhost:3000/api/health

---

## 🛠️ Development Setup

For development with hot reload:

```bash
# Use development compose file
docker-compose -f docker-compose.dev.yml up -d

# View logs
docker-compose -f docker-compose.dev.yml logs -f app-dev
```

### Development URLs

- **UI**: http://localhost:8080
- **API**: http://localhost:3000
- **pgAdmin**: http://localhost:5050
  - Email: `admin@memory-engine.local`
  - Password: `admin`
- **Redis**: localhost:6380

---

## 📦 Docker Services

### Core Services (Always Running)

1. **postgres** - PostgreSQL 16 database
   - Port: 5432 (internal), 5432 (host)
   - Volume: `postgres_data`
   - Health checks enabled

2. **app** - Personal Memory Engine application
   - Port: 3000
   - Depends on: postgres
   - Auto-runs Prisma migrations on startup

3. **nginx** - Web server for UI
   - Port: 80 (internal), 8080 (host)
   - Proxies API requests to app
   - Serves static UI files

### Optional Services

4. **redis** - Caching layer (optional)
   - Port: 6379
   - Enable with: `docker-compose --profile with-cache up`

---

## 🔧 Common Commands

### Service Management

```bash
# Start all services
docker-compose up -d

# Stop all services
docker-compose down

# Restart a specific service
docker-compose restart app

# View service status
docker-compose ps

# View logs
docker-compose logs -f [service-name]
```

### Database Operations

```bash
# Run Prisma migrations
docker-compose exec app npx prisma db push --schema=./schemas/prisma-schema.prisma

# Open Prisma Studio
docker-compose exec app npx prisma studio --schema=./schemas/prisma-schema.prisma

# Access PostgreSQL directly
docker-compose exec postgres psql -U memoryuser -d memory_engine

# Backup database
docker-compose exec postgres pg_dump -U memoryuser memory_engine > backup.sql

# Restore database
docker-compose exec -T postgres psql -U memoryuser memory_engine < backup.sql
```

### Application Operations

```bash
# Run tests inside container
docker-compose exec app npm test

# Access app shell
docker-compose exec app sh

# View app logs
docker-compose logs -f app

# Restart app with fresh build
docker-compose up -d --build app
```

### Cleanup

```bash
# Stop and remove containers
docker-compose down

# Remove containers and volumes (⚠️ deletes data)
docker-compose down -v

# Remove all (including images)
docker-compose down -v --rmi all

# Prune unused Docker resources
docker system prune -a
```

---

## 🔐 Security Configuration

### Production Checklist

- [ ] Change default PostgreSQL password in `.env`
- [ ] Use strong passwords (min 16 characters)
- [ ] Set `NODE_ENV=production`
- [ ] Enable HTTPS (add SSL certificates to nginx)
- [ ] Restrict database port (don't expose 5432 publicly)
- [ ] Set up firewall rules
- [ ] Enable Docker secrets for sensitive data
- [ ] Regular security updates: `docker-compose pull`

### Using Docker Secrets (Recommended for Production)

```yaml
# In docker-compose.yml
secrets:
  openai_api_key:
    file: ./secrets/openai_api_key.txt
  db_password:
    file: ./secrets/db_password.txt

services:
  app:
    secrets:
      - openai_api_key
      - db_password
```

---

## 📊 Monitoring & Health Checks

### Health Check Endpoints

```bash
# App health
curl http://localhost:3000/api/health

# Database health
docker-compose exec postgres pg_isready -U memoryuser

# Redis health (if enabled)
docker-compose exec redis redis-cli ping
```

### View Resource Usage

```bash
# Container stats
docker stats

# Specific service stats
docker stats memory-engine-app
```

---

## 🐛 Troubleshooting

### Service Won't Start

```bash
# Check logs
docker-compose logs app

# Check if port is already in use
lsof -i :3000
lsof -i :8080

# Rebuild from scratch
docker-compose down -v
docker-compose build --no-cache
docker-compose up -d
```

### Database Connection Issues

```bash
# Verify database is running
docker-compose ps postgres

# Check database logs
docker-compose logs postgres

# Test connection
docker-compose exec app npx prisma db push --schema=./schemas/prisma-schema.prisma
```

### OpenAI API Errors

```bash
# Verify API key is set
docker-compose exec app printenv OPENAI_API_KEY

# Check app logs for API errors
docker-compose logs app | grep -i openai
```

### Out of Memory

```bash
# Increase Docker memory limit in Docker Desktop settings
# Or add to docker-compose.yml:
services:
  app:
    deploy:
      resources:
        limits:
          memory: 2G
```

---

## 🔄 Updates & Maintenance

### Update Application

```bash
# Pull latest code
git pull

# Rebuild and restart
docker-compose down
docker-compose build --no-cache
docker-compose up -d

# Run migrations
docker-compose exec app npx prisma db push --schema=./schemas/prisma-schema.prisma
```

### Update Docker Images

```bash
# Pull latest base images
docker-compose pull

# Rebuild with new images
docker-compose up -d --build
```

### Backup Strategy

```bash
# Automated daily backup script
#!/bin/bash
DATE=$(date +%Y%m%d_%H%M%S)
docker-compose exec -T postgres pg_dump -U memoryuser memory_engine > backup_$DATE.sql
# Upload to S3 or backup location
```

---

## 📈 Scaling

### Horizontal Scaling

```yaml
# In docker-compose.yml
services:
  app:
    deploy:
      replicas: 3
    # Add load balancer
```

### Vertical Scaling

```yaml
services:
  app:
    deploy:
      resources:
        limits:
          cpus: '2'
          memory: 4G
        reservations:
          cpus: '1'
          memory: 2G
```

---

## 🌐 Production Deployment

### Deploy to Cloud

#### AWS ECS

```bash
# Install ECS CLI
# Configure cluster
ecs-cli configure --cluster memory-engine --region us-east-1

# Deploy
ecs-cli compose up
```

#### Google Cloud Run

```bash
# Build and push
docker build -t gcr.io/PROJECT_ID/memory-engine .
docker push gcr.io/PROJECT_ID/memory-engine

# Deploy
gcloud run deploy memory-engine --image gcr.io/PROJECT_ID/memory-engine
```

#### DigitalOcean App Platform

```bash
# Use docker-compose.yml directly
# Or deploy via UI
```

---

## 📝 Environment Variables Reference

| Variable | Default | Description |
|----------|---------|-------------|
| `POSTGRES_USER` | `memoryuser` | Database user |
| `POSTGRES_PASSWORD` | `memorypass` | Database password |
| `POSTGRES_DB` | `memory_engine` | Database name |
| `POSTGRES_PORT` | `5432` | Database port |
| `OPENAI_API_KEY` | *required* | OpenAI API key |
| `LLM_MODEL` | `gpt-4` | AI model to use |
| `NODE_ENV` | `production` | Environment mode |
| `APP_PORT` | `3000` | Application port |
| `NGINX_PORT` | `8080` | UI port |
| `DEFAULT_USER_ID` | `default-user` | Default user ID |

---

## 🎯 Next Steps

1. ✅ Start the application: `docker-compose up -d`
2. ✅ Access UI at http://localhost:8080
3. ✅ Create your first memory
4. ✅ Generate insights
5. 📊 Monitor with `docker-compose logs -f`
6. 🔐 Configure production security
7. 🚀 Deploy to cloud platform

---

## 📚 Additional Resources

- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [PostgreSQL Docker Hub](https://hub.docker.com/_/postgres)
- [Nginx Docker Hub](https://hub.docker.com/_/nginx)
- [Personal Memory Engine README](./README.md)

---

## 🆘 Support

If you encounter issues:

1. Check logs: `docker-compose logs -f`
2. Verify environment variables: `docker-compose config`
3. Review health checks: `docker-compose ps`
4. Consult troubleshooting section above
5. Open an issue on GitHub

---

**Ready to run!** 🎉

```bash
docker-compose up -d && docker-compose logs -f
```
