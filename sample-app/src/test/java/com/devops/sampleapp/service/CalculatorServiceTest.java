package com.devops.sampleapp.service;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.DisplayName;
import static org.junit.jupiter.api.Assertions.*;

/**
 * Unit tests for CalculatorService
 */
class CalculatorServiceTest {

    private CalculatorService calculatorService;

    @BeforeEach
    void setUp() {
        calculatorService = new CalculatorService();
    }

    @Test
    @DisplayName("Addition should return correct sum")
    void testAdd() {
        assertEquals(5, calculatorService.add(2, 3));
        assertEquals(0, calculatorService.add(-1, 1));
        assertEquals(-5, calculatorService.add(-2, -3));
    }

    @Test
    @DisplayName("Subtraction should return correct difference")
    void testSubtract() {
        assertEquals(1, calculatorService.subtract(3, 2));
        assertEquals(-2, calculatorService.subtract(-1, 1));
        assertEquals(1, calculatorService.subtract(-2, -3));
    }

    @Test
    @DisplayName("Multiplication should return correct product")
    void testMultiply() {
        assertEquals(6, calculatorService.multiply(2, 3));
        assertEquals(0, calculatorService.multiply(0, 5));
        assertEquals(-6, calculatorService.multiply(-2, 3));
        assertEquals(6, calculatorService.multiply(-2, -3));
    }

    @Test
    @DisplayName("Division should return correct quotient")
    void testDivide() {
        assertEquals(2.0, calculatorService.divide(6, 3), 0.001);
        assertEquals(2.5, calculatorService.divide(5, 2), 0.001);
        assertEquals(-2.0, calculatorService.divide(-6, 3), 0.001);
    }

    @Test
    @DisplayName("Division by zero should throw exception")
    void testDivideByZero() {
        IllegalArgumentException exception = assertThrows(
            IllegalArgumentException.class, 
            () -> calculatorService.divide(5, 0)
        );
        assertEquals("Division by zero is not allowed", exception.getMessage());
    }

    @Test
    @DisplayName("Factorial should return correct result")
    void testFactorial() {
        assertEquals(1, calculatorService.factorial(0));
        assertEquals(1, calculatorService.factorial(1));
        assertEquals(2, calculatorService.factorial(2));
        assertEquals(6, calculatorService.factorial(3));
        assertEquals(24, calculatorService.factorial(4));
        assertEquals(120, calculatorService.factorial(5));
    }

    @Test
    @DisplayName("Factorial of negative number should throw exception")
    void testFactorialNegative() {
        IllegalArgumentException exception = assertThrows(
            IllegalArgumentException.class, 
            () -> calculatorService.factorial(-1)
        );
        assertEquals("Factorial is not defined for negative numbers", exception.getMessage());
    }

    @Test
    @DisplayName("Prime number check should return correct result")
    void testIsPrime() {
        assertFalse(calculatorService.isPrime(0));
        assertFalse(calculatorService.isPrime(1));
        assertTrue(calculatorService.isPrime(2));
        assertTrue(calculatorService.isPrime(3));
        assertFalse(calculatorService.isPrime(4));
        assertTrue(calculatorService.isPrime(5));
        assertFalse(calculatorService.isPrime(6));
        assertTrue(calculatorService.isPrime(7));
        assertFalse(calculatorService.isPrime(8));
        assertFalse(calculatorService.isPrime(9));
        assertFalse(calculatorService.isPrime(10));
        assertTrue(calculatorService.isPrime(11));
        assertTrue(calculatorService.isPrime(13));
        assertTrue(calculatorService.isPrime(17));
        assertTrue(calculatorService.isPrime(19));
        assertFalse(calculatorService.isPrime(20));
    }
}