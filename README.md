# Azure Internal Developer Platform

**Executive Summary:** Automated infrastructure deployment using Terraform to provision a secure, zero-trust Azure Kubernetes cluster and Container Registry.

## Architecture
*(Architecture diagram will go here)*

## Prerequisites
* Azure CLI
* Terraform
* kubectl

## CI/CD Pipeline Architecture
This repository utilizes GitOps principles via GitHub Actions.
1. **Passwordless Auth:** Authenticates to Azure using Workload Identity Federation (OIDC).
2. **Continuous Integration:** Automatically builds an NGINX Docker container and pushes it to Azure Container Registry (`acrplatformdevca26`).
3. **Continuous Deployment:** Dynamically injects the Git commit hash into the Kubernetes manifest and deploys the update to the AKS cluster using `kubectl`.
