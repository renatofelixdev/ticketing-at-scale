# Spec 0001: Cadastro de evento e listagem do catálogo

- **Status:** Rascunho (revisar antes de implementar)
- **Fase:** 1 · Núcleo transacional
- **Módulo:** `catalog` (`services/core`)

## Problema

O organizador precisa cadastrar um evento com setores, lugares e lotes de preço e publicá-lo. O comprador precisa encontrar eventos publicados e ver setores, preços e disponibilidade. O catálogo é a página mais acessada antes da abertura das vendas, então precisa responder rápido com cache.

## Escopo

**Inclui**

- Cadastro de evento, setores (com geração de lugares) e lotes de preço
- Publicação e cancelamento do evento
- Listagem pública de eventos publicados, com filtro e paginação
- Detalhe público do evento com setores e preço do lote vigente

**Não inclui** (fica para specs futuras)

- Autenticação e papéis do organizador (Keycloak, Fase 2 ou posterior)
- Disponibilidade em tempo real por lugar (vem do serviço `inventory`)
- Upload de imagens e busca textual

## Modelo

| Entidade | Campos principais |
| --- | --- |
| Evento | id (UUID), nome, local, cidade, início (`startsAt`), abertura das vendas (`salesOpenAt`), status (`DRAFT`, `PUBLISHED`, `CANCELLED`) |
| Setor | id, evento, nome, tipo (`SEATED` ou `GENERAL_ADMISSION`), capacidade |
| Lugar | id, setor, fileira, número (só em setor `SEATED`) |
| Lote de preço | id, setor, nome, preço em centavos, quantidade, ordem |

## Regras de negócio

1. Um evento nasce como `DRAFT`. Só eventos `PUBLISHED` aparecem no catálogo público.
2. Para publicar: ao menos um setor, cada setor com ao menos um lote, e `salesOpenAt` antes de `startsAt`.
3. Setor `SEATED` é criado com fileiras × lugares por fileira; os lugares são gerados na criação (ex.: fileira A, lugares 1 a 20).
4. Setor `GENERAL_ADMISSION` tem só capacidade, sem lugares numerados.
5. A soma das quantidades dos lotes de um setor é igual à capacidade do setor.
6. Depois de publicado, setores e lugares não mudam; nome, local e lotes ainda não vendidos podem mudar.
7. O lote vigente de um setor é o de menor ordem que ainda tem quantidade.
8. Cancelar um evento o tira do catálogo; ele não volta a ser publicado.
9. Preço sempre em centavos (inteiro), moeda BRL.

## API

**Organizador** (sem autenticação nesta spec; rotas sob `/admin`)

| Método | Rota | Ação |
| --- | --- | --- |
| POST | `/admin/events` | Cria evento em `DRAFT` |
| PATCH | `/admin/events/{id}` | Altera dados permitidos pela regra 6 |
| POST | `/admin/events/{id}/sectors` | Cria setor (e lugares, se `SEATED`) |
| POST | `/admin/sectors/{id}/price-tiers` | Cria lote de preço |
| POST | `/admin/events/{id}/publish` | Publica (regra 2) |
| POST | `/admin/events/{id}/cancel` | Cancela (regra 8) |

**Público**

| Método | Rota | Ação |
| --- | --- | --- |
| GET | `/catalog/events?city=&from=&to=&page=&size=` | Lista eventos publicados por `startsAt` crescente |
| GET | `/catalog/events/{id}` | Detalhe com setores, preço do lote vigente e capacidade |

## Critérios de aceite

1. **Dado** um evento em `DRAFT` sem setores, **quando** o organizador tenta publicar, **então** recebe 422 com o motivo e o evento continua `DRAFT`.
2. **Dado** um evento válido, **quando** é publicado, **então** aparece em `GET /catalog/events` em até 1 segundo.
3. **Dado** um setor `SEATED` com 10 fileiras de 20 lugares, **quando** é criado, **então** existem 200 lugares, sem duplicata de fileira + número.
4. **Dado** um setor com lotes de 100 e 50 lugares e capacidade 200, **quando** o organizador tenta publicar, **então** recebe 422 (regra 5).
5. **Dado** um evento publicado, **quando** o organizador muda o nome, **então** o catálogo mostra o novo nome em até 1 segundo (invalidação de cache).
6. **Dado** um evento cancelado, **quando** alguém consulta o detalhe público, **então** recebe 404.
7. **Dado** 50 eventos publicados em 3 cidades, **quando** o comprador filtra por cidade com `size=10`, **então** recebe só daquela cidade, ordenados por data, com o total de páginas.

## Casos de erro

| Situação | Resposta |
| --- | --- |
| Dados inválidos (campo obrigatório, data no passado) | 400 com a lista de campos |
| Regra de negócio violada | 422 com código e mensagem |
| Evento ou setor inexistente | 404 |
| Alteração proibida após publicação | 409 |

## Requisitos não funcionais

- `GET /catalog/*`: p99 < 300 ms com cache no Valkey; invalidação na publicação, alteração e cancelamento
- Schema criado por migration Flyway (pede aprovação antes, conforme o CLAUDE.md)
- Testes de integração com Testcontainers (Postgres e Valkey)

## Perguntas em aberto

- O catálogo deve mostrar "esgotado" por setor já nesta spec, ou só quando o `inventory` existir?
- Fuso horário: guardar em UTC e exibir no fuso do local do evento?
