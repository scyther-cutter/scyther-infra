# scyther-infra

Terraform da infraestrutura do Scyther no AWS Academy (Learner Lab). Cria a rede, o EKS, o ECR,
o bucket de vídeos e o RDS. Instala os addons do cluster e o Secret do namespace `scyther`. O
chart da aplicação fica no [`scyther-chart`](https://github.com/scyther-cutter/scyther-chart).

Decisões no [`scyther-docs`](https://github.com/scyther-cutter/scyther-docs): ADR 0013 (implantação
moldada pelo Academy) e §5.10, §5.11 e §5.14 do design.

## O que é criado

| Recurso | Detalhe |
|---|---|
| VPC | 2 AZs; subnets públicas (nós e NLB) e privadas (RDS); sem NAT gateway |
| EKS | `LabRole` no cluster e nos nós; autenticação por access entries, com quem aplica como admin; logs `api`, `audit` e `authenticator` com 3 dias de retenção; suporte padrão (sem custo de suporte estendido) |
| Node group | `t3.large`, 2 a 4 nós (3 no início), AL2023, disco gp3 de 50 GB, IMDSv2 com hop limit 2 |
| Addons do EKS | `vpc-cni`, `kube-proxy`, `coredns`, `aws-ebs-csi-driver` e StorageClass `gp3` padrão |
| Addons via Helm | KEDA 2.21.1, Traefik (ingress, atrás de um NLB), metrics-server (HPA), Cluster Autoscaler |
| ECR | `scyther-api`, `scyther-worker`, `scyther-notification`, `scyther-web`; scan no push; guarda as 30 imagens mais recentes |
| S3 | `scyther-videos-<conta>`, privado, só TLS; lifecycle de 7 dias em `uploads/` e `outputs/` e aborta multipart incompleto em 1 dia; CORS para o front com `ETag` exposto |
| RDS | PostgreSQL 17 `db.t3.micro`, 20 GB gp3 criptografado, em subnet privada, acessível só pelo security group do cluster |
| Secret `scyther-secrets` | `DATABASE_URL` (com `sslmode=require`), `AMQP_URL`, `REDIS_URL`, `JWT_SECRET`, todos gerados |

### Restrições do Academy

- **Sem IAM próprio.** Não dá para criar roles nem o provedor OIDC, então não há IRSA. O EBS CSI,
  o Cluster Autoscaler e os pods (para o S3) usam a `LabRole` pelo perfil da instância. Por isso o
  hop limit do IMDS é 2. Consequência aceita: qualquer pod tem as permissões da `LabRole`
  ([modelo de ameaças](https://github.com/scyther-cutter/scyther-docs/blob/main/docs/security/threat-model.md)).
- **Sem NAT gateway.** Os nós ficam em subnet pública com IP público, para baixar imagens sem o
  custo contínuo do NAT. A entrada nos nós continua fechada pelo security group do cluster.
- **Cluster Autoscaler opcional.** Se a `LabRole` não puder alterar o Auto Scaling Group, use
  `enable_cluster_autoscaler = false`; o pool fica fixo (plano B da ADR 0013).
- **Sem domínio nem certificado.** O front e a API respondem em HTTP no endereço do NLB, que também
  vira `webBaseUrl` e a origem do CORS.
  O cookie de sessão da API sai sem `Secure` (`api.cookieSecure`), porque o navegador o descartaria em HTTP.
  O valor segue o esquema de `web_url`.
- **Cotas não medidas.** Tipo de instância e número de nós são palpites até alguém medir. Ver
  [`docs/infra/aws-academy.md`](https://github.com/scyther-cutter/scyther-docs/blob/main/docs/infra/aws-academy.md).

## Pré-requisitos

Terraform ≥ 1.10, AWS CLI v2, `kubectl`, `helm`, `python3` e as credenciais da sessão do Learner
Lab ("AWS Details") em `~/.aws/credentials`.

## GitHub

Uma vez, com os repositórios públicos e admin em todos eles:

```sh
make github-setup   # environment academy no chart e no infra; main protegida com PR e os checks do CI
```

A cada sessão do Learner Lab, depois de atualizar `~/.aws/credentials`:

```sh
make github-secrets # credenciais da sessão em cada repositório e TF_STATE_BUCKET no infra
```

## Subir

```sh
make state        # cria o bucket do state (scyther-tfstate-<conta>) e escreve backend.hcl
make github-secrets
make init
make plan
make apply        # ~20 min: EKS e RDS são os mais lentos
make kubeconfig
make chart-secret # grava os values deste ambiente no secret HELM_VALUES_AWS do scyther-chart
```

Depois, rode o workflow **Deploy** do `scyther-chart`. O endereço da aplicação sai em
`terraform output web_url`.

`make values` escreve os mesmos values em `values-aws.local.yaml`, para um `helm upgrade` da sua
máquina. O arquivo contém senhas e está no `.gitignore`.

Variáveis que mais mudam (num `terraform.tfvars`, também ignorado):

| Variável | Padrão | Quando mudar |
|---|---|---|
| `node_instance_type` | `t3.large` | Se o Academy recusar ou houver cota para maiores |
| `node_min` / `node_desired` / `node_max` | 2 / 3 / 4 | Conforme a cota de vCPU |
| `worker_max_replicas` | 4 | Teto do KEDA; cada réplica pede 1 vCPU |
| `enable_cluster_autoscaler` | `true` | `false` se a `LabRole` não puder escalar o ASG |
| `api_allowed_cidrs` | `0.0.0.0/0` | Restrinja à equipe se o CI não precisar do `kubectl` |
| `web_origins` | endereço do NLB | Se o front ganhar um domínio |

## Derrubar

```sh
make destroy
```

Antes do `terraform destroy`, o alvo remove o release do chart, os PVCs e o Traefik, e espera o NLB
sumir. Esses recursos nascem do cluster e ficam fora do state: sem a limpeza, o destroy trava nas
ENIs da VPC e os volumes EBS continuam cobrando.

## Sessão expirada

O state fica no S3, então nada se perde quando a sessão acaba. Na sessão seguinte, atualize as
credenciais (local e nos secrets do GitHub) e rode `make kubeconfig`. Procedimento completo no
[runbook](https://github.com/scyther-cutter/scyther-docs/blob/main/docs/runbooks/academy-session.md).

## CI

- **PR e `main`:** `terraform fmt -check`, `validate`, `tflint` (regras da AWS) e Trivy de
  misconfiguração (HIGH e CRITICAL). Cada exceção do Trivy está no código, ao lado do recurso, com
  o motivo.
- **PR:** `terraform plan`, se houver os secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` e
  `AWS_SESSION_TOKEN` e a variável `TF_STATE_BUCKET`. Sem eles, o plan é pulado com um aviso.
- **Workflow manual "Apply":** `apply` ou `destroy` no environment `academy`.
