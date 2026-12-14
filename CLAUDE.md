# CLAUDE.md

Guia para agentes de IA que trabalham neste repositório. Leia inteiro antes da primeira mudança.

## O projeto

Plataforma de venda de ingressos para 100 mil pessoas na abertura das vendas, sem vender o mesmo lugar duas vezes. É um projeto de estudo: o dono precisa entender e conseguir explicar cada linha numa entrevista. Prefira soluções claras a soluções espertas.

## Mapa do repositório

| Caminho | O que é |
| --- | --- |
| `services/core` | Monólito modular Spring Boot 4.2 (Java 21 + Spring Modulith). Módulos: `catalog`, `orders`, `payments`, `issuance` |
| `services/inventory` | Reserva de lugares em Go (hold com TTL, lock atômico) |
| `services/queue` | Fila virtual em Go |
| `web/` | Front-end Next.js (a partir da Fase 1) |
| `infra/` | Terraform, Helm, k3s (a partir da Fase 4) |
| `docs/adr/` | Decisões de arquitetura (ADRs) |
| `docs/specs/` | Specs das funcionalidades |
| `docs/journal/` | Diário semanal, escrito pelo dono |

## Comandos

```bash
make up          # Postgres, Valkey e Redpanda via Docker Compose
make test        # tudo: core (mvn verify) + serviços Go (vet + test -race)
make test-core   # só o core
make test-go     # só os serviços Go
make fmt         # gofmt nos serviços Go
make down        # derruba os containers
```

Rodar o core: `cd services/core && mvn spring-boot:run` (porta 8080, health em `/actuator/health`).
Rodar um serviço Go: `cd services/inventory && go run .` (porta 8081; queue usa 8082).

## Fluxo de trabalho

1. Toda funcionalidade começa por uma spec em `docs/specs/` (problema, critérios de aceite, casos de erro). Sem spec aprovada, não implemente; proponha a spec primeiro.
2. Toda decisão de arquitetura (nova tecnologia, novo padrão, mudança de fronteira entre módulos) vira um ADR em `docs/adr/`, usando `docs/adr/template.md`.
3. Trabalhe numa branch (`feat/...`, `fix/...`, `docs/...`, `chore/...`), nunca direto na `main`.
4. PR pequeno (idealmente menos de 400 linhas alteradas), com link para a spec ou ADR.
5. O CI precisa estar verde. Não desabilite, pule nem enfraqueça testes para fazer o CI passar.

## Convenções

- **Idioma:** código, nomes, commits e logs em inglês; documentação (README, ADRs, specs, journal) em português do Brasil.
- **Commits:** Conventional Commits (`feat(catalog): list published events`).
- **Java/Spring:**
  - Cada módulo é um subpacote direto de `com.felixsapp.ticketing`. Um módulo só usa a API pública de outro (tipos no pacote raiz do módulo) ou eventos; nunca classes de `internal`.
  - `ModularityTests` verifica isso; se quebrar, a fronteira foi violada: corrija o desenho, não o teste.
  - Records para DTOs e eventos; injeção por construtor; sem Lombok.
  - Migrations versionadas (Flyway, a partir da Fase 1); nunca altere uma migration já mergeada.
  - Testes de integração com Testcontainers, não com bancos em memória.
- **Go:**
  - Biblioteca padrão primeiro (`net/http`, `log/slog`, `context`). Dependência nova precisa de justificativa no PR.
  - Erros com contexto (`fmt.Errorf("reserve seat: %w", err)`); nada de `panic` em código de produção.
  - `context.Context` como primeiro parâmetro de tudo que faz I/O.
  - Testes de tabela e `go test -race` sempre.
- **Concorrência e dinheiro:** toda operação que reserva lugar ou cobra precisa ser idempotente e ter teste concorrente.

## Definição de pronto

- Critérios de aceite da spec cobertos por testes automatizados
- `make test` verde localmente e no CI
- Logs e erros com contexto suficiente para depurar em produção
- Documentação atualizada (README, spec ou ADR) quando o comportamento mudou

## Limites: peça aprovação antes de

- Criar ou alterar schema do banco e migrations
- Apagar dados, volumes ou tópicos (`make clean`, `docker compose down -v`, `DROP`, `DELETE` sem `WHERE`)
- Ler, criar ou alterar segredos e arquivos `.env` reais
- Mexer em infraestrutura de produção (Terraform, Helm, k3s, DNS, Cloudflare)
- Adicionar framework, banco ou serviço novo à stack
- Mudar a fronteira entre módulos ou entre serviços

## Nunca

- Commitar segredos, tokens ou senhas reais
- `git push --force` na `main` ou reescrever histórico publicado
- Inventar números de desempenho: todo número no README vem de um teste registrado

Em dúvida sobre requisito ou desenho, pergunte antes de implementar.
