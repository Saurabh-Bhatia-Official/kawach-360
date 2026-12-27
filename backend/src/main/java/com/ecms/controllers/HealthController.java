package com.ecms.controllers;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import java.time.Instant;
import java.util.Map;

@RestController
@RequestMapping("/api/v1/health")
public class HealthController {

    private final String databaseMode;

    public HealthController(@Value("${ecms.database.mode:postgres}") String databaseMode) {
        this.databaseMode = databaseMode;
    }

    @GetMapping
    public Map<String, Object> health() {
        return Map.of(
                "status", "UP",
                "service", "Kawach 360",
                "version", "1.0.0",
                "databaseMode", databaseMode,
                "timestamp", Instant.now().toString()
        );
    }
}
