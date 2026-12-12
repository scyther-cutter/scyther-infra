variable "region" {
  type    = string
  default = "us-east-1"
}

variable "lab_role_name" {
  description = "Role fixa do AWS Academy, usada pelo cluster, pelos nós e (via perfil da instância) pelos pods."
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
  description = "Mesma versão menor do Kubernetes do cluster."
  type        = string
  default     = "v1.35.0"
}

variable "api_allowed_cidrs" {
  description = "Quem alcança o endpoint público da API do Kubernetes (CI e máquinas da equipe)."
  type        = list(string)
  default     = ["0.0.0.0/0"]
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
  description = "Disco de cada nó. O emptyDir do worker (até 6 Gi por pod) sai daqui."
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
  description = "Desligue se o Academy não deixar a LabRole alterar o Auto Scaling Group (pool fixo, ADR 0013)."
  type        = bool
  default     = true
}

variable "worker_max_replicas" {
  description = "Teto do KEDA no values gerado. Com 1 vCPU de request por réplica, precisa caber nos nós."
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
  description = "Origens do CORS do bucket. Vazio = o endereço do load balancer do ingress."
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
  description = "Nome do release do chart scyther. Os hosts internos (scyther-rabbitmq, scyther-redis) derivam dele."
  type        = string
  default     = "scyther"
}
