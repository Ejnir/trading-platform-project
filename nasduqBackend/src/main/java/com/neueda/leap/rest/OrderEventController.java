package com.neueda.leap.rest;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.entity.TradingHead;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.OrderEventService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/order-events")
@AllArgsConstructor
public class OrderEventController {

    private final OrderEventService orderEventService;
    private final AccountService accountService;
    private final CurrentUserProvider currentUserProvider;

    @GetMapping
    public List<OrderEvent> getAllOrderEvents(@RequestParam(name = "accountId", required = false) UUID accountId) {
        UUID userId = currentUserProvider.getCurrentUserId();
        if (accountId != null) {
            Account account = accountService.getOwnedAccount(accountId, userId);
            // A trading head account sees every account's orders; other accounts only their own.
            if (account instanceof TradingHead) {
                return orderEventService.getAllOrderEventsNewestFirst();
            }
            return orderEventService.getOrderEventsByAccountId(accountId);
        }
        return accountService.getAccountsForUser(userId)
                .flatMap(a -> orderEventService.getOrderEventsByAccountId(a.getAccountId()).stream())
                .toList();
    }
}
