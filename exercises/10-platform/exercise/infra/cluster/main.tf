terraform {
  required_version = ">= 1.8.4"

  required_providers {
    minikube = {
      source  = "scott-the-programmer/minikube"
      version = "~> 0.8"
    }
  }
}

provider "minikube" {
  kubernetes_version = var.kubernetes_version
}

locals {
  environments = {
    dev = {
      nodes = 1
    }
    staging = {
      nodes = 2
    }
  }

  env = local.environments[terraform.workspace]
}

resource "minikube_cluster" "app" {
  driver       = "docker"
  cluster_name = "app-${terraform.workspace}"
  nodes        = local.env.nodes
  cni          = "calico"
  cpus         = var.cpus
  memory       = var.memory

  addons = [
    "storage-provisioner-rancher",
  ]
}