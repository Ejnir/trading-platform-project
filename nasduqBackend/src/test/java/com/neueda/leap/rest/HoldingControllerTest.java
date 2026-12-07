package com.neueda.leap.rest;

import com.neueda.leap.entity.Holding;
import com.neueda.leap.entity.Instrument;
import com.neueda.leap.entity.Investor;
import com.neueda.leap.entity.Market;
import com.neueda.leap.entity.StockExchange;
import com.neueda.leap.service.AccountService;
import com.neueda.leap.service.CurrentUserProvider;
import com.neueda.leap.service.HoldingService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.http.HttpStatus;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.web.server.ResponseStatusException;

import java.math.BigDecimal;
import java.util.UUID;
import java.util.stream.Stream;

import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@WebMvcTest(HoldingController.class)
class HoldingControllerTest {

    private final UUID user = new UUID(6, 7);
    private final UUID accountId = new UUID(7, 6);
    private final UUID wrongAccountId = new UUID(67, 7);
    private final UUID instrumentId = new UUID(6767, 6767);

    @Autowired
    private MockMvc mockMvc;
    @MockitoBean
    private HoldingService holdingService;
    @MockitoBean
    private AccountService accountService;
    @MockitoBean
    private CurrentUserProvider currentUserProvider;

    private Holding holding;

    @BeforeEach
    void setUp() {
        Investor account = new Investor();
        account.setAccountName("main");
        StockExchange exchange = new StockExchange();
        exchange.setName("NASDAQ");
        exchange.setMarket(new Market());
        Instrument instrument = new Instrument();
        instrument.setInstrumentId(instrumentId);
        instrument.setSymbol("AAPL");
        instrument.setExchange(exchange);

        holding = new Holding();
        ReflectionTestUtils.setField(holding, "holdingId", new UUID(1, 1));
        holding.setAccount(account);
        holding.setInstrument(instrument);
        holding.setQuantity(5);
        holding.setAverageCost(new BigDecimal("10"));

        when(currentUserProvider.getCurrentUserId()).thenReturn(user);
    }

    @Test
    void testGetHoldingsByAccountId() throws Exception {
        when(accountService.getOwnedAccount(accountId, user)).thenReturn(new Investor());
        when(holdingService.getHoldingsByAccountId(accountId)).thenReturn(Stream.of(holding));

        mockMvc.perform(get("/accounts/" + accountId + "/holdings"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].instrumentSymbol").value("AAPL"))
                .andExpect(jsonPath("$[0].exchangeName").value("NASDAQ"))
                .andExpect(jsonPath("$[0].accountName").value("main"))
                .andExpect(jsonPath("$[0].quantity").value(5));
    }

    @Test
    void testGetHoldingsForUnownedAccount() throws Exception {
        when(accountService.getOwnedAccount(wrongAccountId, user, Investor.class))
                .thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));

        mockMvc.perform(get("/accounts/" + wrongAccountId + "/holdings"))
                .andExpect(status().isNotFound());
    }

    @Test
    void testGetHoldingsForNonInvestorAccount() throws Exception {
        when(accountService.getOwnedAccount(accountId, user, Investor.class))
                .thenThrow(new ResponseStatusException(HttpStatus.FORBIDDEN));

        mockMvc.perform(get("/accounts/" + accountId + "/holdings"))
                .andExpect(status().isForbidden());
    }
}
