# Errand-Graph-Route-Planner

## Overview

Errand-Graph-Route-Planner is a Clarity smart contract system that computes the optimal path through multiple stores and locations. This decentralized solution helps users plan their shopping errands efficiently by analyzing routes and providing predictive insights about common shopping behaviors.

## Description

Computes the optimal path through five stores and one regret.

The system combines graph-based route optimization with behavioral prediction to create a comprehensive errand planning solution on the Stacks blockchain.

## Smart Contracts

### 1. milk-forgotten-heuristic

**Purpose:** Predicts the probability of forgetting the main item

This contract analyzes shopping patterns and user behavior to calculate the likelihood of forgetting essential items during errand runs. It maintains a reputation system and prediction history to improve accuracy over time.

**Key Features:**
- User profile management with forgetfulness scores
- Item importance tracking and probability calculations
- Historical prediction logging
- Reputation-based accuracy scoring

### 2. queue-length-oracle

**Purpose:** Forecasts checkout lines based on planetary alignment

This contract provides predictions for checkout queue lengths at various stores using time-based heuristics and store congestion patterns. It helps users plan their visits during optimal times.

**Key Features:**
- Store registration and management
- Time-based queue length predictions
- Historical queue data tracking
- Planetary alignment calculations for forecasting

## Architecture

The system consists of two independent contracts that work together to provide comprehensive errand planning:

1. **milk-forgotten-heuristic** - Behavioral prediction engine
2. **queue-length-oracle** - Queue forecasting system

Both contracts are designed to be standalone and do not have cross-contract dependencies, making them modular and easy to maintain.

## Technical Stack

- **Language:** Clarity
- **Blockchain:** Stacks
- **Development Tool:** Clarinet
- **Testing Framework:** Vitest

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd Errand-Graph-Route-Planner
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

## Usage

### Running Tests

```bash
npm test
```

### Checking Contracts

```bash
clarinet check
```

### Local Development

```bash
clarinet console
```

## Contract Functions

### milk-forgotten-heuristic

- `register-user` - Register a new user profile
- `set-item-importance` - Set importance level for specific items
- `predict-forgetfulness` - Calculate probability of forgetting an item
- `record-outcome` - Record actual shopping outcome for learning
- `get-user-score` - Retrieve user's forgetfulness score

### queue-length-oracle

- `register-store` - Add a new store to the system
- `predict-queue-length` - Get queue length prediction for a store
- `record-queue-length` - Record actual queue length observations
- `get-store-info` - Retrieve store information and statistics
- `calculate-alignment-factor` - Get planetary alignment influence

## Data Structures

### User Profile
- Principal address
- Total predictions made
- Correct predictions count
- Forgetfulness score (0-100)

### Store Data
- Store ID
- Name
- Location coordinates
- Average queue length
- Last updated timestamp

## Security Considerations

- All user data is tied to Stacks principal addresses
- Only authorized users can update their own profiles
- Store data can only be modified by contract owner
- All predictions are permanently recorded on-chain

## Development

### Project Structure

```
Errand-Graph-Route-Planner/
├── contracts/
│   ├── milk-forgotten-heuristic.clar
│   └── queue-length-oracle.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
└── package.json
```

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` before submitting pull requests.

## License

MIT License

## Support

For issues and questions, please open an issue in the GitHub repository.

## Roadmap

- [ ] Multi-store route optimization algorithm
- [ ] Integration with real-world mapping APIs
- [ ] Mobile app interface
- [ ] NFT rewards for accurate predictions
- [ ] Community-driven store data updates

## Acknowledgments

Built with Clarity for the Stacks blockchain ecosystem.
