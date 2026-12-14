/**
 * Pagamentos: gateway simulado com latência e falhas configuráveis, sempre idempotente.
 * Vira serviço próprio na Fase 2.
 */
@ApplicationModule(displayName = "Payments")
package com.felixsapp.ticketing.payments;

import org.springframework.modulith.ApplicationModule;
