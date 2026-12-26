output "namespace" {
  description = "Namespace created for the application."
  value       = kubernetes_namespace_v1.app.metadata[0].name
}
