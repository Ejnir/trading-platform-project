package com.neueda.leap.rest;

import com.neueda.leap.dtos.OrderCreateRequest;
import com.neueda.leap.dtos.OrderResponse;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Order;
import com.neueda.leap.entity.OrderEvent;
import com.neueda.leap.entity.TradingHead;
import jakarta.validation.Valid;
import com.neueda.leap.repo.OrderRepo;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.OrderService;
import com.neueda.leap.service.OrderStatusHistoryService;
import com.neueda.leap.dtos.StatusChange;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/accounts/{accountId}/orders")
@AllArgsConstructor
public class OrderController {

    private final OrderService orderService;
    private final AccountService accountService;
    private final CurrentUserProvider currentUserProvider;
    private final OrderStatusHistoryService historyService;

    @GetMapping
    public List<OrderResponse> getOrdersByAccountId(@PathVariable("accountId") UUID accountId) {
        Account account = accountService.getOwnedAccount(accountId, currentUserProvider.getCurrentUserId());
        List<Order> orders;
        if (account instanceof TradingHead) {
            orders = orderService.findAllOrdersNewestFirst().toList();
        } else if (account instanceof Investor) {
            orders = orderService.findByAccountAccountId(accountId).toList();
        } else {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "This account type cannot access orders.");
        }
        Map<UUID, List<StatusChange>> history = historyService.historyByOrder(
                orders.stream().map(Order::getOrderId).toList());
        return orders.stream()
                .map(order -> OrderResponse.from(order, orderService.getUnitPrice(order.getInstrument()),
                        history.getOrDefault(order.getOrderId(), List.of())))
                .toList();
    }

    @GetMapping("/{orderId}")
    public OrderResponse getOrderById(@PathVariable("accountId") UUID accountId, @PathVariable("orderId") UUID id) {
        return OrderResponse.from(getOwnedOrder(accountId, id));
    }

    @PostMapping
    public OrderResponse placeOrder(@PathVariable("accountId") UUID accountId,
                                    @Valid @RequestBody OrderCreateRequest request) {
        requireOwnedAccount(accountId);
        // We don't know the account and instrument from the given ids exist yet
        // Rather than checking that they exist in the repo here, we use a no-args constructor
        // And set the fields we know for sure, then pass the validation logic to the service
        Order order = new Order();
        order.setSide(request.side());
        order.setQuantity(request.quantity());
        order.setSettlementCurrency(request.settlementCurrency());
        order.setTradeDate(Instant.now());
        return OrderResponse.from(orderService.placeOrder(accountId, request.instrumentId(), order));
    }

    @DeleteMapping("/{orderId}")
    @Transactional
    public OrderEvent cancelOrder(@PathVariable("accountId") UUID accountId, @PathVariable("orderId") UUID orderId) {
        getOwnedOrder(accountId, orderId);
        return orderService.userCancelOrder(orderId);
    }

    private void requireOwnedAccount(UUID accountId) {
        accountService.getOwnedAccount(accountId, currentUserProvider.getCurrentUserId(), Investor.class);
    }

    private Order getOwnedOrder(UUID accountId, UUID orderId) {
        requireOwnedAccount(accountId);
        Order order = orderService.getOrderById(orderId);
        if (!order.getAccount().getAccountId().equals(accountId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found: " + orderId);
        }
        return order;
    }
}
