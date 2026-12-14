package com.felixsapp.ticketing;

import org.junit.jupiter.api.Test;
import org.springframework.modulith.core.ApplicationModules;

/**
 * Garante que nenhum módulo acessa as classes internas de outro.
 * Se este teste quebrar, a fronteira entre módulos foi violada.
 */
class ModularityTests {

    private final ApplicationModules modules = ApplicationModules.of(CoreApplication.class);

    @Test
    void modulesRespectTheirBoundaries() {
        modules.verify();
    }
}
