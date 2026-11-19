package com.neueda.leap.DTOs.data;

import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class QuoteResult {
    private String symbol;
    private String source;
    private boolean stale;
    private Quote quote;

    private ErrorDetails error;
}