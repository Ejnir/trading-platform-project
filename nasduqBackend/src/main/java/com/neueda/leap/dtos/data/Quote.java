package com.neueda.leap.dtos.data;

import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;
import lombok.Data;

import java.math.BigDecimal;
import java.time.Instant;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Data
public class Quote {
    private String symbol;
    private BigDecimal price;
    private String currency;
    private Double change;
    private Double changePercent;
    private Double previousClose;
    private Instant asOf;
    private String marketState;
}