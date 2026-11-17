package com.neueda.leap.rest;

import com.neueda.leap.DTOs.HoldingResponse;
import com.neueda.leap.service.HoldingService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/accounts/{accountId}/holdings")
@AllArgsConstructor
public class HoldingController {
    private final HoldingService holdingService;

    @GetMapping
    public List<HoldingResponse> getHoldingsByAccountId(@PathVariable("accountId") UUID accountId) {
        return holdingService.getHoldingsByAccountId(accountId).map(HoldingResponse::from).toList();
    }

}
