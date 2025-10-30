package com.devops.sampleapp.controller;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.http.ResponseEntity;
import java.util.HashMap;
import java.util.Map;
import java.time.LocalDateTime;

/**
 * Health Controller for DevOps Sample Application
 * 
 * Provides health check and status endpoints for monitoring
 */
@RestController
public class HealthController {

    @GetMapping("/")
    public ResponseEntity<Map<String, Object>> home() {
        Map<String, Object> response = new HashMap<>();
        response.put("message", "Welcome to DevOps Sample Application!");
        response.put("status", "running");
        response.put("timestamp", LocalDateTime.now());
        response.put("version", "1.0.0");
        response.put("technology", "Java Spring Boot");
        return ResponseEntity.ok(response);
    }

    @GetMapping("/health")
    public ResponseEntity<Map<String, Object>> health() {
        Map<String, Object> response = new HashMap<>();
        response.put("status", "UP");
        response.put("timestamp", LocalDateTime.now());
        response.put("service", "sample-app");
        response.put("environment", "kubernetes");
        return ResponseEntity.ok(response);
    }

    @GetMapping("/api/status")
    public ResponseEntity<Map<String, Object>> status() {
        Map<String, Object> response = new HashMap<>();
        response.put("application", "DevOps Sample App");
        response.put("status", "healthy");
        response.put("uptime", getUptime());
        response.put("java_version", System.getProperty("java.version"));
        response.put("spring_boot_version", "3.2.0");
        return ResponseEntity.ok(response);
    }

    @GetMapping("/api/info")
    public ResponseEntity<Map<String, Object>> info() {
        Map<String, Object> response = new HashMap<>();
        response.put("name", "DevOps Sample Application");
        response.put("description", "Sample Java application for CI/CD demonstration");
        response.put("version", "1.0.0");
        response.put("build_tool", "Maven");
        response.put("ci_cd_tools", new String[]{"GitLab", "Jenkins", "SonarQube", "ArgoCD"});
        response.put("monitoring", new String[]{"Prometheus", "Grafana"});
        response.put("platform", "Kubernetes");
        return ResponseEntity.ok(response);
    }

    private String getUptime() {
        long uptime = System.currentTimeMillis() - getStartTime();
        long seconds = uptime / 1000;
        long minutes = seconds / 60;
        long hours = minutes / 60;
        return String.format("%d hours, %d minutes, %d seconds", 
                           hours, minutes % 60, seconds % 60);
    }

    private long getStartTime() {
        return System.currentTimeMillis() - 
               java.lang.management.ManagementFactory.getRuntimeMXBean().getUptime();
    }
}