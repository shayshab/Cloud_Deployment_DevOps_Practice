from fastapi import FastAPI, HTTPException, Depends
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.prometheus import PrometheusMiddleware
import redis
import json
import time
from datetime import datetime
from typing import List, Dict, Any
import logging
from prometheus_client import Counter, Histogram, Gauge

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Prometheus metrics
REQUEST_COUNT = Counter('http_requests_total', 'Total HTTP requests', ['method', 'endpoint'])
REQUEST_LATENCY = Histogram('http_request_duration_seconds', 'HTTP request latency')
ACTIVE_CONNECTIONS = Gauge('active_connections', 'Number of active connections')

app = FastAPI(
    title="Cloud Deployment API",
    description="API for managing containerized applications and cloud infrastructure",
    version="1.0.0"
)

# Add middleware
app.add_middleware(PrometheusMiddleware)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:3000", "http://frontend:3000"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Redis connection
redis_client = redis.Redis(host='redis', port=6379, decode_responses=True)

@app.on_event("startup")
async def startup_event():
    """Initialize application on startup"""
    logger.info("Starting Cloud Deployment API")
    try:
        # Test Redis connection
        redis_client.ping()
        logger.info("Redis connection established")
    except Exception as e:
        logger.warning(f"Redis connection failed: {e}")

@app.on_event("shutdown")
async def shutdown_event():
    """Cleanup on shutdown"""
    logger.info("Shutting down Cloud Deployment API")
    redis_client.close()

@app.get("/")
async def root():
    """Root endpoint"""
    REQUEST_COUNT.labels(method="GET", endpoint="/").inc()
    return {
        "message": "Cloud Deployment API",
        "version": "1.0.0",
        "status": "healthy",
        "timestamp": datetime.utcnow().isoformat()
    }

@app.get("/health")
async def health_check():
    """Health check endpoint"""
    REQUEST_COUNT.labels(method="GET", endpoint="/health").inc()
    
    # Check Redis connection
    redis_healthy = False
    try:
        redis_client.ping()
        redis_healthy = True
    except:
        pass
    
    return {
        "status": "healthy" if redis_healthy else "degraded",
        "timestamp": datetime.utcnow().isoformat(),
        "services": {
            "api": "healthy",
            "redis": "healthy" if redis_healthy else "unhealthy"
        }
    }

@app.get("/api/services")
async def get_services():
    """Get all services status"""
    REQUEST_COUNT.labels(method="GET", endpoint="/api/services").inc()
    
    # Mock services data (in real app, this would come from Kubernetes API)
    services = [
        {
            "name": "Frontend",
            "status": "healthy",
            "version": "1.0.0",
            "replicas": 3,
            "image": "cloud-frontend:latest",
            "namespace": "default"
        },
        {
            "name": "API Gateway",
            "status": "healthy",
            "version": "1.0.0",
            "replicas": 2,
            "image": "cloud-api:latest",
            "namespace": "default"
        },
        {
            "name": "User Service",
            "status": "healthy",
            "version": "1.0.0",
            "replicas": 2,
            "image": "user-service:latest",
            "namespace": "default"
        },
        {
            "name": "Redis Cache",
            "status": "healthy",
            "version": "6.2",
            "replicas": 1,
            "image": "redis:6.2-alpine",
            "namespace": "default"
        }
    ]
    
    return services

@app.get("/api/deployments")
async def get_deployments():
    """Get deployment information"""
    REQUEST_COUNT.labels(method="GET", endpoint="/api/deployments").inc()
    
    deployments = [
        {
            "name": "frontend-deployment",
            "namespace": "default",
            "replicas": 3,
            "available": 3,
            "updated": 3,
            "strategy": "RollingUpdate",
            "image": "cloud-frontend:latest"
        },
        {
            "name": "api-deployment",
            "namespace": "default",
            "replicas": 2,
            "available": 2,
            "updated": 2,
            "strategy": "RollingUpdate",
            "image": "cloud-api:latest"
        }
    ]
    
    return deployments

@app.get("/api/infrastructure")
async def get_infrastructure():
    """Get infrastructure status"""
    REQUEST_COUNT.labels(method="GET", endpoint="/api/infrastructure").inc()
    
    return {
        "cloud_providers": [
            {
                "name": "AWS",
                "region": "us-west-2",
                "status": "active",
                "services": ["EKS", "EC2", "RDS", "S3"]
            },
            {
                "name": "Azure",
                "region": "East US",
                "status": "active",
                "services": ["AKS", "VM", "SQL", "Storage"]
            }
        ],
        "kubernetes_clusters": [
            {
                "name": "aws-cluster",
                "provider": "AWS EKS",
                "version": "1.27",
                "nodes": 5,
                "status": "healthy"
            },
            {
                "name": "azure-cluster",
                "provider": "Azure AKS",
                "version": "1.27",
                "nodes": 3,
                "status": "healthy"
            }
        ]
    }

@app.post("/api/deploy")
async def deploy_service(deployment: Dict[str, Any]):
    """Deploy a new service"""
    REQUEST_COUNT.labels(method="POST", endpoint="/api/deploy").inc()
    
    # Simulate deployment process
    logger.info(f"Deploying service: {deployment.get('name')}")
    
    # Store deployment info in Redis
    deployment_id = f"deployment:{int(time.time())}"
    redis_client.setex(deployment_id, 3600, json.dumps(deployment))
    
    return {
        "message": "Deployment initiated",
        "deployment_id": deployment_id,
        "status": "in_progress",
        "timestamp": datetime.utcnow().isoformat()
    }

@app.get("/metrics")
async def metrics():
    """Prometheus metrics endpoint"""
    from prometheus_client import generate_latest
    from fastapi.responses import Response
    
    return Response(generate_latest(), media_type="text/plain")

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
