# core

Monólito modular em Java 21 + Spring Boot 4.2 + Spring Modulith.

| Módulo | Responsabilidade |
| --- | --- |
| `catalog` | Eventos, setores, lugares e lotes de preço |
| `orders` | Saga da compra |
| `payments` | Gateway simulado, idempotente |
| `issuance` | Ingresso com QR code e e-mail |

```bash
mvn spring-boot:run   # sobe na porta 8080; health em /actuator/health
mvn verify            # testes, incluindo a verificação das fronteiras entre módulos
```
