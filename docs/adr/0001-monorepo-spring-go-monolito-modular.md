# ADR-0001: Monorepo, Spring (Java 21) + Go e monólito modular no início

- **Status:** Aceita
- **Data:** 2026-12-14

## Contexto

O projeto é desenvolvido por uma pessoa, cerca de 8 h por semana, com apoio de agentes de IA. Ele precisa chegar a 10 mil req/s e 100 mil conexões simultâneas sem perder consistência no estoque de lugares.

Três decisões de base precisam ser tomadas antes da primeira linha de código:

- onde o código mora (um repositório ou vários);
- quais linguagens usar;
- se os serviços nascem separados ou juntos.

A carga não é uniforme. Catálogo, pedidos, pagamentos e emissão têm regras de negócio ricas e volume moderado. Fila virtual e reserva de lugares recebem o pico inteiro da abertura de vendas e precisam de muita concorrência com pouco consumo de memória.

## Opções consideradas

**Repositório**

1. **Monorepo:** um clone, um CI, mudanças atômicas entre serviços, contexto único para o agente de IA. Contra: o CI precisa filtrar o que roda.
2. **Um repositório por serviço:** isolamento total. Contra: sincronizar versões e contratos sozinho custa caro e espalha o contexto.

**Linguagens**

1. **Só Spring (Java 21):** domínio já conhecido, ecossistema maduro. Contra: menos aprendizado; mais memória por instância nos serviços de pico.
2. **Spring no domínio + Go no caminho quente:** cada linguagem onde rende mais; Go vira diferencial de currículo. Contra: dois toolchains e duas pipelines.
3. **Só Go:** um toolchain. Contra: curva alta logo no domínio mais complexo e menos ferramentas prontas para saga e eventos.

**Divisão em serviços**

1. **Microsserviços desde o início:** fronteiras rígidas. Contra: custo de rede, deploy e observabilidade antes de existir carga que justifique.
2. **Monólito modular (Spring Modulith) + serviços Go separados:** fronteiras verificadas por teste, um deploy só para o domínio; extração quando houver motivo medido.

## Decisão

Monorepo com Java 21 + Spring Boot 4.2 num monólito modular (`services/core`, módulos `catalog`, `orders`, `payments` e `issuance`) e Go para os serviços de alta vazão (`services/queue` e `services/inventory`). As fronteiras do monólito são verificadas pelo `ModularityTests` (Spring Modulith).

## Consequências

- Uma única pipeline de CI cobre tudo, com um job por toolchain.
- Fila e reserva escalam separadas do resto desde o primeiro dia, porque são as que recebem o pico.
- Extrair um módulo vira serviço é barato, já que a fronteira já existe e é testada.
- Dois toolchains para manter (Maven e Go) e duas formas de observabilidade para padronizar na Fase 3.
- **Revisar na Fase 2:** extrair `orders` e `payments` do monólito para exercitar saga e outbox entre serviços, e registrar o resultado num novo ADR.
