# Environmental Monitoring Consortium

A blockchain-based environmental monitoring system for multi-site data collection, pollution tracking, and remediation planning using Stacks blockchain and Clarity smart contracts.

## Overview

The Environmental Monitoring Consortium is a decentralized platform that enables organizations and researchers to collaboratively monitor environmental conditions across multiple locations. The system leverages blockchain technology to ensure data integrity, transparency, and immutability of environmental measurements.

## Features

### 🌍 Multi-Site Data Collection
- Register and manage environmental monitoring stations
- Record various environmental parameters (air quality, water quality, soil conditions, etc.)
- Real-time data validation and storage on blockchain
- Station ownership and access control management

### 🏭 Pollution Tracking & Remediation
- Track pollution incidents and their sources
- Monitor pollution levels across different sites
- Plan and coordinate remediation efforts
- Track remediation progress and effectiveness

## System Architecture

The consortium consists of two main smart contracts:

### 1. Monitoring Station Contract (`monitoring-station.clar`)
Handles the registration, management, and data collection from environmental monitoring stations.

**Key Capabilities:**
- Station registration and metadata management
- Environmental data recording and validation
- Access control for station operators
- Data querying and historical analysis

### 2. Pollution Tracker Contract (`pollution-tracker.clar`)
Manages pollution incident tracking, reporting, and remediation planning.

**Key Capabilities:**
- Pollution incident reporting and tracking
- Remediation plan creation and management
- Progress monitoring and status updates
- Multi-stakeholder coordination

## Data Types

### Environmental Parameters
- **Air Quality**: PM2.5, PM10, CO2, NO2, SO2, Ozone levels
- **Water Quality**: pH, dissolved oxygen, turbidity, chemical contaminants
- **Soil Conditions**: pH levels, nutrient content, contamination markers
- **Noise Pollution**: Decibel measurements across different frequency ranges

### Pollution Categories
- Industrial emissions
- Water contamination
- Soil contamination
- Noise pollution
- Chemical spills
- Waste disposal issues

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/obimadu43/environmental-monitoring-consortium.git
cd environmental-monitoring-consortium
```

2. Install dependencies:
```bash
npm install
```

3. Run contract tests:
```bash
clarinet test
```

4. Check contract syntax:
```bash
clarinet check
```

### Deployment

Deploy to Stacks testnet:
```bash
clarinet deploy --testnet
```

## Usage Examples

### Registering a Monitoring Station
```clarity
(contract-call? .monitoring-station register-station 
  "Station-001" 
  "Downtown Air Quality Monitor" 
  { latitude: 4012345, longitude: -7398765 }
  u1) ;; Air quality type
```

### Recording Environmental Data
```clarity
(contract-call? .monitoring-station record-data 
  "Station-001"
  u25    ;; PM2.5 level
  u1622476800) ;; Timestamp
```

### Reporting a Pollution Incident
```clarity
(contract-call? .pollution-tracker report-incident
  "Industrial-Spill-001"
  "Chemical spill near industrial facility"
  { latitude: 4012345, longitude: -7398765 }
  u3     ;; Severity level
  u1)    ;; Pollution type
```

## Data Structure

### Station Data
```clarity
{
  id: (string-ascii 50),
  name: (string-ascii 100),
  location: { latitude: int, longitude: int },
  station-type: uint,
  owner: principal,
  is-active: bool,
  created-at: uint
}
```

### Environmental Reading
```clarity
{
  station-id: (string-ascii 50),
  value: uint,
  timestamp: uint,
  data-type: uint,
  validator: principal
}
```

### Pollution Incident
```clarity
{
  id: (string-ascii 50),
  description: (string-ascii 500),
  location: { latitude: int, longitude: int },
  severity: uint,
  pollution-type: uint,
  status: uint,
  reported-by: principal,
  reported-at: uint
}
```

## Governance

The consortium operates under a decentralized governance model where:
- Station operators can vote on system upgrades
- Pollution reports require validation from multiple sources
- Remediation plans need community consensus
- Data integrity is maintained through consensus mechanisms

## Privacy & Security

- **Data Encryption**: Sensitive location data is encrypted before storage
- **Access Control**: Role-based permissions for different user types
- **Audit Trail**: Complete transaction history for all environmental data
- **Validation**: Multi-signature validation for critical operations

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Testing

Run the complete test suite:
```bash
clarinet test
```

Run specific contract tests:
```bash
clarinet test tests/monitoring-station_test.ts
clarinet test tests/pollution-tracker_test.ts
```

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For support, please open an issue on GitHub or contact the development team.

## Roadmap

- [ ] Integration with IoT sensors for automated data collection
- [ ] Mobile application for field data entry
- [ ] Real-time alerting system for pollution thresholds
- [ ] Machine learning models for predictive analysis
- [ ] Integration with government environmental databases
- [ ] Multi-chain support for broader adoption

---

*Built with ❤️ for a cleaner environment*
