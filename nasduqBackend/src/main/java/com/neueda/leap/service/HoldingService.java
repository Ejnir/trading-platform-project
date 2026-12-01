package com.neueda.leap.service;

import com.neueda.leap.entity.Account;
import com.neueda.leap.entity.Holding;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.repo.AccountRepo;
import com.neueda.leap.repo.HoldingRepo;
import com.neueda.leap.repo.InstrumentRepo;
import lombok.AllArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;
import java.util.UUID;
import java.util.stream.Stream;

@AllArgsConstructor
@Service
public class HoldingService {
    private final HoldingRepo holdingRepo;
    private final AccountRepo accountRepo;
    private final InstrumentRepo instrumentRepo;

    public Stream<Holding> getHoldingsByAccountId(UUID accountId) {
        verifyInvestorAccount(accountId);
        return holdingRepo.findByAccountAccountId(accountId).stream();
    }

    @Transactional(readOnly = true)
    public List<Instrument> getHeldInstrumentsForUser(UUID userId) {
        return holdingRepo.findByAccountUserUserId(userId).stream()
                .map(Holding::getInstrument)
                .distinct()
                .toList();
    }

    @Transactional
    public Holding addHolding(UUID accountId, Holding holding) {
        Account account = verifyInvestorAccount(accountId);
        Instrument instrument = instrumentRepo.findById(holding.getInstrument().getInstrumentId())
                        .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Instrument not found"));
        holding.setAccount(account);
        List<Holding> holdings = ((Investor) account).getHoldings();
        boolean newHolding = true;
        Holding existing = null;
        for (Holding h : holdings) {
            if (h.getInstrument().getInstrumentId().equals(instrument.getInstrumentId())) {
                // Add the holding's quantity to the existing holding and calculate a new average price
                h.setAverageCost(calculateAverageCost(holding, h));
                h.setQuantity(h.getQuantity() + holding.getQuantity());
                existing = holdingRepo.save(h);
                newHolding = false;
            }
        }
        if (newHolding) { // Instrument isn't bought yet
            // Persist the holding before it is referenced from the account's collection
            Holding saved = holdingRepo.save(holding);
            holdings.add(saved);
            return saved;
        }
        return existing;
    }

    @Transactional
    public void reduceHolding(UUID accountId, UUID instrumentId, int quantity) {
        Holding holding = holdingRepo.findForUpdateByAccountAndInstrument(accountId, instrumentId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Not enough units to sell"));
        if (holding.getQuantity() < quantity) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Not enough units to sell");
        }

        int remainingQuantity = holding.getQuantity() - quantity;
        if (remainingQuantity == 0) {
            holdingRepo.delete(holding);
        } else {
            holding.setQuantity(remainingQuantity);
            holdingRepo.save(holding);
        }
    }

    // Weighted average of the existing holding (before its quantity is updated) and the newly bought units
    private BigDecimal calculateAverageCost(Holding newHolding, Holding prevHolding) {
        BigDecimal existingValue = prevHolding.getAverageCost().multiply(BigDecimal.valueOf(prevHolding.getQuantity()));
        BigDecimal addedValue = newHolding.getAverageCost().multiply(BigDecimal.valueOf(newHolding.getQuantity()));
        int totalQuantity = prevHolding.getQuantity() + newHolding.getQuantity();
        return existingValue.add(addedValue).divide(BigDecimal.valueOf(totalQuantity), 4, RoundingMode.HALF_UP);
    }

    private Account verifyInvestorAccount(UUID accountId) {
        Account account = accountRepo.findById(accountId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Account not found: " + accountId));
        if (!(account instanceof Investor)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Investor account not found: " + accountId);
        }
        return account;
    }

}
