output "cluster_name" {
  value = aws_eks_cluster.this.name
}

output "kubeconfig_command" {
  value = "aws eks update-kubeconfig --name ${aws_eks_cluster.this.name} --region ${var.region}"
}

output "ecr_registry" {
  value = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${var.region}.amazonaws.com"
}

output "bucket" {
  value = aws_s3_bucket.videos.bucket
}

output "db_address" {
  value = aws_db_instance.this.address
}

output "web_url" {
  value = local.web_url
}

output "helm_values" {
  description = "Chart values for this environment: becomes the HELM_VALUES_AWS secret of scyther-chart."
  sensitive   = true
  value = yamlencode({
    images = {
      registry = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${var.region}.amazonaws.com"
    }
    global  = { webBaseUrl = local.web_url }
    secrets = { existingSecret = kubernetes_secret_v1.scyther.metadata[0].name }
    s3 = {
      bucket = aws_s3_bucket.videos.bucket
      region = var.region
    }
    api     = { cookieSecure = startswith(local.web_url, "https://") }
    ingress = { className = "traefik" }
    rabbitmq = {
      password     = random_password.rabbitmq.result
      passwordHash = data.external.rabbitmq_hash.result.hash
    }
    worker = {
      autoscaling = { maxReplicas = var.worker_max_replicas }
    }
  })
}
