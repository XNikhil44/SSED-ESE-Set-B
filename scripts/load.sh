#!/usr/bin/env bash
# Generate traffic for dashboards. Usage: ./scripts/load.sh <base-url> [normal|slow]
# e.g. ./scripts/load.sh http://$(minikube ip):30080 normal
BASE="${1:?base url required}"
MODE="${2:-normal}"
while true; do
  curl -s "$BASE/api/menu" > /dev/null
  curl -s -X POST "$BASE/api/orders" -H 'Content-Type: application/json' -d '{"items":[{"id":1}]}' > /dev/null
  curl -s "$BASE/api/does-not-exist" > /dev/null   # 404 (4xx)
  if [ "$MODE" = "slow" ]; then
    curl -s "$BASE/api/slow?ms=1500" > /dev/null   # pushes p95 latency above 1s -> triggers alert
  fi
  sleep 0.5
done
