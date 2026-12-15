package com.neueda.leap.service;

import com.neueda.leap.dtos.data.Quote;
import com.neueda.leap.entity.*;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.enums.Side;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.CashMovementRepo;
import com.neueda.leap.repo.InstrumentRepo;
import com.neueda.leap.enums.OrderStatus;
import com.neueda.leap.repo.OrderEventRepo;
import com.neueda.leap.repo.OrderRepo;
import lombok.AllArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.EnumMap;
import java.util.EnumSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Stream;

@Slf4j
@AllArgsConstructor
@Service
public class OrderService {
    private final OrderRepo orderRepo;
    private final InstrumentRepo instrumentRepo;
    private final AccountRepo accountRepo;
    private final OrderEventRepo orderEventRepo;
    private final CashMovementRepo cashMovementRepo;
    private final HoldingService holdingService;
    private final PriceService priceService;
    private final OrderRejectionRecorder rejectionRecorder;
    private final OrderStatusHistoryService historyService;
    private final FxService fxService;
    private final CashLedger cashLedger;
    private final OrderSubmittedPublisher submittedPublisher;

    public Stream<Order> findByAccountAccountId(UUID accountId) {
        verifyInvestorAccount(accountId);
        return orderRepo.findByAccountAccountId(accountId).stream();
    }

    public Stream<Order> findAllOrdersNewestFirst() {
        return orderRepo.findAllByOrderByTradeDateDesc().stream();
    }

    public Order getOrderById(UUID id) {
        return orderRepo.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found: " + id));
    }

    @Transactional
    public Order placeOrder(UUID accountId, UUID instrumentId, Order order) {
        Investor account = verifyInvestorAccountForUpdate(accountId);
        Instrument instrument = instrumentRepo.findById(instrumentId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Instrument not found: " + instrumentId));
        if (order.getSide() != Side.BUY && order.getSide() != Side.SELL) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Order side must be BUY or SELL");
        }
        order.setAccount(account);
        order.setInstrument(instrument);
        if (order.getSettlementCurrency() == instrument.getCurrency()) {
            order.setSettlementCurrency(null);
        }
        order.setStatus(OrderStatus.SUBMITTED);
        orderRepo.save(order);
        historyService.recordOrderStatus(order.getOrderId(), OrderStatus.SUBMITTED);
                submittedPublisher.publish(order.getOrderId());
                return order;
            }

            // Validates and fills a submitted order; called by the Kafka consumer once the validation delay has elapsed.
    @Transactional
    public void processOrder(UUID orderId) {
        Order loaded = orderRepo.findById(orderId).orElse(null);
        if (loaded == null) {
            return;
        }
        Investor account = verifyInvestorAccountForUpdate(loaded.getAccount().getAccountId());
        // Re-check after taking the account lock: a concurrent cancel may have removed the order.
        if (!orderRepo.existsById(orderId) || loaded.getStatus() != OrderStatus.SUBMITTED) {
            return;
        }
        Order order = loaded;
        order.setAccount(account);
        BigDecimal marketPrice = fetchUnitPrice(order.getInstrument(), heldInstruments(account));
        BigDecimal orderTotal = marketPrice.multiply(BigDecimal.valueOf(order.getQuantity()));

        Funding funding = NO_CONVERSION;
        boolean insufficient;
        if (order.getSide() == Side.BUY) {
            funding = planBuy(account, order, orderTotal);
            insufficient = funding == null;
        } else {
            insufficient = heldQuantity(account, order.getInstrument()) < order.getQuantity();
        }
        if (insufficient) {
            rejectOrder(order, orderTotal);
            return;
        }
        order.setStatus(OrderStatus.ACCEPTED);
        historyService.recordOrderStatus(order.getOrderId(), OrderStatus.ACCEPTED);
        executeOrder(order, marketPrice, orderTotal, funding);
    }

    private int heldQuantity(Investor account, Instrument instrument) {
        return account.getHoldings().stream()
                .filter(h -> h.getInstrument().getInstrumentId().equals(instrument.getInstrumentId()))
                .mapToInt(Holding::getQuantity)
                .sum();
    }

    private void rejectOrder(Order order, BigDecimal orderTotal) {
        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.REJECTED, order.getSide(),
                order.getQuantity(), orderTotal, order.getInstrument(), order.getAccount());
        event.setOrderId(order.getOrderId());
        orderEventRepo.save(event);
        historyService.recordOrderStatus(order.getOrderId(), OrderStatus.REJECTED);
        orderRepo.delete(order);
        log.info("Order {} rejected: {} of {} could not be covered", order.getOrderId(), order.getSide(),
                order.getInstrument().getSymbol());
    }

    @Transactional
    public OrderEvent executeOrder(Order order) {
        Investor account = verifyInvestorAccountForUpdate(order.getAccount().getAccountId());
        order.setAccount(account);
        BigDecimal marketPrice = fetchUnitPrice(order.getInstrument(), heldInstruments(account));
        BigDecimal orderTotal = marketPrice.multiply(BigDecimal.valueOf(order.getQuantity()));
        Funding funding = NO_CONVERSION;
        if (order.getSide() == Side.BUY) {
            funding = planBuy(account, order, orderTotal);
            if (funding == null) {
                rejectInsufficientBuyingPower(order, orderTotal);
            }
        }
        return executeOrder(order, marketPrice, orderTotal, funding);
    }

    // The single conversion a BUY needs at fill time: only the shortfall in the instrument currency is bought.
    private record Funding(Currency source, BigDecimal sourceAmount, BigDecimal shortfall, BigDecimal rate) {}

    private static final Funding NO_CONVERSION = new Funding(null, BigDecimal.ZERO, BigDecimal.ZERO, null);

    // Null when the held balance plus the chosen conversion currency can't cover the total at the current rate.
    private Funding planBuy(Investor account, Order order, BigDecimal orderTotal) {
        Currency currency = order.getInstrument().getCurrency();
        BigDecimal shortfall = orderTotal.subtract(getBuyingPower(account, currency, order.getOrderId()));
        if (shortfall.signum() <= 0) {
            return NO_CONVERSION;
        }
        Currency source = order.getSettlementCurrency();
        if (source == null || source == currency) {
            return null;
        }
        BigDecimal rate = fxService.getRate(source, currency);
        // Rounded up so the credited shortfall is always fully paid for
        BigDecimal sourceAmount = shortfall.divide(rate, 2, RoundingMode.UP);
        if (sourceAmount.compareTo(getBuyingPower(account, source, order.getOrderId())) > 0) {
            return null;
        }
        return new Funding(source, sourceAmount, shortfall, rate);
    }

    private OrderEvent executeOrder(Order order, BigDecimal marketPrice, BigDecimal orderTotal, Funding funding) {
        Investor account = (Investor) order.getAccount();
        Instrument instrument = order.getInstrument();
        Currency currency = instrument.getCurrency();

        if (order.getSide() == Side.BUY) {
            if (funding.source() != null) {
                cashLedger.convert(account, funding.source(), funding.sourceAmount(), currency,
                        funding.shortfall(), funding.rate());
            }
            account.setBalance(currency, account.getBalance(currency).subtract(orderTotal));

            Holding holding = new Holding();
            holding.setInstrument(instrument);
            holding.setAccount(account);
            holding.setQuantity(order.getQuantity());
            holding.setAverageCost(marketPrice);
            holdingService.addHolding(account.getAccountId(), holding);
        } else {
            Currency target = order.getSettlementCurrency();
            boolean convertProceeds = target != null && target != currency;
            // Fetched before any state changes so an unavailable rate leaves the order untouched
            BigDecimal rate = convertProceeds ? fxService.getRate(currency, target) : null;
            holdingService.reduceHolding(account.getAccountId(), instrument.getInstrumentId(), order.getQuantity());
            account.setBalance(currency, account.getBalance(currency).add(orderTotal));
            if (convertProceeds) {
                cashLedger.convert(account, currency, orderTotal, target,
                        orderTotal.multiply(rate).setScale(2, RoundingMode.HALF_DOWN), rate);
            }
        }

        accountRepo.save(account);
        OrderEvent event = new OrderEvent(order.getTradeDate(), OrderStatus.FILLED, order.getSide(), order.getQuantity(), orderTotal, instrument, account);
        event.setOrderId(order.getOrderId());
        historyService.recordOrderStatus(order.getOrderId(), OrderStatus.FILLED);
        orderRepo.delete(order);
        OrderEvent savedEvent = orderEventRepo.save(event);

        CashMovement movement = new CashMovement();
        movement.setAccount(account);
        movement.setMovementType(order.getSide().name());
        // Signed so movements sum to the change in the currency's balance
        movement.setAmount(order.getSide() == Side.BUY ? orderTotal.negate() : orderTotal);
        movement.setCurrency(currency);
        movement.setOrderEvent(savedEvent);
        movement.setOccurredAt(savedEvent.getSettlementDate());
        cashMovementRepo.save(movement);
        return savedEvent;
    }

    public Map<Currency, BigDecimal> getBuyingPowers(Investor account) {
        return getBuyingPowers(account, null);
    }

    public BigDecimal getBuyingPower(Investor account, Currency currency, UUID excludedOrderId) {
        return getBuyingPowers(account, excludedOrderId).get(currency);
    }

    // Excluding an order lets it be validated without reserving funds against itself
    private Map<Currency, BigDecimal> getBuyingPowers(Investor account, UUID excludedOrderId) {
        Map<Currency, BigDecimal> reserved = new EnumMap<>(Currency.class);
        Set<Currency> unpriced = EnumSet.noneOf(Currency.class);
        List<Order> pendingBuys = orderRepo.findByAccountAccountIdAndSideAndStatusIn(
                account.getAccountId(), Side.BUY, List.of(OrderStatus.SUBMITTED, OrderStatus.ACCEPTED));
        if (pendingBuys != null) {
            for (Order pending : pendingBuys) {
                if (pending.getOrderId() != null && pending.getOrderId().equals(excludedOrderId)) {
                    continue;
                }
                Currency currency = pending.getInstrument().getCurrency();
                try {
                    BigDecimal price = fetchUnitPrice(pending.getInstrument());
                    reserved.merge(currency, price.multiply(BigDecimal.valueOf(pending.getQuantity())),
                            BigDecimal::add);
                } catch (RuntimeException unavailablePrice) {
                    unpriced.add(currency);
                }
            }
        }
        Map<Currency, BigDecimal> powers = new EnumMap<>(Currency.class);
        for (Currency currency : Currency.values()) {
            powers.put(currency, unpriced.contains(currency)
                    ? BigDecimal.ZERO
                    : account.getBalance(currency).subtract(reserved.getOrDefault(currency, BigDecimal.ZERO))
                            .max(BigDecimal.ZERO));
        }
        return powers;
    }

    private void rejectInsufficientBuyingPower(Order order, BigDecimal orderTotal) {
        if (TransactionSynchronizationManager.isSynchronizationActive()) {
            TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                @Override
                public void afterCompletion(int status) {
                    rejectionRecorder.recordInsufficientBuyingPower(order, orderTotal);
                }
            });
        } else {
            rejectionRecorder.recordInsufficientBuyingPower(order, orderTotal);
        }
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                "Order rejected: insufficient buying power for this purchase.");
    }

    private BigDecimal fetchUnitPrice(Instrument instrument) {
        return fetchUnitPrice(instrument, List.of());
    }

    private List<Instrument> heldInstruments(Investor account) {
        return account.getHoldings().stream()
                .map(Holding::getInstrument)
                .toList();
    }

    private BigDecimal fetchUnitPrice(Instrument instrument, List<Instrument> heldInstruments) {
        Quote quote = heldInstruments.isEmpty()
            ? priceService.getInstrumentQuote(instrument)
            : priceService.getInstrumentQuote(instrument, heldInstruments);
        if (quote == null || quote.getPrice() == null) {
            throw new IllegalStateException("Price is unavailable for " + instrument.getSymbol());
        }
        return quote.getPrice();
    }

    // Null when the price feed is unavailable so listing orders doesn't fail
    public BigDecimal getUnitPrice(Instrument instrument) {
        try {
            return fetchUnitPrice(instrument);
        } catch (RuntimeException e) {
            return null;
        }
    }

    private static final Set<OrderStatus> CANCELLABLE =
            EnumSet.of(OrderStatus.SUBMITTED, OrderStatus.ACCEPTED, OrderStatus.PARTIALLY_FILLED);

    @Transactional
    public OrderEvent userCancelOrder(UUID orderId) {
        Order order = orderRepo.findById(orderId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found"));
        // Same account lock as processOrder so a cancel and a fill can't both succeed
        accountRepo.findByIdForUpdate(order.getAccount().getAccountId());
        if (!orderRepo.existsById(orderId) || !CANCELLABLE.contains(order.getStatus())) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Order has already been executed or cancelled");
        }
        OrderEvent saved = cancelOrder(order, OrderStatus.USER_CANCELLED);
        log.info("Order {} cancelled by user", orderId);
        return saved;
    }

    @Transactional
    public OrderEvent systemCancelOrder(UUID orderId) {
        Order order = orderRepo.findById(orderId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Order not found"));
        OrderEvent saved = cancelOrder(order, OrderStatus.SYSTEM_CANCELLED);
        log.info("Order {} cancelled by system", orderId);
        return saved;
    }

    private OrderEvent cancelOrder(Order order, OrderStatus status) {
        // Preserve the per-unit reference quote in the existing total amount field for cancellation history.
        BigDecimal unitPrice = getUnitPrice(order.getInstrument());
        BigDecimal estimatedTotal = unitPrice == null
            ? BigDecimal.ZERO
            : unitPrice.multiply(BigDecimal.valueOf(order.getQuantity()));
        OrderEvent event = new OrderEvent(order.getTradeDate(), status, order.getSide(), order.getQuantity(), estimatedTotal, order.getInstrument(), order.getAccount());
        event.setOrderId(order.getOrderId());
        OrderEvent saved = orderEventRepo.save(event);
        historyService.recordOrderStatus(order.getOrderId(), status);
        orderRepo.delete(order);
        return saved;
    }

    private Investor verifyInvestorAccount(UUID accountId) {
        Account account = accountRepo.findById(accountId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Account not found: " + accountId));
        if (!(account instanceof Investor)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Investor account not found: " + accountId);
        }
        return (Investor) account;
    }

    private Investor verifyInvestorAccountForUpdate(UUID accountId) {
        Account account = accountRepo.findByIdForUpdate(accountId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Account not found: " + accountId));
        if (!(account instanceof Investor investor)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Investor account not found: " + accountId);
        }
        return investor;
    }
}
