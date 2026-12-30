resource "kubernetes_storage_class_v1" "gp3" {
  metadata {
    name = "gp3"
    annotations = {
      "storageclass.kubernetes.io/is-default-class" = "true"
    }
  }

  storage_provisioner    = "ebs.csi.aws.com"
  volume_binding_mode    = "WaitForFirstConsumer"
  allow_volume_expansion = true
  reclaim_policy         = "Delete"
  parameters = {
    type      = "gp3"
    encrypted = "true"
  }

  depends_on = [aws_eks_addon.ebs_csi]
}

resource "kubernetes_namespace_v1" "scyther" {
  metadata {
    name = var.namespace
  }

  depends_on = [aws_eks_node_group.default]
}

resource "random_password" "jwt" {
  length  = 48
  special = false
}

resource "random_password" "rabbitmq" {
  length  = 32
  special = false
}

# Salt fixed in the state: with a new salt on every run the hash would change on every plan.
resource "random_id" "rabbitmq_salt" {
  byte_length = 4
}

# Terraform has no function to concatenate bytes before the SHA-256.
data "external" "rabbitmq_hash" {
  program = ["python3", "${path.module}/scripts/rabbitmq-hash.py"]
  query = {
    password = random_password.rabbitmq.result
    salt     = random_id.rabbitmq_salt.b64_std
  }
}

locals {
  secret_name = "${var.release_name}-secrets"
  # FQDN: the KEDA operator reads AMQP_URL from another namespace.
  amqp_url     = "amqp://scyther:${random_password.rabbitmq.result}@${var.release_name}-rabbitmq.${var.namespace}.svc:5672"
  database_url = "postgres://scyther:${random_password.db.result}@${aws_db_instance.this.address}:5432/scyther?sslmode=require"
}

resource "kubernetes_secret_v1" "scyther" {
  metadata {
    name      = local.secret_name
    namespace = kubernetes_namespace_v1.scyther.metadata[0].name
  }

  data = {
    DATABASE_URL = local.database_url
    AMQP_URL     = local.amqp_url
    REDIS_URL    = "redis://${var.release_name}-redis:6379"
    JWT_SECRET   = random_password.jwt.result
  }
}
