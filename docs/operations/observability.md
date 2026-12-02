# Observability

The POC provides internal health/readiness probes and durable operation records. It does not deploy Prometheus, Grafana, an OpenTelemetry collector or production alerting.

Operations and their receipts expose progress through authorized APIs. Correlate failures using operation IDs and provider instance IDs, not secret payloads.

Nginx access logs omit query strings and bodies. Inspect local container status and bounded logs with:

```sh
docker compose -f infra/compose.yaml ps
docker compose -f infra/compose.yaml logs --tail=100
```

Never enable logging of seeds, the derivation secret, passwords, cookies or arbitrary signing payloads. The end-to-end scenarios scan the API's log and responses, including SSE, for known secret markers. Independent TASK-005 verification covers this local POC check; it does not prove all outputs are secret-free.

No service-level objectives, paging ownership, dashboards or production capacity claims have been established.
