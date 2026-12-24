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