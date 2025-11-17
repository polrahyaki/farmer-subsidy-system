
A blockchain-based solution for transparent and fraud-resistant tracking of agricultural input subsidies including fertilizers and seeds.

## Overview

This system provides on-chain verification and tracking of farmer input subsidies to eliminate fraud, double-claiming, and unauthorized distribution. Government agencies and agricultural departments can register farmers, allocate subsidies, and track distribution in real-time with complete transparency.

## Core Features

### Farmer Registration
- Register farmers with unique identification
- Store farm details including location and size
- Track eligibility and subsidy limits
- Maintain farmer status and verification records

### Input Allocation
- Define subsidy programs for fertilizers and seeds
- Set allocation limits per farmer based on farm size
- Track remaining balances and usage
- Prevent over-allocation and fraud

### Distribution Tracking
- Record every distribution transaction on-chain
- Link distributions to specific farmers and suppliers
- Timestamp all transactions for audit trails
- Enable real-time monitoring by stakeholders

### Supplier Management
- Register authorized suppliers and distributors
- Track supplier inventory and distributions
- Verify supplier legitimacy before transactions
- Monitor supplier performance and compliance

### Fraud Prevention
- Prevent double-claiming through on-chain verification
- Enforce allocation limits automatically
- Block unauthorized suppliers
- Create immutable audit trails

## Smart Contract Architecture

The system uses a single comprehensive contract that manages:
- Farmer registration and profiles
- Subsidy program definitions
- Input allocation and tracking
- Distribution verification
- Supplier authorization
- Administrative controls

## Data Structures

### Farmers
Each farmer record contains identification, farm details, total allocation, used subsidy amount, registration timestamp, and active status.

### Subsidy Programs
Programs define input types (fertilizer/seed), quantities available, allocation per hectare, validity periods, and status.

### Distributions
Every distribution records the farmer, program, quantity, supplier, timestamp, and verification status.

### Suppliers
Supplier records include registration details, authorization status, total distributions, and performance metrics.

## Security Model

- Role-based access control (admin, verifiers, suppliers)
- Multi-level authorization for critical operations
- Immutable distribution records
- Automated limit enforcement
- Supplier whitelist verification

## Use Cases

1. **Government Agricultural Departments**: Manage national subsidy programs
2. **Farmer Cooperatives**: Track member benefits and distributions
3. **Audit Agencies**: Verify subsidy usage and prevent fraud
4. **Financial Institutions**: Validate farmer subsidies for loan processing
5. **Supply Chain Partners**: Coordinate authorized input distribution

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
npm install
```

### Check Contract Syntax

```bash
clarinet check
```

### Run Tests

```bash
clarinet test
```

## Contract Functions

### Administrative Functions
- `initialize-system`: Set up the system administrator
- `register-farmer`: Add new farmers to the system
- `create-subsidy-program`: Define new subsidy programs
- `authorize-supplier`: Whitelist approved suppliers
- `deactivate-farmer`: Remove fraudulent farmers

### Distribution Functions
- `allocate-subsidy`: Assign subsidy to eligible farmers
- `record-distribution`: Log input distribution events
- `verify-distribution`: Confirm distribution completion
- `claim-input`: Farmer claims allocated subsidy

### Query Functions
- `get-farmer-details`: Retrieve farmer information
- `get-allocation-balance`: Check remaining subsidy
- `get-distribution-history`: View farmer's distribution records
- `get-program-details`: View subsidy program information
- `check-supplier-status`: Verify supplier authorization

## Benefits

- **Transparency**: All transactions visible on blockchain
- **Fraud Prevention**: Automated verification prevents double-claiming
- **Efficiency**: Reduced administrative overhead
- **Accountability**: Immutable audit trails for all stakeholders
- **Real-time Tracking**: Instant visibility into distribution status
- **Cost Reduction**: Eliminates intermediary fraud
- **Data Integrity**: Tamper-proof records

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Standard**: SIP-010 compatible tracking
- **Storage**: On-chain data maps
- **Access Control**: Principal-based authorization

## License

MIT
