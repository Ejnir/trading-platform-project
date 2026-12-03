package com.neueda.leap.rest;

import com.neueda.leap.DTOs.HoldingResponse;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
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
    private final AccountService accountService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping
    public List<HoldingResponse> getHoldingsByAccountId(@PathVariable("accountId") UUID accountId) {
        accountService.getOwnedAccount(accountId, currentUserProvider.getCurrentUserId(), Investor.class);
        return holdingService.getHoldingsByAccountId(accountId).map(HoldingResponse::from).toList();
    }

}
