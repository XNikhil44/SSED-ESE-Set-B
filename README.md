# SSED (AI316B) ESE — Set B: Online Food Ordering System on Kubernetes

**Name:** `Nikhil Kumar`  **Roll No:** `202401100400127`
**Fork:** `https://github.com/XNikhil44/SSED-ESE-Set-B`
**Docker Hub images:** `xxnikhil/food-backend:1.0.0`, `xxnikhil/food-frontend:1.0.0`

(Original question paper: [docs/QUESTION_PAPER.md](docs/QUESTION_PAPER.md))

## Architecture

```
Browser -> frontend (nginx, NodePort 30081 / Ingress food.local)
              |  /api/*, /actuator/*  (nginx proxy)
              v
          backend (Spring Boot :8080, ClusterIP)  ---> mysql (ClusterIP :3306, PVC)
              ^
              | scrape /actuator/prometheus every 15s
          Prometheus (monitoring ns, NodePort 30090) --> Grafana (NodePort 30300)
```

## Repo layout

| Path | Purpose |
|---|---|
| `backend/Dockerfile`, `frontend/Dockerfile` | Multi-stage builds (Maven→JRE, Node→nginx) |
| `k8s/00..07-*.yaml` | Namespace, ConfigMap, Secret, PVC, MySQL, backend, frontend, Ingress |
| `monitoring/10-prometheus.yaml`, `11-grafana.yaml` | Prometheus + Grafana in `monitoring` namespace |
| `prometheus/prometheus.yml` | Prometheus scrape config |
| `grafana/food-ordering-dashboard.json` | Dashboard export |
| `grafana/alert-rule.yaml` | Latency alert rule (provisioned) |
| `scripts/load.sh` | Traffic / slow-request generator |
| `docs/screenshots/` | Evidence screenshots |

## Code changes made
- `application.properties`: enabled histogram buckets for `http.server.requests` (needed for p95), disabled DB health indicator.
- `MenuController`: added `GET /api/slow?ms=1500` (controlled latency test for the alert).
- Datasource configured through env vars `SPRING_DATASOURCE_URL/USERNAME/PASSWORD` (from ConfigMap + Secret).

---

## Q1 — Build, push, deploy

```bash
# 0. Replace the image placeholder with your Docker Hub username
export DH=xxnikhil
sed -i "s#YOUR_DOCKERHUB_USER#$DH#g" k8s/05-backend.yaml k8s/06-frontend.yaml

# 1. Build + push
docker build -t $DH/food-backend:1.0.0  ./backend
docker build -t $DH/food-frontend:1.0.0 ./frontend
docker login
docker push $DH/food-backend:1.0.0
docker push $DH/food-frontend:1.0.0

# 2. Cluster (Minikube example)
minikube start
minikube addons enable ingress        # optional

# 3. Deploy
kubectl apply -f k8s/00-namespace.yaml
kubectl apply -f k8s/
kubectl rollout status deploy/mysql deploy/backend deploy/frontend -n food-ordering
```

### Verification
```bash
kubectl get pods -n food-ordering
kubectl get svc  -n food-ordering
kubectl get pvc  -n food-ordering          # mysql-pvc Bound

# Access: NodePort
minikube service frontend -n food-ordering --url       # or http://$(minikube ip):30081
# or port-forward
kubectl port-forward svc/frontend 8081:80 -n food-ordering   # http://localhost:8081

curl http://localhost:8081/api/menu
curl -X POST http://localhost:8081/api/orders -H 'Content-Type: application/json' -d '{"items":[{"id":1,"name":"Margherita Pizza"}]}'
curl http://localhost:8081/actuator/prometheus | head
```
Expected: menu JSON with 3 items; order returns `{"message":"Demo order received","orderId":"FOOD-..."}`.

---

## Q2 — Monitoring

```bash
# Deploy Prometheus + Grafana
kubectl apply -f monitoring/10-prometheus.yaml
kubectl create configmap grafana-dashboard -n monitoring --from-file=grafana/food-ordering-dashboard.json
kubectl create configmap grafana-alerts    -n monitoring --from-file=grafana/alert-rule.yaml
kubectl apply -f monitoring/11-grafana.yaml

kubectl port-forward svc/prometheus 9091:9090 -n monitoring   # http://localhost:9091
kubectl port-forward svc/grafana    3001:3000 -n monitoring   # http://localhost:3001  (admin / admin)
```

1. **Metrics endpoint:** `curl http://localhost:8081/actuator/prometheus` → contains `http_server_requests_seconds_count/_bucket/_sum`.
2. **Target UP:** Prometheus → *Status → Targets* → `food-ordering-spring` is `UP` (`backend.food-ordering.svc.cluster.local:8080`).
3. **Generate traffic:** `./scripts/load.sh http://localhost:8081 normal`

### PromQL queries

| # | Query | Meaning |
|---|---|---|
| 1 | `sum(rate(http_server_requests_seconds_count[5m]))` | Total HTTP requests per second across all endpoints, averaged over 5 min. |
| 2 | `histogram_quantile(0.95, sum by (le) (rate(http_server_requests_seconds_bucket[5m])))` | 95th percentile response time: 95% of requests complete faster than this value (seconds). |
| 3 | `sum(rate(http_server_requests_seconds_count{status=~"5.."}[5m]))` | Rate of server-side (5xx) errors per second; ~0 when healthy (shows "no data" if no 5xx series exists yet — the dashboard uses `or vector(0)`). |

### Grafana dashboard — "Food Ordering Application Performance"
Auto-provisioned from `grafana/food-ordering-dashboard.json` (or *Dashboards → Import*). Panels:
1. HTTP Request Rate (query 1)
2. 95th Percentile HTTP Latency (query 2, 1s threshold line)
3. HTTP 5xx Error Rate (query 3)
4. Backend Availability — `sum(up{job="food-ordering-spring"})`. If kube-state-metrics is installed, use `kube_pod_status_ready{namespace="food-ordering",pod=~"backend-.*",condition="true"}` instead; otherwise this limitation is documented here.

### Alert rule — "Food Ordering - High p95 Latency"
- Condition: p95 latency (2m window) **> 1s**, pending period **2m**, evaluation interval **30s**.
- **False-alert protection:** the query only returns a value when total traffic > 0.05 req/s (`... and on() (sum(rate(..._count[2m])) > 0.05)`); with no traffic the query is empty and `noDataState: OK` keeps the alert Normal.
- **Demo:** `./scripts/load.sh http://localhost:8081 slow` (calls `/api/slow?ms=1500`). After ~2–4 min the rule moves Normal → Pending → **Firing** in *Alerting → Alert rules*. Stop the script and it returns to Normal.

---

## Evidence checklist (put screenshots in `docs/screenshots/`)
- [x] `kubectl get pods/svc/pvc -n food-ordering`
- [x] Docker Hub repo pages (both images)
- [x] Frontend menu + order success message
- [x] `/actuator/prometheus` output
- [x] Prometheus *Targets* page (UP)
- [x] 3 PromQL queries with results
- [x] Grafana dashboard with 4 panels showing data
- [x] Alert rule config + Firing state
