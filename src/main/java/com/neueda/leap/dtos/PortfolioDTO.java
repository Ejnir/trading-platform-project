package com.neueda.leap.dtos;

import java.math.BigInteger;
import java.util.ArrayList;

public class PortfolioDTO {
    /** Portfolio ID */
    private BigInteger portfolioId;
    /** List of Holdings */
    private ArrayList<HoldingDTO> holdings;
}
