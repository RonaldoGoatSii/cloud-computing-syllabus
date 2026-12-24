variable "nodes" {
  description = "Number of minikube nodes in the cluster (1 to 3)."
  type        = number

  validation {
    condition     = var.nodes >= 1 && var.nodes <= 3
    error_message = "nodes must be between 1 and 3."
  }
}

variable "kubernetes_version" {
  description = "Kubernetes version the minikube cluster runs."
  type        = string
  default     = "v1.34.0"
}

variable "memory" {
  description = "Memory per node, in the format minikube expects (for example 3072mb)."
  type        = string
  default     = "3072mb"
}

variable "cpus" {
  description = "CPUs per node."
  type        = number
  default     = 2
}