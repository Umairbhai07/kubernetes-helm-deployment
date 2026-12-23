# pulse-api on Kubernetes with Helm

A production-style Helm chart for **pulse-api**, a lightweight Python status and metadata API (the same service as in [aws-serverless-cicd-pipeline](https://github.com/Umairbhai07/aws-serverless-cicd-pipeline)). Every change is linted, schema-checked and installed end to end on a temporary kind cluster in GitHub Actions.

[![CI](https://github.com/Umairbhai07/kubernetes-helm-deployment/actions/workflows/ci.yml/badge.svg)](https://github.com/Umairbhai07/kubernetes-helm-deployment/actions/workflows/ci.yml)

## Highlights

- **A reusable Helm chart:** Deployment, Service, ConfigMap, ServiceAccount, PodDisruptionBudget, and optional Ingress, HorizontalPodAutoscaler and NetworkPolicy, with a JSON schema that rejects bad values at install time.
- **Hardened pods:** non-root user, read-only root filesystem, all Linux capabilities dropped, `RuntimeDefault` seccomp, no service account token mounted.
- **Reliable rollouts:** startup, liveness and readiness probes; zero-downtime rolling updates (`maxUnavailable: 0`); a `preStop` pause so traffic drains before shutdown; config changes roll pods automatically through a checksum annotation; replicas spread across nodes.
- **Per-environment values:** `environments/dev.yaml` for a laptop cluster, `environments/prod.yaml` for an EKS-style setup with autoscaling, TLS ingress and a network policy.
- **CI:** app tests, `helm lint --strict`, schema validation of the rendered manifests against two Kubernetes versions with kubeconform, then a real install on kind with `helm test` and a rolling-upgrade check.
- **Zero cost:** everything runs locally or on free GitHub-hosted runners.

## Architecture

```mermaid
flowchart LR
    subgraph ci [GitHub Actions]
        lint[ruff + pytest<br/>helm lint<br/>kubeconform] --> e2e[kind cluster:<br/>helm install, helm test,<br/>rolling upgrade]
    end

    subgraph cluster [Kubernetes namespace: pulse-api]
        ing[Ingress<br/>optional, TLS]
        svc[Service<br/>ClusterIP or NodePort]
        hpa[HPA<br/>optional]
        pdb[PodDisruptionBudget]
        cm[ConfigMap<br/>app settings]
        np[NetworkPolicy<br/>optional]
        subgraph deploy [Deployment]
            p1[Pod<br/>gunicorn :8080<br/>non-root, read-only FS]
            p2[Pod]
        end
    end

    user([Client]) --> ing --> svc --> p1 & p2
    cm -. envFrom .-> p1 & p2
    hpa -. scales .-> deploy
    pdb -. protects .-> deploy
    np -. allows ingress .-> deploy
```

## Layout

```text
.
├── app/, tests/              the Flask app and its unit tests (same as aws-serverless-cicd-pipeline)
├── Dockerfile                multi-stage, non-root image
├── charts/pulse-api/
│   ├── Chart.yaml
│   ├── values.yaml           defaults, documented inline
│   ├── values.schema.json    validates values on lint, install and upgrade
│   └── templates/            deployment, service, configmap, ingress, hpa, pdb,
│                             networkpolicy, serviceaccount, NOTES, helm test pod
├── environments/
│   ├── dev.yaml              kind: 1 replica, NodePort 30080 → localhost:8080
│   └── prod.yaml             EKS example: HPA 3-10, ALB ingress with TLS, NetworkPolicy
├── kind/cluster.yaml         single-node cluster with the port mapping
├── scripts/kind-up.sh        build, create cluster, install, test
├── scripts/kind-down.sh      delete the cluster
└── Makefile
```

## Run it on your laptop

You need Docker, [kind](https://kind.sigs.k8s.io/), kubectl and Helm (3.x or 4.x).

```bash
make up      # builds the image, creates the kind cluster, installs the chart, runs helm test
curl http://localhost:8080/
make down    # deletes the cluster
```

Try the platform features:

```bash
# Change a setting: the ConfigMap checksum rolls the pods with no downtime
helm upgrade pulse-api charts/pulse-api -n pulse-api --reuse-values \
  --set app.greeting="Configuration updated" --wait
curl http://localhost:8080/

# Scale out and watch the replicas spread
helm upgrade pulse-api charts/pulse-api -n pulse-api --reuse-values --set replicaCount=3 --wait
kubectl get pods -n pulse-api -o wide

# Roll back to the previous release
helm rollback pulse-api -n pulse-api
```

## Checks you can run without a cluster

```bash
make install lint test   # Python app + yamllint
make check               # helm lint (default, dev, prod) + kubeconform on rendered manifests
make render              # writes rendered/dev.yaml and rendered/prod.yaml to read
```

## Key values

| Value | Default | Purpose |
|---|---|---|
| `replicaCount` | `2` | Ignored when autoscaling is on |
| `image.repository` / `image.tag` | `pulse-api` / appVersion | Where to pull the image |
| `app.greeting`, `app.environment`, `app.logLevel`, `app.workers` | | Passed to the app through a ConfigMap |
| `service.type` | `ClusterIP` | `NodePort` for kind, `LoadBalancer` if you want one |
| `ingress.enabled` | `false` | Works with any ingress controller; prod example uses the AWS Load Balancer Controller |
| `autoscaling.enabled` | `false` | CPU-based HPA (needs metrics-server) |
| `podDisruptionBudget.enabled` | `true` | `maxUnavailable: 1` so node drains never take the app down |
| `networkPolicy.enabled` | `false` | Only same-namespace pods plus `extraIngressFrom` can connect |
| `resources` | 50m CPU / 64Mi request, 256Mi memory limit | Memory limit only, to avoid CPU throttling |

See `charts/pulse-api/values.yaml` for everything.

## Deploying to a real cluster

The chart works on any conformant cluster. For Amazon EKS:

1. Push the image to ECR (the [aws-serverless-cicd-pipeline](https://github.com/Umairbhai07/aws-serverless-cicd-pipeline) pipeline already does this).
2. Install the AWS Load Balancer Controller and metrics-server.
3. Edit `environments/prod.yaml` (image, host, TLS secret, VPC range for the network policy).
4. `helm upgrade --install pulse-api charts/pulse-api -n pulse-api --create-namespace -f environments/prod.yaml --wait`

## Cost notes

- **Local kind and GitHub Actions:** $0 (GitHub-hosted runners are free for public repositories).
- **Amazon EKS, if you try it:** the control plane alone is $0.10/hour (about $73/month), plus worker nodes and a load balancer (about $16+/month). Create it only when you need it and delete it when you are done. The chart does not need EKS; kind covers development and CI.

## Teardown

```bash
make down
```

On a real cluster: `helm uninstall pulse-api -n pulse-api && kubectl delete namespace pulse-api`.

## Author

Built and maintained by [@Umairbhai07](https://github.com/Umairbhai07).

## License

MIT, see [LICENSE](LICENSE).
