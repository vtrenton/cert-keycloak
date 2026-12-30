# The on/off switch. To switch off: argo_managed = false, apply, wait until Argo
# has pruned the cluster, then enabled = false and apply. See README.
variable "enabled" {
  type        = bool
  default     = true
  description = "Whether the cluster exists."
}

variable "argo_managed" {
  type        = bool
  default     = true
  description = "Whether Argo CD deploys the shared add-ons to this cluster."
}

variable "region" {
  type    = string
  default = "us-east-1"
}

variable "kubernetes_version" {
  type    = string
  default = "1.37"
}

variable "node_instance_type" {
  type    = string
  default = "t4g.medium"
}

# One Keycloak instance per node.
variable "node_count" {
  type    = number
  default = 2
}
