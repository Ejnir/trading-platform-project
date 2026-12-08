package com.neueda.leap.config;

import com.neueda.leap.service.CurrentUserProvider;
import lombok.AllArgsConstructor;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/** Requires a valid JWT on every API route; per-resource ownership is checked in the controllers. */
@Configuration
@AllArgsConstructor
public class AuthConfig implements WebMvcConfigurer {
    private final CurrentUserProvider currentUserProvider;

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(new org.springframework.web.servlet.HandlerInterceptor() {
            @Override
            public boolean preHandle(jakarta.servlet.http.HttpServletRequest request,
                                     jakarta.servlet.http.HttpServletResponse response, Object handler) {
                if (!"OPTIONS".equalsIgnoreCase(request.getMethod())) {
                    currentUserProvider.getCurrentUserId();
                }
                return true;
            }
        }).addPathPatterns("/accounts/**", "/markets/**", "/order-events/**", "/users/**", "/fx/**", "/insights/**");
    }
}
