provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = "scyther"
      ManagedBy = "terraform"
    }
  }
}

locals {
  cluster_ca = base64decode(aws_eks_cluster.this.certificate_authority[0].data)
  eks_token_args = [
    "eks", "get-token", "--cluster-name", aws_eks_cluster.this.name, "--region", var.region,
  ]
}

provider "kubernetes" {
  host                   = aws_eks_cluster.this.endpoint
  cluster_ca_certificate = local.cluster_ca

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = local.eks_token_args
  }
}

provider "helm" {
  kubernetes = {
    host                   = aws_eks_cluster.this.endpoint
    cluster_ca_certificate = local.cluster_ca

    exec = {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = local.eks_token_args
    }
  }
}
