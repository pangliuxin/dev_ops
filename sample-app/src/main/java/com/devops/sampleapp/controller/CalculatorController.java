package com.devops.sampleapp.controller;

import com.devops.sampleapp.service.CalculatorService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import java.util.HashMap;
import java.util.Map;

/**
 * Calculator Controller for demonstrating REST API endpoints
 */
@RestController
@RequestMapping("/api/calculator")
public class CalculatorController {

    @Autowired
    private CalculatorService calculatorService;

    @GetMapping("/add")
    public ResponseEntity<Map<String, Object>> add(
            @RequestParam int a, 
            @RequestParam int b) {
        Map<String, Object> response = new HashMap<>();
        int result = calculatorService.add(a, b);
        response.put("operation", "addition");
        response.put("operand1", a);
        response.put("operand2", b);
        response.put("result", result);
        response.put("expression", a + " + " + b + " = " + result);
        return ResponseEntity.ok(response);
    }

    @GetMapping("/subtract")
    public ResponseEntity<Map<String, Object>> subtract(
            @RequestParam int a, 
            @RequestParam int b) {
        Map<String, Object> response = new HashMap<>();
        int result = calculatorService.subtract(a, b);
        response.put("operation", "subtraction");
        response.put("operand1", a);
        response.put("operand2", b);
        response.put("result", result);
        response.put("expression", a + " - " + b + " = " + result);
        return ResponseEntity.ok(response);
    }

    @GetMapping("/multiply")
    public ResponseEntity<Map<String, Object>> multiply(
            @RequestParam int a, 
            @RequestParam int b) {
        Map<String, Object> response = new HashMap<>();
        int result = calculatorService.multiply(a, b);
        response.put("operation", "multiplication");
        response.put("operand1", a);
        response.put("operand2", b);
        response.put("result", result);
        response.put("expression", a + " × " + b + " = " + result);
        return ResponseEntity.ok(response);
    }

    @GetMapping("/divide")
    public ResponseEntity<Map<String, Object>> divide(
            @RequestParam int a, 
            @RequestParam int b) {
        try {
            Map<String, Object> response = new HashMap<>();
            double result = calculatorService.divide(a, b);
            response.put("operation", "division");
            response.put("operand1", a);
            response.put("operand2", b);
            response.put("result", result);
            response.put("expression", a + " ÷ " + b + " = " + result);
            return ResponseEntity.ok(response);
        } catch (IllegalArgumentException e) {
            Map<String, Object> errorResponse = new HashMap<>();
            errorResponse.put("error", e.getMessage());
            errorResponse.put("operation", "division");
            errorResponse.put("operand1", a);
            errorResponse.put("operand2", b);
            return ResponseEntity.badRequest().body(errorResponse);
        }
    }

    @GetMapping("/factorial")
    public ResponseEntity<Map<String, Object>> factorial(@RequestParam int n) {
        try {
            Map<String, Object> response = new HashMap<>();
            long result = calculatorService.factorial(n);
            response.put("operation", "factorial");
            response.put("operand", n);
            response.put("result", result);
            response.put("expression", n + "! = " + result);
            return ResponseEntity.ok(response);
        } catch (IllegalArgumentException e) {
            Map<String, Object> errorResponse = new HashMap<>();
            errorResponse.put("error", e.getMessage());
            errorResponse.put("operation", "factorial");
            errorResponse.put("operand", n);
            return ResponseEntity.badRequest().body(errorResponse);
        }
    }

    @GetMapping("/prime")
    public ResponseEntity<Map<String, Object>> isPrime(@RequestParam int n) {
        Map<String, Object> response = new HashMap<>();
        boolean result = calculatorService.isPrime(n);
        response.put("operation", "prime_check");
        response.put("operand", n);
        response.put("result", result);
        response.put("message", n + " is " + (result ? "" : "not ") + "a prime number");
        return ResponseEntity.ok(response);
    }
}