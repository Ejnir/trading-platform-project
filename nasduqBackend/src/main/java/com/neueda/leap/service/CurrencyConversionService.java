package com.neueda.leap.service;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.enums.AccountStatus;
import com.neueda.leap.enums.Currency;
import com.neueda.leap.repo.AccountRepo;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.UUID;

@Service
@AllArgsConstructor
public class CurrencyConversionService {
    private final AccountRepo accountRepo;
    private final OrderService orderService;
    private final FxService fxService;
    private final CashLedger cashLedger;

    // amount is in the `from` currency; funds reserved by pending buy orders can't be converted away
    @Transactional
    public Investor convert(UUID accountId, UUID userId, Currency from, Currency to, BigDecimal amount) {
        if (from == to) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Choose two different currencies.");
        }
        Account account = accountRepo.findByIdForUpdate(accountId)
                .filter(a -> a.getUser().getUserId().equals(userId))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Account not found: " + accountId));
        if (!(account instanceof Investor investor)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Only investor accounts can convert currency.");
        }
        if (investor.getAccountStatus() != AccountStatus.ACTIVE) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Account is not active.");
        }
        if (amount.compareTo(orderService.getBuyingPower(investor, from, null)) > 0) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Insufficient " + from + " balance.");
        }
        BigDecimal rate = fxService.getRate(from, to);
        BigDecimal credit = amount.multiply(rate).setScale(2, RoundingMode.HALF_DOWN);
        if (credit.signum() <= 0) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Amount is too small to convert.");
        }
        cashLedger.convert(investor, from, amount, to, credit, rate);
        return accountRepo.save(investor);
    }
}
