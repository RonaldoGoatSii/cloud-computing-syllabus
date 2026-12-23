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
  kubernetes_version = "v1.34.0"
}

resource "minikube_cluster" "app" {
  driver       = "docker"
  cluster_name = "app"
  nodes        = 2
  cni          = "calico"
  cpus         = 2
  memory       = "3072mb"

  addons = [
    "storage-provisioner-rancher",
  ]
}

output "host" {
  value = minikube_cluster.app.host
}

output "client_certificate" {
  value     = minikube_cluster.app.client_certificate
  sensitive = true
}

output "client_key" {
  value     = minikube_cluster.app.client_key
  sensitive = true
}

output "cluster_ca_certificate" {
  value     = minikube_cluster.app.cluster_ca_certificate
  sensitive = true
}
