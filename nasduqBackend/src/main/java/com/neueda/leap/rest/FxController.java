package com.neueda.leap.rest;

import com.neueda.leap.enums.Currency;
import com.neueda.leap.service.FxService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.math.BigDecimal;
import java.util.Map;

@RestController
@RequestMapping("/fx")
@AllArgsConstructor
public class FxController {
    private final FxService fxService;

    // Units of `to` per one unit of each currency
    @GetMapping("/rates")
    public Map<Currency, BigDecimal> getRates(@RequestParam("to") Currency to) {
        return fxService.getRatesTo(to);
    }
}
