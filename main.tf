# 1. We must tell Terraform which cloud provider we want to use (Azure)
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

# 2. We configure the Azure provider (features block is required but can be empty for now)
provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
} 

# 3. We define our very first piece of infrastructure: A Resource Group
resource "azurerm_resource_group" "platform_rg" {
  name     = "rg-internal-platform-dev"
  location = "DenmarkEast"
}

# 4. Create a Virtual Network for the platform
resource "azurerm_virtual_network" "platform_vnet" {
  name                = "vnet-internal-platform-dev"
  location            = azurerm_resource_group.platform_rg.location
  resource_group_name = azurerm_resource_group.platform_rg.name
  address_space       = ["10.0.0.0/16"]
}

# 5. Create a Subnet inside the Virtual Network specifically for AKS
resource "azurerm_subnet" "platform_subnet" {
  name                 = "snet-aks-dev"
  resource_group_name  = azurerm_resource_group.platform_rg.name
  virtual_network_name = azurerm_virtual_network.platform_vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# 6. Create an Azure Container Registry (ACR)
resource "azurerm_container_registry" "platform_acr" {
  name                = "acrplatformdevca26" # MUST be globally unique, lowercase, no hyphens
  resource_group_name = azurerm_resource_group.platform_rg.name
  location            = azurerm_resource_group.platform_rg.location
  sku                 = "Basic"
  admin_enabled       = false
}

# 7. Create the Azure Kubernetes Service (AKS) Cluster
resource "azurerm_kubernetes_cluster" "platform_aks" {
  name                = "aks-internal-platform-dev"
  location            = azurerm_resource_group.platform_rg.location
  resource_group_name = azurerm_resource_group.platform_rg.name
  dns_prefix          = "aks-platform-dev"

  network_profile {
    network_plugin = "kubenet"
    service_cidr   = "172.16.0.0/16"
    dns_service_ip = "172.16.0.10"
  }

  default_node_pool {
    name           = "default"
    node_count     = 1
    vm_size        = "Standard_B2s"
    vnet_subnet_id = azurerm_subnet.platform_subnet.id
  }

  identity {
    type = "SystemAssigned"
  }
}

# 8. Grant AKS permission to pull images from ACR (Zero-Trust Security)
resource "azurerm_role_assignment" "aks_to_acr" {
  principal_id                     = azurerm_kubernetes_cluster.platform_aks.kubelet_identity[0].object_id
  role_definition_name             = "AcrPull"
  scope                            = azurerm_container_registry.platform_acr.id
  skip_service_principal_aad_check = true
}