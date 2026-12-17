# Written Conceptual Answers — SSED ESE Mock (AI316B)

## Lab 1: Multi-Container Networking & Reverse Proxy

### 1. Why is a user-defined bridge network preferred over the default bridge network for multi-service applications?
* **Automatic DNS resolution:** Containers on a user-defined bridge network (such as `app-net`) can resolve each other by service or container name (e.g., `backend:3000`, `postgres:5432`, `redis:6379`). On the default `bridge` network, containers can only communicate by IP address unless legacy `--link` flags are used.
* **Network isolation & security:** Only services attached to the custom bridge network can reach each other; unrelated containers on the default bridge are isolated from `backend`, `postgres`, and `redis`.
* **Dynamic attach/detach:** Containers can be connected to or disconnected from user-defined networks on the fly without recreating them.

### 2. How Nginx acts as a reverse proxy and the purpose of forwarding original client headers
* **Reverse proxy role:** Nginx listens on the public entry port (`80`), serves static React build assets directly for `/`, and terminates/forwards dynamic `/api/` and `/health` requests upstream to `http://backend:3000` over the internal Docker bridge network so the backend never needs to be exposed on host ports.
* **Client metadata headers:**
  * `Host $host`: Preserves the original `Host` header requested by the client so virtual hosting, redirects, and link generation work accurately.
  * `X-Real-IP $remote_addr`: Passes the client's actual IP address rather than Nginx's internal bridge IP.
  * `X-Forwarded-For $proxy_add_x_forwarded_for`: Appends the client IP to the proxy chain for auditing, logging, and rate limiting.
  * `X-Forwarded-Proto $scheme`: Tells the backend whether the original client connection used `http` or `https`.

---

## Lab 2: Container Image Publishing & VM Deployment

### End-to-end steps to move a locally built container image to a running state on a remote VM
1. **Build & version-tag locally:** Build images with semantic version tags referencing the registry (e.g., `docker build -t localhost:5000/ssed-frontend:1.0.0 ./frontend`).
2. **Push to registry:** Push the tagged images to a shared registry (`docker push localhost:5000/ssed-frontend:1.0.0` and `ssed-backend:1.0.0`).
3. **Prepare the VM & firewall:** Provision the Ubuntu VM, install Docker, configure `insecure-registries` if pulling from an HTTP registry (`<HOST_IP>:5000`), and configure `ufw` to allow only `OpenSSH` (`22/tcp`) and `80/tcp`.
4. **Pull & run on the VM:** Create an isolated bridge network on the VM, start `postgres` and `redis` without publishing host ports, pull `ssed-backend:1.0.0` and `ssed-frontend:1.0.0`, and run them detached (`-d`) with runtime environment variables (`DATABASE_URL`, `REDIS_URL`, `JWT_SECRET`), publishing only port `80:80` on the frontend/proxy container.
5. **Verify:** Confirm containers are `Up` via `docker ps`, verify `http://<VM_IP>` returns HTTP 200, and verify internal ports (`3000`, `5432`, `6379`) are unreachable externally.

---

## Lab 3: Infrastructure Provisioning as Code (Terraform)

### 1. Declarative infrastructure provisioning, providers, and the state file
* **Declarative model:** In HCL (`.tf`), you declare *what* the desired end state should be (networks, containers, ports, labels, outputs) rather than scripting step-by-step imperative commands. Terraform computes the dependency graph and execution plan to reconcile actual infrastructure with the desired configuration.
* **Providers:** Plugins (e.g., `kreuzwerker/docker`) that translate HCL resource definitions into API calls against a specific platform (Docker Engine, VirtualBox, AWS, etc.).
* **State file (`terraform.tfstate`):** Maps HCL resource blocks to real-world resource IDs and attributes, tracks dependencies, enables drift detection (`terraform plan`), and makes re-runs idempotent. Because state can contain sensitive attributes, it must be excluded from Git via `.gitignore`.

### 2. Core Terraform lifecycle stages
* **`terraform init`:** Initializes the working directory, configures the backend, and downloads required provider plugins and modules.
* **`terraform plan`:** Reads `.tf` files, refreshes current state against real resources, computes a diff, and previews additions, in-place updates, or replacements without making changes.
* **`terraform apply`:** Executes the planned create/update/delete operations in dependency order and updates `terraform.tfstate` and outputs.
* **`terraform destroy`:** Tears down all resources tracked in the current state in reverse dependency order.

---

## Lab 4: Container Orchestration with Kubernetes

### Manifest field purposes
* **`apiVersion`:** Specifies the Kubernetes API group and version for the resource schema (e.g., `apps/v1` for Deployment, `v1` for Service).
* **`kind`:** Identifies the Kubernetes object type (`Deployment`, `Service`, `ConfigMap`).
* **`metadata`:** Holds identifying attributes such as `name`, `namespace`, and `labels`.
* **`spec`:** Defines the desired state and behavior of the object.
* **`replicas`:** Sets the target number of identical Pod instances the Deployment's ReplicaSet maintains (e.g., `3`).
* **`selector`:** Uses `matchLabels` (in Deployment) or label key-value pairs (in Service) to identify which Pods belong to the Deployment or receive Service traffic.
* **`template`:** Contains the Pod metadata (labels) and Pod `spec` (containers, images, `imagePullPolicy`, ports, probes, env vars) used to create new Pods.
* **Service `type`:** Controls how the Service is exposed—`ClusterIP` (internal cluster-only VIP, used for backend/DB/Redis) or `NodePort`/`LoadBalancer` (external access, used for frontend).
* **Service `port`:** The virtual port on which the Service itself listens.
* **Service `targetPort`:** The container port on the backend Pods (`containerPort`) to which incoming Service traffic is forwarded.

---

## Lab 5: Application Release Management with Helm Charts

### Helm release lifecycle and rollback revision numbering
* **`helm install`:** Renders Go templates using `values.yaml` (plus `--set`/`-f` overrides), creates the Kubernetes resources in the target namespace, and stores release metadata as **Revision 1** in a Kubernetes Secret.
* **`helm upgrade`:** Renders the updated chart/values, computes a three-way strategic merge against the live cluster and previous release manifest, applies changes, and records **Revision 2** (with `--atomic` rolling back automatically on failure).
* **`helm rollback <release> <rev>`:** Restores the manifests/values from an earlier revision (e.g., Revision 1). Importantly, Helm **never overwrites or deletes history**—instead, rolling back Revision 2 to Revision 1 creates a **new monotonic Revision 3** whose state matches Revision 1.
* **`helm uninstall`:** Deletes all Kubernetes resources created by the release and removes the release history from the namespace (unless `--keep-history` is specified).

---

## Lab 6: Observability, Alerting & Dashboards

### 1. Prometheus vs. Grafana responsibilities
* **Prometheus:** Time-series metrics engine responsible for **scraping/collecting** metrics over HTTP (`/metrics`), storing time-series data in its TSDB, evaluating **PromQL** queries, and evaluating **alerting rules** (`alerts.yml`).
* **Grafana:** Visualization and dashboarding layer responsible for **querying** Prometheus (and other data sources) via PromQL and rendering real-time panels, graphs, heatmaps, and operational dashboards.

### 2. How metrics, alerts, and dashboards work together
1. **Metrics** (`http_requests_total`, `http_request_duration_seconds_bucket`, `node_cpu_seconds_total`, container metrics) continuously emit quantitative signals about throughput, latency percentiles, errors, and resource saturation.
2. **Alerts** continuously evaluate PromQL thresholds (e.g., `p95 > 0.25s` or `up == 0` or `5xx` rate spikes) and transition from `inactive` → `pending` → `firing` to notify operators automatically when SLOs degrade.
3. **Dashboards** correlate latency, traffic, error rate, and CPU/memory panels on a single timeline so engineers can immediately pinpoint whether a latency spike was caused by traffic bursts, upstream errors, or resource exhaustion.
