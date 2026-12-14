GO_SERVICES := services/inventory services/queue

.PHONY: up down ps logs test test-core test-go fmt clean

up: ## Sobe Postgres, Valkey e Redpanda e espera ficarem saudáveis
	docker compose up -d --wait

down: ## Derruba os containers (os volumes continuam)
	docker compose down

ps:
	docker compose ps

logs:
	docker compose logs -f

test: test-core test-go ## Roda todos os testes

test-core:
	cd services/core && mvn -B -ntp verify

test-go:
	@for d in $(GO_SERVICES); do \
		echo "==> $$d"; \
		(cd $$d && go vet ./... && go test -race -count=1 ./...) || exit 1; \
	done

fmt:
	@for d in $(GO_SERVICES); do (cd $$d && gofmt -w .); done

clean: ## Apaga containers E volumes (perde os dados locais)
	docker compose down -v
