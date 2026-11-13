package com.neueda.leap.entity;

import java.util.List;
import java.util.UUID;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToMany;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

@Entity
@Getter
@Table(name = "companies")
public class Company {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID companyId;

    @Setter
    @Column(nullable = false)
    private String name;

    @Setter
    @OneToMany(mappedBy = "company")
    @JsonIgnore
    private List<Instrument> instruments;

    @Setter
    @ManyToOne
    @JoinColumn(name = "market_id", nullable = false)
    @JsonIgnore
    private Market market;
}
