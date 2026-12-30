variable "region" {
  type    = string
  default = "us-east-1"
}

variable "lab_role_name" {
  description = "Fixed AWS Academy role, used by the cluster, the nodes and (through the instance profile) the pods."
  type        = string
  default     = "LabRole"
}

variable "cluster_name" {
  type    = string
  default = "scyther"
}

variable "kubernetes_version" {
  type    = string
  default = "1.35"
}

variable "cluster_autoscaler_image_tag" {
  description = "Same Kubernetes minor version as the cluster."
  type        = string
  default     = "v1.35.0"
}

variable "api_allowed_cidrs" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}

variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "node_instance_type" {
  type    = string
  default = "t3.large"
}

variable "node_disk_gb" {
  description = "Disk of each node. The worker emptyDir (up to 6 Gi per pod) comes from here."
  type        = number
  default     = 50
}

variable "node_min" {
  type    = number
  default = 2
}

variable "node_desired" {
  type    = number
  default = 3
}

variable "node_max" {
  type    = number
  default = 4
}

variable "enable_cluster_autoscaler" {
  description = "Turn off if the Academy does not let the LabRole change the Auto Scaling Group (fixed pool, ADR 0013)."
  type        = bool
  default     = true
}

variable "worker_max_replicas" {
  description = "KEDA ceiling in the generated values. With 1 vCPU requested per replica, it must fit on the nodes."
  type        = number
  default     = 4
}

variable "ecr_repositories" {
  type    = list(string)
  default = ["scyther-api", "scyther-worker", "scyther-notification", "scyther-web"]
}

variable "bucket_prefix" {
  type    = string
  default = "scyther-videos"
}

variable "web_origins" {
  description = "Bucket CORS origins. Empty = the ingress load balancer address."
  type        = list(string)
  default     = []
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "db_engine_version" {
  type    = string
  default = "17"
}

variable "namespace" {
  type    = string
  default = "scyther"
}

variable "release_name" {
  description = "Release name of the scyther chart. The internal hosts (scyther-rabbitmq, scyther-redis) derive from it."
  type        = string
  default     = "scyther"
}
