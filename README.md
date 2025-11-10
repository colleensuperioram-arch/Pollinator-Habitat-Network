# Pollinator Habitat Network

A blockchain-based ecosystem for tracking native plant corridors with pollinator population monitoring and habitat restoration credit management.

## Overview

The Pollinator Habitat Network leverages smart contracts to create a decentralized platform for:
- Mapping and registering pollinator habitats (gardens, meadows, and corridors)
- Aggregating citizen science observations of pollinators
- Scheduling maintenance activities for habitat preservation
- Creating a marketplace for biodiversity credits
- Incentivizing species surveys through bounty rewards

## Smart Contracts

### 1. Habitat Patch Registry
Maps gardens, meadows, and corridors with plant species and bloom schedules. Tracks:
- Location and size of habitat patches
- Native plant species composition
- Bloom schedules throughout the season
- Habitat connectivity and corridor formations

### 2. Pollinator Observation Oracle
Aggregates bee, butterfly, and hummingbird sightings from citizen scientists. Features:
- Verified observation submissions
- Species identification tracking
- Population density monitoring
- Temporal and spatial distribution analysis

### 3. Planting Maintenance Scheduler
Triggers reminders for invasive removal, seeding, and watering based on season. Includes:
- Automated seasonal maintenance alerts
- Task scheduling based on regional climate
- Invasive species management protocols
- Resource allocation tracking

### 4. Biodiversity Credit Marketplace
Issues credits for verified habitat area and species richness improvements. Provides:
- Credit generation based on biodiversity metrics
- Trading platform for habitat restoration credits
- Verification system for habitat quality
- Impact measurement and reporting

### 5. Species Survey Bounties
Rewards for documented observations with photos and identification data. Enables:
- Bounty creation for rare or target species
- Reward distribution for verified submissions
- Quality assurance for observation data
- Community-driven biodiversity monitoring

## Technology Stack

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Version Control**: Git/GitHub

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/colleensuperioram-arch/Pollinator-Habitat-Network.git

# Navigate to project directory
cd Pollinator-Habitat-Network

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test
```

## Project Structure

```
Pollinator-Habitat-Network/
├── contracts/
│   ├── habitat-patch-registry.clar
│   ├── pollinator-observation-oracle.clar
│   ├── planting-maintenance-scheduler.clar
│   ├── biodiversity-credit-marketplace.clar
│   └── species-survey-bounties.clar
├── tests/
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Use Cases

### For Habitat Stewards
- Register and maintain habitat patches
- Track plant species and bloom schedules
- Earn credits for habitat improvements
- Schedule seasonal maintenance tasks

### For Citizen Scientists
- Submit pollinator observations
- Participate in species surveys
- Earn rewards for quality data
- Contribute to population monitoring

### For Conservationists
- Access aggregated biodiversity data
- Purchase habitat restoration credits
- Fund species survey bounties
- Track ecosystem health metrics

### For Researchers
- Analyze pollinator population trends
- Study habitat connectivity
- Evaluate restoration effectiveness
- Access verified observational data

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## License

This project is open source and available under the MIT License.

## Contact

For questions or collaboration opportunities, please open an issue on GitHub.

## Acknowledgments

Built with Clarity and Clarinet for the Stacks blockchain ecosystem, supporting pollinator conservation through decentralized technology.
