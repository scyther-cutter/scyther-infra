resource "helm_release" "metrics_server" {
  name       = "metrics-server"
  repository = "https://kubernetes-sigs.github.io/metrics-server/"
  chart      = "metrics-server"
  version    = "3.14.0"
  namespace  = "kube-system"

  depends_on = [aws_eks_addon.coredns]
}

resource "helm_release" "keda" {
  name             = "keda"
  repository       = "https://kedacore.github.io/charts"
  chart            = "keda"
  version          = "2.21.1"
  namespace        = "keda"
  create_namespace = true

  depends_on = [aws_eks_addon.coredns]
}

# Traefik instead of ingress-nginx, retired in March 2026. It does not buffer responses, so the
# API SSE passes without annotations. NLB because the CLB drops idle connections after 60 s.
resource "helm_release" "traefik" {
  name             = "traefik"
  repository       = "https://traefik.github.io/charts"
  chart            = "traefik"
  version          = "43.2.0"
  namespace        = "traefik"
  create_namespace = true
  wait             = true

  values = [yamlencode({
    ingressClass = {
      enabled        = true
      isDefaultClass = true
      name           = "traefik"
    }
    providers = {
      kubernetesIngress = {
        publishedService = { enabled = true }
      }
    }
    service = {
      annotations = {
        "service.beta.kubernetes.io/aws-load-balancer-type" = "nlb"
      }
    }
    resources = {
      requests = { cpu = "50m", memory = "64Mi" }
      limits   = { memory = "192Mi" }
    }
  })]

  depends_on = [aws_eks_addon.coredns]
}

data "kubernetes_service_v1" "traefik" {
  metadata {
    name      = helm_release.traefik.name
    namespace = helm_release.traefik.namespace
  }
}

locals {
  ingress_hostname = data.kubernetes_service_v1.traefik.status[0].load_balancer[0].ingress[0].hostname
}

resource "helm_release" "cluster_autoscaler" {
  count = var.enable_cluster_autoscaler ? 1 : 0

  name       = "cluster-autoscaler"
  repository = "https://kubernetes.github.io/autoscaler"
  chart      = "cluster-autoscaler"
  version    = "9.61.0"
  namespace  = "kube-system"

  values = [yamlencode({
    autoDiscovery = { clusterName = aws_eks_cluster.this.name }
    awsRegion     = var.region
    image         = { tag = var.cluster_autoscaler_image_tag }
    extraArgs = {
      balance-similar-node-groups = true
      # The worker uses emptyDir; without this no node running a worker would ever be removed.
      skip-nodes-with-local-storage = false
    }
  })]

  depends_on = [aws_eks_addon.coredns]
}
