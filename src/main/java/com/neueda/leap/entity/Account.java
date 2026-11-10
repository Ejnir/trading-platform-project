package com.neueda.leap.entity;

import com.fasterxml.jackson.annotation.JsonSubTypes;
import com.fasterxml.jackson.annotation.JsonTypeInfo;
import com.neueda.leap.enums.AccountStatus;
import com.neueda.leap.enums.Role;
import jakarta.persistence.*;
import jakarta.validation.constraints.NotNull;
import lombok.Data;
import lombok.Getter;
import lombok.Setter;

import java.math.BigDecimal;

import java.util.List;
import java.util.UUID;

@Data
@Entity
@Table(name = "accounts")
@JsonTypeInfo(use = JsonTypeInfo.Id.NAME, include = JsonTypeInfo.As.EXISTING_PROPERTY, property = "role", visible = true)
@JsonSubTypes({
        @JsonSubTypes.Type(value = Investor.class, name = "INVESTOR")
})
public abstract class Account {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID accountId;
    @Getter
    @Setter
    @NotNull(message = "userId is required")
    private UUID userId;
    @Getter
    @Setter
    @NotNull(message = "accountName is required")
    private String accountName;
    @Getter
    @Setter
    @NotNull(message = "role is required")
    private Role role;
}
