package com.neueda.leap.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.Size;
import lombok.NoArgsConstructor;
import lombok.Getter;
import lombok.Setter;

import java.util.List;
import java.util.UUID;
import com.neueda.leap.enums.UserRole;

@Entity
@Getter
@NoArgsConstructor
@Table(name = "users")
public class User {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID userId;

    @Setter
    @Column(nullable = false)
    @Size(min=8, max=20)
    private String username;

    @Setter
    @Column(nullable = false)
    private String hashedPassword;

    @Setter
    @Column(nullable = false)
    @Email
    private String email;

    @Setter
    @Column(name = "session_version", nullable = false, columnDefinition = "integer not null default 0")
    private int sessionVersion;

    @Setter
    @OneToMany(mappedBy = "user")
    private List<Account> accounts;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private UserRole role;

    public User(UUID userId, String username, String hashedPassword, String email) {
        this.userId = userId;
        this.username = username;
        this.hashedPassword = hashedPassword;
        this.email = email;
        this.role = UserRole.USER;
    }
}
