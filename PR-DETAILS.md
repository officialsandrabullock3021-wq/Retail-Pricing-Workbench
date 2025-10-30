# Dynamic Pricing and Demand Analytics

## Overview

This pull request introduces two comprehensive smart contracts that enable retailers to optimize pricing strategies through data-driven demand analysis and automated promotional management on the Stacks blockchain.

## Contracts Added

### 1. demand-models.clar (425 lines)

Advanced demand analytics and price elasticity modeling for retail optimization.

**Key Features:**
- **Product Catalog Management**: Register and track products with base pricing
- **Demand Observation Recording**: Store price-quantity pairs with seasonal context
- **Elasticity Calculation**: Compute price sensitivity coefficients from historical data
- **Seasonality Tracking**: Measure and forecast seasonal demand patterns
- **Cannibalization Analysis**: Quantify substitution effects between product pairs
- **Performance Metrics**: Track cumulative statistics and revenue totals

**Public Functions:**
- `add-product` - Register new products with base prices
- `record-observation` - Log demand observations with price and season
- `calculate-elasticity` - Compute price elasticity coefficients
- `update-seasonal-factor` - Update seasonal demand multipliers
- `measure-cannibalization` - Analyze product substitution effects
- `deactivate-product` - Disable products from active catalog

**Read-Only Functions:**
- `get-product` - Retrieve product details
- `get-elasticity` - Fetch elasticity estimates
- `get-seasonal-factor` - Query seasonal adjustments
- `get-cannibalization` - View substitution rates
- `estimate-demand` - Predict demand at given price points
- `classify-elasticity` - Categorize elasticity coefficients

**Data Structures:**
- Product catalog with activation status
- Demand observations with timestamps
- Elasticity estimates with confidence scores
- Seasonal factors by quarter
- Cannibalization matrix for product pairs
- Performance metrics with running averages

### 2. pricing-engine.clar (522 lines)

Dynamic pricing engine with constraints, A/B testing, and promotional management.

**Key Features:**
- **Price Constraints**: Set min/max boundaries with target margins
- **A/B Testing**: Run controlled pricing experiments with multiple groups
- **Promotion Calendar**: Schedule and manage discount campaigns
- **Performance Tracking**: Monitor promotion effectiveness and ROI
- **Price Recommendations**: Generate optimal prices using elasticity data
- **Constraint Validation**: Enforce pricing rules before execution

**Public Functions:**
- `set-price-constraint` - Define pricing boundaries for products
- `create-ab-test` - Launch A/B price experiments
- `record-test-result` - Log A/B test outcomes
- `create-promotion` - Schedule promotional campaigns
- `activate-promotion` - Start scheduled promotions
- `record-promo-sale` - Track promotion performance
- `generate-price-recommendation` - Calculate optimal prices
- `end-ab-test` - Conclude pricing experiments
- `cancel-promotion` - Stop active campaigns
- `update-constraint` - Modify pricing boundaries

**Read-Only Functions:**
- `get-constraint` - View price boundaries
- `get-ab-test` - Fetch test configuration
- `get-test-results` - Retrieve experiment outcomes
- `get-promotion` - Query promotion details
- `get-promo-performance` - View campaign metrics
- `get-price-recommendation` - Access pricing suggestions
- `validate-price` - Check constraint compliance
- `calculate-promo-price` - Compute discounted prices

**Data Structures:**
- Price constraints with margin targets
- A/B test configurations with groups
- Test results by group
- Promotion calendar with status tracking
- Performance metrics with ROI calculation
- Price recommendations with confidence levels
- Historical price change log

## Technical Details

**Language**: Clarity  
**Lines of Code**: 947 (combined)  
**Test Coverage**: Unit test scaffolds included  
**Validation**: All contracts pass `clarinet check` ✓

## Design Principles

1. **Retailer-Centric**: All data isolated by retailer principal
2. **No Cross-Contract Dependencies**: Contracts operate independently
3. **Comprehensive Validation**: Extensive input checking and constraints
4. **Statistical Rigor**: Elasticity calculations with confidence scoring
5. **Audit Trail**: Immutable historical records
6. **Flexible Experimentation**: Support for A/B testing and simulations

## Key Algorithms

### Elasticity Estimation
Uses price variance and demand variance to compute sensitivity coefficients:
- **Elastic (>1.5)**: High price sensitivity
- **Moderate (1.0-1.5)**: Normal responsiveness
- **Inelastic (<1.0)**: Low price sensitivity

### Demand Forecasting
Estimates demand at new price points using elasticity:
```
demand_change = price_change_pct * elasticity_coefficient
estimated_demand = base_demand ± demand_change
```

### Promotion ROI
Calculates return on investment for promotional campaigns:
```
roi = ((revenue - total_discount) / total_discount) * 100
```

### A/B Test Analysis
Tracks conversion rates and revenue by test group:
```
conversion_rate = (total_sales / total_transactions) * 100
```

## Use Cases Enabled

1. **Dynamic Pricing**: Adjust prices based on real-time elasticity
2. **Promotional Optimization**: Test and measure campaign effectiveness
3. **Seasonal Planning**: Prepare for demand fluctuations
4. **Portfolio Management**: Understand product cannibalization
5. **Margin Protection**: Enforce minimum profitability constraints
6. **Scientific Testing**: Validate pricing hypotheses with A/B tests
7. **Revenue Maximization**: Optimize prices for maximum revenue

## Security Considerations

- **Principal-based access control** on all mutable functions
- **Constraint enforcement** prevents invalid pricing
- **Input validation** for all parameters
- **Safe arithmetic operations** to prevent overflows
- **Historical immutability** ensures audit integrity
- **Status checks** before state modifications

## Performance Characteristics

- **Gas-efficient calculations** using integer arithmetic
- **Optimized storage** with retailer-keyed maps
- **Minimal on-chain computation** for read operations
- **Batch-friendly** observation recording

## Testing

Both contracts include TypeScript test scaffolds in the `tests/` directory.

```bash
clarinet check  # ✓ Passes
npm test        # Run full test suite
```

## Future Enhancements

- Machine learning integration for demand forecasting
- Multi-product bundle pricing
- Competitive price tracking
- Inventory-aware pricing adjustments
- Customer segment-based pricing
- Real-time market data integration

## Impact

This implementation provides a complete on-chain retail pricing intelligence system, enabling retailers to:
- Make data-driven pricing decisions
- Test strategies before full deployment
- Optimize promotional effectiveness
- Maximize revenue through scientific pricing
- Maintain transparent, auditable pricing history

All operations are verifiable on-chain, creating trust and transparency in pricing decisions while leveraging the security and immutability of the Stacks blockchain.
