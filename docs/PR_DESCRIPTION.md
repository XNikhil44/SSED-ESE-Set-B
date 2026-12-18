## SSED ESE Set B — Online Food Ordering on Kubernetes

**Name:** Nikhil Kumar
**Roll No:** 202401100400127
**Fork:** https://github.com/XNikhil44/SSED-ESE-Set-B
**Images:** xxnikhil/food-backend:1.0.0, xxnikhil/food-frontend:1.0.0
**Application URL:** http://localhost:8081 (via kubectl port-forward svc/frontend 8081:80 -n food-ordering)
**Prometheus:** http://localhost:9091  **Grafana:** http://localhost:3001

### Q1 summary
- Multi-stage Dockerfiles (frontend, backend); images pushed to Docker Hub
- Namespace `food-ordering`, Deployments (frontend/backend/mysql), ClusterIP Services (backend/mysql), NodePort + Ingress for frontend
- ConfigMap, Secret, PVC for MySQL; CPU/memory requests+limits; /health liveness+readiness probes; MySQL via Service DNS
- Menu retrieval and demo order verified through the frontend

### Q2 summary
- Actuator + Micrometer Prometheus enabled (histogram buckets added)
- Prometheus scrapes backend Service, target UP
- 3 PromQL queries documented; Grafana dashboard "Food Ordering Application Performance" (4 panels)
- Alert "Food Ordering - High p95 Latency": p95 > 1s for 2m, min-traffic guard, tested via /api/slow

See README.md for commands and verification; screenshots in docs/screenshots/.
