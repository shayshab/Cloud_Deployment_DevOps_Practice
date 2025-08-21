# Cloud Deployment - Deployment Guide

This guide provides step-by-step instructions for deploying the Cloud Deployment application across different environments.

## 🚀 Quick Start

### Prerequisites

Before you begin, ensure you have the following tools installed:

- **Docker** (20.10+) and Docker Compose
- **kubectl** (1.27+)
- **Helm** (3.12+)
- **Terraform** (1.5+)
- **Node.js** (18+) and npm
- **Python** (3.11+) and pip

### Installation Commands

```bash
# macOS (using Homebrew)
brew install docker docker-compose kubectl helm terraform node python@3.11

# Ubuntu/Debian
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo apt-get install -y kubectl helm terraform nodejs npm python3.11 python3.11-pip

# Windows (using Chocolatey)
choco install docker-desktop kubernetes-cli helm terraform nodejs python
```

## 🏠 Local Development Deployment

### 1. Clone and Setup

```bash
git clone <your-repository-url>
cd Cloud_deployment
```

### 2. Deploy Locally

```bash
# Using the deployment script
./scripts/deploy.sh local

# Or manually with Docker Compose
docker-compose -f docker/docker-compose.yml up -d
```

### 3. Access Services

- **Frontend**: http://localhost:3000
- **API**: http://localhost:8000
- **Redis**: localhost:6379
- **Prometheus**: http://localhost:9090
- **Grafana**: http://localhost:3001 (admin/admin)
- **Kibana**: http://localhost:5601

### 4. Verify Deployment

```bash
# Check container status
docker-compose -f docker/docker-compose.yml ps

# Check service health
curl http://localhost:8000/health
curl http://localhost:3000
```

## ☸️ Kubernetes Deployment

### 1. Prerequisites

- Access to a Kubernetes cluster (local or cloud)
- `kubectl` configured to access your cluster

### 2. Deploy with Manifests

```bash
# Deploy using Kubernetes manifests
./scripts/deploy.sh kubernetes

# Or manually
kubectl apply -f k8s/namespace.yaml
kubectl apply -f k8s/deployments/
kubectl apply -f k8s/services/
```

### 3. Deploy with Helm

```bash
# Deploy using Helm
./scripts/deploy.sh helm

# Or manually
helm upgrade --install cloud-deployment ./helm/app \
  --namespace cloud-deployment \
  --create-namespace
```

### 4. Verify Deployment

```bash
# Check deployment status
kubectl get all -n cloud-deployment

# Check pod logs
kubectl logs -f deployment/frontend-deployment -n cloud-deployment
kubectl logs -f deployment/api-deployment -n cloud-deployment

# Port forward for local access
kubectl port-forward svc/frontend-service 3000:80 -n cloud-deployment
kubectl port-forward svc/api-service 8000:8000 -n cloud-deployment
```

## ☁️ Cloud Infrastructure Deployment

### 1. AWS Setup

#### Configure AWS Credentials

```bash
# Install AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Configure credentials
aws configure
# Enter your AWS Access Key ID, Secret Access Key, and region
```

#### Deploy Infrastructure

```bash
# Deploy only infrastructure
./scripts/deploy.sh infrastructure

# Or manually
cd terraform/aws
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

#### Access EKS Cluster

```bash
# Update kubeconfig
aws eks update-kubeconfig --name cloud-deployment-cluster --region us-west-2

# Verify access
kubectl cluster-info
kubectl get nodes
```

### 2. Azure Setup

#### Configure Azure Credentials

```bash
# Install Azure CLI
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

# Login to Azure
az login
az account set --subscription <subscription-id>
```

#### Deploy Infrastructure

```bash
cd terraform/azure
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

## 🔄 CI/CD Pipeline

### 1. GitHub Actions Setup

#### Required Secrets

Add these secrets to your GitHub repository:

```yaml
AWS_ACCESS_KEY_ID: Your AWS access key
AWS_SECRET_ACCESS_KEY: Your AWS secret key
DOCKER_USERNAME: Your Docker Hub username
DOCKER_PASSWORD: Your Docker Hub password
```

#### Pipeline Triggers

- **Push to `develop`**: Deploys to staging
- **Push to `main`**: Deploys to production
- **Manual trigger**: Choose environment

### 2. Pipeline Stages

1. **Security Scan**: Trivy vulnerability scanning
2. **Build & Test**: Frontend and backend compilation
3. **Docker Build**: Container image creation
4. **Deploy**: Environment-specific deployment
5. **Infrastructure**: Terraform deployment (production only)
6. **Performance Test**: Load testing with Artillery

## 📊 Monitoring & Observability

### 1. Prometheus Metrics

```bash
# Access Prometheus
kubectl port-forward svc/prometheus 9090:9090 -n cloud-deployment

# Or locally
open http://localhost:9090
```

### 2. Grafana Dashboards

```bash
# Access Grafana
kubectl port-forward svc/grafana 3000:3000 -n cloud-deployment

# Default credentials: admin/admin
```

### 3. ELK Stack

```bash
# Access Kibana
kubectl port-forward svc/kibana 5601:5601 -n cloud-deployment

# Or locally
open http://localhost:5601
```

## 🧪 Testing

### 1. Unit Tests

```bash
# Frontend tests
cd apps/frontend
npm test

# Backend tests
cd apps/api
python -m pytest tests/ -v
```

### 2. Integration Tests

```bash
# Run with Docker Compose
docker-compose -f docker/docker-compose.yml up -d
cd apps/api
python -m pytest tests/integration/ -v
```

### 3. Load Testing

```bash
# Install Artillery
npm install -g artillery

# Run load test
artillery run ci-cd/artillery-config.yml
```

## 🔧 Configuration

### 1. Environment Variables

```bash
# Frontend
REACT_APP_API_URL=http://localhost:8000
NODE_ENV=development

# Backend
REDIS_HOST=redis
REDIS_PORT=6379
LOG_LEVEL=INFO
```

### 2. Helm Values

```bash
# Override default values
helm upgrade --install cloud-deployment ./helm/app \
  --set frontend.replicaCount=5 \
  --set api.replicaCount=3 \
  --set global.environment=production
```

### 3. Terraform Variables

```bash
# Override default variables
terraform apply -var="environment=staging" -var="aws_region=us-east-1"
```

## 🚨 Troubleshooting

### Common Issues

#### 1. Port Already in Use

```bash
# Find process using port
lsof -i :3000
lsof -i :8000

# Kill process
kill -9 <PID>
```

#### 2. Docker Build Failures

```bash
# Clean Docker cache
docker system prune -a

# Rebuild without cache
docker build --no-cache -f docker/Dockerfile.frontend -t cloud-frontend:latest apps/frontend/
```

#### 3. Kubernetes Pod Issues

```bash
# Check pod status
kubectl describe pod <pod-name> -n cloud-deployment

# Check pod logs
kubectl logs <pod-name> -n cloud-deployment

# Check events
kubectl get events -n cloud-deployment --sort-by='.lastTimestamp'
```

#### 4. Terraform Issues

```bash
# Check Terraform state
terraform state list

# Import existing resources
terraform import aws_vpc.main <vpc-id>

# Destroy and recreate
terraform destroy
terraform apply
```

### Health Checks

```bash
# Frontend health
curl -f http://localhost:3000

# API health
curl -f http://localhost:8000/health

# Redis health
docker exec cloud-deployment-redis-1 redis-cli ping

# Kubernetes health
kubectl get componentstatuses
```

## 🧹 Cleanup

### 1. Local Environment

```bash
# Stop and remove containers
docker-compose -f docker/docker-compose.yml down -v

# Remove images
docker rmi cloud-frontend:latest cloud-api:latest

# Clean Docker system
docker system prune -a
```

### 2. Kubernetes

```bash
# Remove application
kubectl delete namespace cloud-deployment

# Or with Helm
helm uninstall cloud-deployment -n cloud-deployment
```

### 3. Infrastructure

```bash
# Destroy AWS resources
cd terraform/aws
terraform destroy

# Destroy Azure resources
cd terraform/azure
terraform destroy
```

### 4. Complete Cleanup

```bash
# Use the cleanup script
./scripts/deploy.sh cleanup
```

## 📚 Additional Resources

- [Docker Documentation](https://docs.docker.com/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Helm Documentation](https://helm.sh/docs/)
- [Terraform Documentation](https://www.terraform.io/docs/)
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Grafana Documentation](https://grafana.com/docs/)

## 🤝 Support

For issues and questions:

1. Check the troubleshooting section above
2. Review application logs
3. Check GitHub Issues
4. Contact the development team

---

**Note**: This deployment guide assumes you have the necessary permissions and access to deploy to your target environments. Always review and test deployments in staging environments before proceeding to production.
