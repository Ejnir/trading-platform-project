package com.neueda.leap.entity;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.Data;
import lombok.NoArgsConstructor;
import lombok.Getter;
import lombok.Setter;

import java.util.UUID;

@Data
@NoArgsConstructor
@Entity
@Table(name = "users")
public class User {
    @Getter
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID userId;
    @Getter
    @Setter
    @Size(min=8, max=20)
    @NotNull(message = "username is required")
    private String username;
    @Setter
    @NotNull(message = "hashedPassword is required")
    private String hashedPassword;
    @Setter
    @Getter
    @Email
    @NotNull(message = "email is required")
    private String email;

    public User(UUID userId, String username, String hashedPassword, String email) {
        this.userId = userId;
        this.username = username;
        this.hashedPassword = hashedPassword;
        this.email = email;
    }
}
