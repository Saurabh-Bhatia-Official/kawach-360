package com.ecms.config;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

@Component
public class LocalApiSecurityFilter extends OncePerRequestFilter {

    private final boolean enforceApiKey;
    private final String configuredApiKey;

    public LocalApiSecurityFilter(
            @Value("${ecms.security.enforce-api-key:false}") boolean enforceApiKey,
            @Value("${ecms.security.api-key:}") String configuredApiKey) {
        this.enforceApiKey = enforceApiKey;
        this.configuredApiKey = configuredApiKey == null ? "" : configuredApiKey;
    }

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain) throws ServletException, IOException {

        // Defensive security headers
        response.setHeader("X-Content-Type-Options", "nosniff");
        response.setHeader("X-Frame-Options", "DENY");
        response.setHeader("Referrer-Policy", "strict-origin-when-cross-origin");
        if (request.getRequestURI().startsWith("/api/")) {
            response.setHeader("Cache-Control", "no-store");
        }

        // Skip auth check for CORS preflight and public health check
        String path = request.getRequestURI();
        if ("OPTIONS".equalsIgnoreCase(request.getMethod())
                || "/api/v1/health".equals(path)
                || path.startsWith("/actuator/")) {
            filterChain.doFilter(request, response);
            return;
        }

        if (enforceApiKey && !configuredApiKey.isBlank() && path.startsWith("/api/")) {
            String supplied = request.getHeader("X-API-Key");
            if (supplied == null || !constantTimeEquals(configuredApiKey, supplied)) {
                response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
                response.setContentType(MediaType.APPLICATION_JSON_VALUE);
                response.getWriter().write("{\"status\":401,\"error\":\"Unauthorized\",\"message\":\"Valid X-API-Key header required.\"}");
                return;
            }
        }

        filterChain.doFilter(request, response);
    }

    private boolean constantTimeEquals(String a, String b) {
        return MessageDigest.isEqual(
                a.getBytes(StandardCharsets.UTF_8),
                b.getBytes(StandardCharsets.UTF_8));
    }
}
