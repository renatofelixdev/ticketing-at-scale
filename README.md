# ticketing-at-scale

Plataforma de venda de ingressos construída para aguentar **100 mil pessoas na abertura das vendas sem vender o mesmo lugar duas vezes**.

É um projeto de estudo aberto: cada fase fecha um tema de sistemas distribuídos (concorrência, eventos, observabilidade, Kubernetes, alta escala, caos) e deixa no repositório código, decisões registradas e números medidos.

> Status: **Fase 0 · Fundação** (dezembro de 2026)

## Arquitetura alvo

```mermaid
flowchart LR
    U[Navegador] --> CF[Cloudflare<br/>CDN, WAF, anti-bot]
    CF --> IN[Ingress]
    subgraph Serviços
        CAT[Catálogo<br/>Spring]
        Q[Fila virtual<br/>Go]
        INV[Reserva<br/>Go]
        ORD[Pedidos<br/>Spring]
        PAY[Pagamentos<br/>Spring]
        ISS[Emissão<br/>Spring]
    end
    IN --> CAT
    IN --> Q --> INV --> ORD
    ORD -. eventos .-> PAY -. eventos .-> ISS
    subgraph Dados
        PG[(PostgreSQL)]
        VK[(Valkey)]
        RP[[Redpanda / Kafka]]
    end
    Serviços --- Dados
```

O comprador só chega à reserva quando a fila virtual libera a vez dele. Dali em diante, pedido, pagamento e emissão conversam por eventos, então qualquer serviço pode cair sem que a compra se perca. Os serviços Spring começam como módulos de um monólito modular ([ADR-001](docs/adr/0001-monorepo-spring-go-monolito-modular.md)).

## Metas

| Requisito | Meta |
| --- | --- |
| Pico na abertura | 100 mil usuários na fila; ~10 mil req/s no back-end |
| Disponibilidade | SLO de 99,9% ao mês nas rotas de compra |
| Latência | p99 < 300 ms no catálogo; p99 < 800 ms na reserva |
| Consistência | zero venda duplicada do mesmo lugar |
| Idempotência | clique ou pagamento repetido nunca cobra duas vezes |

## Stack

- **Back-end:** Java 21 + Spring Boot 4.2 + Spring Modulith (`services/core`); Go (`services/queue`, `services/inventory`)
- **Dados e eventos:** PostgreSQL 18, Valkey 9, Redpanda (compatível com Kafka)
- **Próximas fases:** Next.js, Keycloak, OpenTelemetry + Grafana, k3s + Helm, Terraform, ArgoCD, k6, Chaos Mesh

## Como rodar

Pré-requisitos: Docker com Compose, Java 21, Maven 3.9+ e Go 1.24+.

```bash
cp .env.example .env    # opcional: os valores padrão já servem para desenvolvimento
make up                 # sobe Postgres, Valkey e Redpanda
make test               # testa o core (Maven) e os serviços Go
make down               # derruba tudo (os volumes continuam)
```

Para ver os tópicos do Redpanda: `docker compose exec redpanda rpk topic list`.

## Estrutura

```
services/
  core/        monólito modular Spring: catalog, orders, payments, issuance
  inventory/   reserva de lugares (Go)
  queue/       fila virtual (Go)
web/           front-end (a partir da Fase 1)
infra/         Terraform, Helm e Kubernetes (a partir da Fase 4)
docs/
  adr/         decisões de arquitetura
  specs/       specs de cada funcionalidade
  journal/     diário semanal de aprendizado
```

## Roteiro

- [ ] **Fase 0 · Fundação:** monorepo, Docker Compose, CI, ADR-001
- [ ] **Fase 1 · Núcleo transacional:** catálogo, reserva com hold, pedido, pagamento simulado
- [ ] **Fase 2 · Eventos e saga:** Kafka, outbox, saga, DLQ
- [ ] **Fase 3 · Observabilidade e SLOs:** OpenTelemetry, error budget, alertas
- [ ] **Fase 4 · Kubernetes, IaC e GitOps:** k3s, Terraform, ArgoCD, canary
- [ ] **Fase 5 · Alta escala:** fila virtual, cache, réplicas, 10 mil req/s
- [ ] **Fase 6 · Resiliência e caos:** 100 mil conexões, spike, soak, Chaos Mesh
- [ ] **Fase 7 · Portfólio:** relatórios de carga e roteiro de system design

## Como o projeto é construído

O código é implementado com apoio de agentes de IA (Claude Code), seguindo specs e decisões escritas antes. Toda mudança passa por CI e revisão humana. As regras para o agente estão no [CLAUDE.md](CLAUDE.md).

## Licença

[MIT](LICENSE)
