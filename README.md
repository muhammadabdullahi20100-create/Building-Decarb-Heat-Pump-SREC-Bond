# Building Decarb Heat Pump SREC Bond

## Overview

This smart contract system facilitates the issuance and management of bonds amortized by verified site emissions reductions from heat pump retrofits. The project creates a transparent, blockchain-based mechanism for financing building decarbonization through verified emissions reductions and renewable energy credit (SREC) revenue.

## System Architecture

The Building Decarb Heat Pump SREC Bond system consists of three interconnected smart contracts that work together to verify, track, and monetize emissions reductions from heat pump installations:

### 1. Emissions Oracle (`emissions-oracle.clar`)

The Emissions Oracle contract provides real-time tracking and verification of site-level CO2 equivalent emissions based on fuel consumption and grid carbon intensity.

**Key Features:**
- Hourly emissions data recording from fuel use
- Grid carbon intensity integration
- Historical emissions tracking for baseline comparison
- Verified emissions reduction calculation
- Data validation and timestamp tracking

**Use Cases:**
- Monitor building energy consumption patterns
- Calculate actual emissions reductions from heat pump installations
- Provide verifiable data for bond amortization calculations
- Track progress toward decarbonization goals

### 2. Retrofit Verifier (`retrofit-verifier.clar`)

The Retrofit Verifier contract ensures the authenticity and proper installation of heat pump systems through multiple verification mechanisms.

**Key Features:**
- Device attestation using manufacturer credentials
- MAC address registration for unique device identification
- GPS-based installation location verification
- Installation date and installer certification tracking
- Multi-factor verification system
- Device lifecycle management

**Use Cases:**
- Verify legitimate heat pump installations
- Prevent fraud through device attestation
- Ensure proper installation locations
- Maintain an immutable record of all installations
- Track device operational status

### 3. Amortization Lockbox (`amortization-lockbox.clar`)

The Amortization Lockbox contract manages the financial aspects of the bond, capturing revenue from energy savings and SREC sales to service debt obligations.

**Key Features:**
- Automated revenue collection from energy savings
- SREC revenue tracking and allocation
- Bond payment scheduling and execution
- Debt service management
- Revenue distribution to bondholders
- Payment history and transparency
- Default prevention mechanisms

**Use Cases:**
- Secure and transparent debt servicing
- Automated payment distribution
- Revenue allocation from multiple sources
- Financial reporting for bondholders
- Risk management through automated controls

## How It Works

### Installation and Verification Process

1. **Heat Pump Installation**: A building owner installs a certified heat pump system to replace fossil fuel heating
2. **Device Registration**: The heat pump's MAC address, GPS location, and manufacturer attestation are recorded in the Retrofit Verifier contract
3. **Baseline Establishment**: The Emissions Oracle records pre-installation emissions data to establish a baseline
4. **Verification**: The system verifies the installation through device attestation, location confirmation, and initial emissions readings

### Revenue Generation and Bond Servicing

1. **Emissions Monitoring**: The Emissions Oracle continuously tracks post-installation emissions and calculates verified reductions
2. **SREC Generation**: Verified emissions reductions generate Site Renewable Energy Credits (SRECs)
3. **Revenue Capture**: The Amortization Lockbox captures:
   - Energy cost savings from reduced fuel consumption
   - SREC sales revenue from verified emissions reductions
4. **Bond Payments**: Revenue is automatically allocated to service bond debt according to the payment schedule
5. **Distribution**: Payments are distributed to bondholders based on their holdings

## Technical Architecture

### Data Flow

```
Heat Pump Device → Retrofit Verifier (attestation + location)
                         ↓
                    Verified Installation
                         ↓
Building Meter Data → Emissions Oracle (fuel use + grid data)
                         ↓
                Verified Emissions Reduction
                         ↓
              SREC Generation + Energy Savings
                         ↓
              Amortization Lockbox (revenue)
                         ↓
                  Bond Debt Service
                         ↓
                Bondholder Payments
```

### Security Features

- **Immutable Records**: All installation and emissions data stored on blockchain
- **Multi-Factor Verification**: Device attestation, MAC addresses, GPS coordinates
- **Automated Controls**: Smart contract logic prevents unauthorized fund access
- **Transparent Accounting**: All revenue and payments publicly auditable
- **Tamper-Proof**: Blockchain ensures data integrity throughout system lifecycle

## Use Cases

### For Building Owners
- Access financing for heat pump retrofits through bond issuance
- Reduce operating costs through lower energy bills
- Benefit from SREC revenue generation
- Meet decarbonization targets and regulations

### For Investors/Bondholders
- Invest in climate-positive infrastructure
- Receive returns backed by verified emissions reductions
- Transparent, blockchain-verified revenue streams
- Diversify portfolio with green bonds

### For Utility Companies
- Support grid decarbonization initiatives
- Track and verify emissions reductions in service territory
- Integrate with renewable energy credit programs
- Meet regulatory requirements

### For Regulators
- Monitor building decarbonization progress
- Verify emissions reduction claims
- Audit energy efficiency program results
- Ensure financial transparency

## Benefits

**Environmental:**
- Accelerates building decarbonization
- Reduces fossil fuel consumption
- Lowers greenhouse gas emissions
- Supports renewable energy transition

**Economic:**
- Creates new financing mechanisms for green retrofits
- Generates revenue from emissions reductions
- Reduces energy operating costs
- Creates investment opportunities in climate solutions

**Technical:**
- Immutable verification of installations and results
- Automated revenue and payment processing
- Real-time monitoring and reporting
- Fraud prevention through multi-factor verification

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for contract deployment
- Access to heat pump installation data
- Grid emissions intensity data source

### Installation

```bash
# Clone the repository
git clone https://github.com/muhammadabdullahi20100-create/Building-Decarb-Heat-Pump-SREC-Bond.git

# Navigate to project directory
cd Building-Decarb-Heat-Pump-SREC-Bond

# Install dependencies
npm install

# Run contract checks
clarinet check
```

### Testing

```bash
# Run test suite
npm test

# Check individual contract
clarinet check contracts/emissions-oracle.clar
```

### Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contract Specifications

### Emissions Oracle
- **Purpose**: Track and verify site-level emissions data
- **Data Sources**: Fuel consumption meters, grid carbon intensity feeds
- **Update Frequency**: Hourly
- **Data Retention**: Full historical record

### Retrofit Verifier
- **Purpose**: Verify and authenticate heat pump installations
- **Verification Methods**: Device attestation, MAC address, GPS coordinates
- **Registration**: One-time per device
- **Validation**: Multi-factor authentication required

### Amortization Lockbox
- **Purpose**: Manage bond revenue and debt service
- **Revenue Sources**: Energy savings, SREC sales
- **Payment Schedule**: As defined in bond terms
- **Distribution**: Automatic based on bondholder registry

## Development Roadmap

- [x] Core smart contract development
- [x] Multi-contract integration
- [ ] Testnet deployment and testing
- [ ] Integration with emissions data oracles
- [ ] Integration with SREC marketplaces
- [ ] Frontend dashboard development
- [ ] Mainnet deployment
- [ ] Real-world pilot program

## Contributing

We welcome contributions to improve the Building Decarb Heat Pump SREC Bond system. Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and contract checks
5. Submit a pull request

## License

This project is open source and available under the MIT License.

## Contact

For questions, support, or partnership inquiries, please open an issue on GitHub.

## Acknowledgments

This project supports global efforts to decarbonize the built environment and combat climate change through innovative financial mechanisms backed by verified emissions reductions.
