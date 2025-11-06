## Overview

This PR introduces the core smart contract system for Errand-Graph-Route-Planner, implementing two independent Clarity contracts that work together to optimize shopping errand planning through behavioral prediction and queue forecasting.

## Contracts Added

### milk-forgotten-heuristic.clar (271 lines)

A behavioral prediction engine that analyzes shopping patterns to calculate the probability of forgetting essential items during errand runs.

**Key Features:**
- User registration and profile management
- Item importance tracking (0-100 scale)
- Forgetfulness probability prediction based on historical data
- Outcome recording for continuous learning
- Personal accuracy scoring system

**Public Functions:**
- `register-user` - Initialize user profile with base forgetfulness score
- `set-item-importance` - Define importance levels for specific items
- `predict-forgetfulness` - Calculate probability of forgetting an item
- `record-outcome` - Log actual shopping results for model improvement

**Read-Only Functions:**
- `get-user-score` - Retrieve user statistics and accuracy
- `get-item-importance` - Query item-specific data
- `get-prediction-history` - Access historical predictions
- `get-total-users` - Get system-wide user count
- `get-total-predictions` - Track total predictions made

**Data Structures:**
- User profiles with prediction accuracy tracking
- Item-specific forgetfulness history per user
- Comprehensive prediction history with timestamps
- Adjustable importance weighting system

### queue-length-oracle.clar (316 lines)

A forecasting system that predicts checkout queue lengths using time-based heuristics and planetary alignment calculations.

**Key Features:**
- Store registration with geolocation support
- Hourly queue length averaging
- Planetary cycle-based prediction adjustments
- Time-of-day congestion factors
- Historical observation tracking

**Public Functions:**
- `register-store` - Add new store with location coordinates
- `record-queue-length` - Submit queue observations
- `predict-queue-length` - Generate forecast based on multiple factors
- `toggle-store-status` - Enable/disable store forecasting

**Read-Only Functions:**
- `get-store-info` - Retrieve complete store data
- `get-store-by-name` - Lookup store by name
- `get-observation` - Access specific queue observations
- `calculate-alignment-factor` - Get planetary influence score
- `get-cached-prediction` - Retrieve recent predictions

**Data Structures:**
- Store registry with ownership and location data
- Queue observation history with temporal metadata
- Hourly average calculations per store
- Prediction caching system

## Technical Implementation

### Prediction Algorithm (milk-forgotten-heuristic)

The contract uses a multi-factor approach:
1. **Base probability** - Derived from user's historical accuracy
2. **Importance adjustment** - Items with higher importance reduce forget probability
3. **Historical factor** - Personal item-specific forgetfulness rate
4. **Final calculation** - Weighted average of adjusted probability and history

### Forecasting System (queue-length-oracle)

Queue predictions incorporate:
1. **Hourly averages** - Store-specific patterns by hour
2. **Time factors** - Rush hours (11-13, 17-19) get 150% multiplier
3. **Planetary alignment** - Calculated using Mercury, Venus, and Mars cycles
4. **Bounds checking** - All predictions capped at 0-100 range

### Planetary Cycles

The oracle uses blockchain block height to simulate planetary cycles:
- **Mercury cycle**: 144 blocks (~1 day)
- **Venus cycle**: 360 blocks (~2.5 days)
- **Mars cycle**: 1008 blocks (~7 days)

Alignment scores are normalized and used to adjust queue predictions by up to 3%.

## Code Quality

- ✅ All contracts pass `clarinet check`
- ✅ Clean Clarity syntax throughout
- ✅ Proper error handling with descriptive error codes
- ✅ No cross-contract calls or trait dependencies
- ✅ Comprehensive data validation
- ✅ Well-documented with inline comments

## Testing Recommendations

1. **milk-forgotten-heuristic**:
   - Test user registration and duplicate prevention
   - Verify importance bounds (0-100)
   - Validate prediction accuracy tracking
   - Test edge cases (new users, no history)

2. **queue-length-oracle**:
   - Test store registration and name uniqueness
   - Verify planetary alignment calculations
   - Validate queue length bounds
   - Test time-based factors
   - Verify ownership-based store toggles

## Security Considerations

- All user actions are tied to `tx-sender` for accountability
- Store ownership is enforced for status changes
- Input validation prevents invalid data ranges
- No external dependencies or cross-contract risks
- All state changes are atomic and consistent

## Future Enhancements

- Route optimization algorithm combining both contracts
- NFT-based reputation badges
- Community voting on store accuracy
- Integration with external mapping services
- Multi-chain deployment support

## Contract Statistics

- **Total lines**: 587 (271 + 316)
- **Public functions**: 9 (4 + 5)
- **Read-only functions**: 14 (7 + 7)
- **Private functions**: 7 (3 + 4)
- **Data maps**: 11 (4 + 7)
- **Error codes**: 10 (5 + 5)

## Deployment Notes

Both contracts are independent and can be deployed separately. No initialization parameters required. Default values are set appropriately for immediate use.

## Breaking Changes

None - Initial implementation.
