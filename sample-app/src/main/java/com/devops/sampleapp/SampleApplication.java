package com.devops.sampleapp;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

/**
 * DevOps Sample Application
 * 
 * This is a simple Spring Boot application for demonstrating CI/CD pipeline
 * with GitLab, Jenkins, SonarQube, ArgoCD, and Kubernetes.
 */
@SpringBootApplication
public class SampleApplication {

    public static void main(String[] args) {
        SpringApplication.run(SampleApplication.class, args);
    }
}