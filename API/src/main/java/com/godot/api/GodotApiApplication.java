package com.godot.api;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/**
 * Classe principale de l'application Spring Boot
 * API REST pour Godot 4.5 avec PostgreSQL
 */
@SpringBootApplication
public class GodotApiApplication {

    private static final Logger logger = LoggerFactory.getLogger(GodotApiApplication.class);

    public static void main(String[] args) {
        SpringApplication.run(GodotApiApplication.class, args);
        logger.info("***************************************");
        logger.info("API démarrée...");
        logger.info("sur http://localhost:8080");
        logger.info("***************************************");
    }
}
