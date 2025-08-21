#!/bin/bash

# Cloud Deployment Script
# This script automates the deployment of the cloud deployment application

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
ENVIRONMENT=${1:-development}
REGION=${2:-us-west-2}
CLUSTER_NAME="cloud-deployment-cluster"

# Functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check if required tools are installed
    command -v docker >/dev/null 2>&1 || { log_error "Docker is required but not installed. Aborting."; exit 1; }
    command -v kubectl >/dev/null 2>&1 || { log_error "kubectl is required but not installed. Aborting."; exit 1; }
    command -v helm >/dev/null 2>&1 || { log_error "Helm is required but not installed. Aborting."; exit 1; }
    command -v terraform >/dev/null 2>&1 || { log_error "Terraform is required but not installed. Aborting."; exit 1; }
    
    log_success "All prerequisites are satisfied"
}

build_images() {
    log_info "Building Docker images..."
    
    # Build frontend image
    log_info "Building frontend image..."
    docker build -f docker/Dockerfile.frontend -t cloud-frontend:latest apps/frontend/
    
    # Build API image
    log_info "Building API image..."
    docker build -f docker/Dockerfile.api -t cloud-api:latest apps/api/
    
    log_success "Docker images built successfully"
}

deploy_local() {
    log_info "Deploying to local environment..."
    
    # Stop existing containers
    docker-compose -f docker/docker-compose.yml down
    
    # Start services
    docker-compose -f docker/docker-compose.yml up -d
    
    # Wait for services to be ready
    log_info "Waiting for services to be ready..."
    sleep 30
    
    # Check service health
    log_info "Checking service health..."
    
    # Check frontend
    if curl -f http://localhost:3000 >/dev/null 2>&1; then
        log_success "Frontend is healthy"
    else
        log_error "Frontend health check failed"
    fi
    
    # Check API
    if curl -f http://localhost:8000/health >/dev/null 2>&1; then
        log_success "API is healthy"
    else
        log_error "API health check failed"
    fi
    
    # Check Redis
    if docker exec cloud-deployment-redis-1 redis-cli ping >/dev/null 2>&1; then
        log_success "Redis is healthy"
    else
        log_error "Redis health check failed"
    fi
    
    log_success "Local deployment completed successfully"
    log_info "Access your application at:"
    log_info "  Frontend: http://localhost:3000"
    log_info "  API: http://localhost:8000"
    log_info "  Prometheus: http://localhost:9090"
    log_info "  Grafana: http://localhost:3001 (admin/admin)"
    log_info "  Kibana: http://localhost:5601"
}

deploy_kubernetes() {
    log_info "Deploying to Kubernetes cluster..."
    
    # Check if cluster exists
    if ! kubectl cluster-info >/dev/null 2>&1; then
        log_error "Kubernetes cluster is not accessible. Please ensure kubectl is configured."
        exit 1
    fi
    
    # Create namespace
    kubectl apply -f k8s/namespace.yaml
    
    # Deploy applications
    kubectl apply -f k8s/deployments/
    kubectl apply -f k8s/services/
    
    # Wait for deployments to be ready
    log_info "Waiting for deployments to be ready..."
    kubectl wait --for=condition=available --timeout=300s deployment/frontend-deployment -n cloud-deployment
    kubectl wait --for=condition=available --timeout=300s deployment/api-deployment -n cloud-deployment
    
    log_success "Kubernetes deployment completed successfully"
    
    # Show deployment status
    kubectl get pods -n cloud-deployment
    kubectl get services -n cloud-deployment
}

deploy_helm() {
    log_info "Deploying with Helm..."
    
    # Add any required repositories
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
    helm repo add elastic https://helm.elastic.co
    helm repo update
    
    # Deploy the application
    helm upgrade --install cloud-deployment ./helm/app \
        --namespace cloud-deployment \
        --create-namespace \
        --set global.environment=$ENVIRONMENT
    
    log_success "Helm deployment completed successfully"
}

deploy_infrastructure() {
    log_info "Deploying infrastructure with Terraform..."
    
    cd terraform/aws
    
    # Initialize Terraform
    terraform init
    
    # Plan the deployment
    terraform plan -out=tfplan
    
    # Apply the plan
    terraform apply tfplan
    
    cd ../..
    
    log_success "Infrastructure deployment completed successfully"
}

show_status() {
    log_info "Deployment Status:"
    echo "=================="
    
    if [ "$ENVIRONMENT" = "local" ]; then
        docker-compose -f docker/docker-compose.yml ps
    else
        kubectl get all -n cloud-deployment
        kubectl get nodes
    fi
    
    echo ""
    log_info "Service URLs:"
    if [ "$ENVIRONMENT" = "local" ]; then
        echo "  Frontend: http://localhost:3000"
        echo "  API: http://localhost:8000"
        echo "  Prometheus: http://localhost:9090"
        echo "  Grafana: http://localhost:3001"
        echo "  Kibana: http://localhost:5601"
    else
        echo "  Check kubectl get services -n cloud-deployment for service URLs"
    fi
}

cleanup() {
    log_info "Cleaning up..."
    
    if [ "$ENVIRONMENT" = "local" ]; then
        docker-compose -f docker/docker-compose.yml down -v
        docker system prune -f
    else
        kubectl delete namespace cloud-deployment
        helm uninstall cloud-deployment -n cloud-deployment
    fi
    
    log_success "Cleanup completed"
}

# Main script
main() {
    log_info "Starting Cloud Deployment for environment: $ENVIRONMENT"
    
    case $ENVIRONMENT in
        "local")
            check_prerequisites
            build_images
            deploy_local
            ;;
        "kubernetes")
            check_prerequisites
            deploy_kubernetes
            ;;
        "helm")
            check_prerequisites
            deploy_helm
            ;;
        "infrastructure")
            check_prerequisites
            deploy_infrastructure
            ;;
        "full")
            check_prerequisites
            build_images
            deploy_infrastructure
            deploy_helm
            ;;
        *)
            log_error "Unknown environment: $ENVIRONMENT"
            echo "Usage: $0 {local|kubernetes|helm|infrastructure|full} [region]"
            exit 1
            ;;
    esac
    
    show_status
    
    log_success "Deployment completed successfully!"
}

# Handle script arguments
case "${1:-}" in
    "cleanup")
        cleanup
        exit 0
        ;;
    "status")
        show_status
        exit 0
        ;;
    "help"|"-h"|"--help")
        echo "Cloud Deployment Script"
        echo ""
        echo "Usage: $0 {local|kubernetes|helm|infrastructure|full} [region]"
        echo "       $0 {cleanup|status|help}"
        echo ""
        echo "Environments:"
        echo "  local          - Deploy to local Docker environment"
        echo "  kubernetes     - Deploy to Kubernetes using manifests"
        echo "  helm           - Deploy to Kubernetes using Helm"
        echo "  infrastructure - Deploy cloud infrastructure with Terraform"
        echo "  full           - Complete deployment (infrastructure + helm)"
        echo ""
        echo "Commands:"
        echo "  cleanup        - Clean up all resources"
        echo "  status         - Show deployment status"
        echo "  help           - Show this help message"
        exit 0
        ;;
esac

# Run main function
main "$@"
