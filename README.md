# Smart Limit Order

An on-chain limit order solution focusing on security, composability, and transparent accounting.

## Overview

Smart Limit Order provides a decentralized infrastructure for managing limit orders on the Stacks blockchain. The system enables users to place, execute, and manage limit orders with robust security guarantees and transparent on-chain accounting.

## Architecture

### Core Components

- **Limit Order Vault**: Secure vault contract for holding and releasing assets related to limit orders. Provides custody, escrow, and atomic settlement capabilities.

## Features

- **Secure Asset Custody**: Assets are held in a secure vault with strict access controls
- **Transparent Accounting**: All order states and balances are tracked on-chain
- **Composable Design**: Clean interfaces for integration with other protocols
- **Non-custodial**: Users maintain control of their assets until order execution
- **Atomic Settlement**: Orders execute atomically to prevent partial fills

## Smart Contracts

### limit-order-vault

The vault contract manages the lifecycle of limit orders:

- Order placement and cancellation
- Asset locking and release
- Order matching and execution
- Balance tracking and settlement

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a CLI
- Node.js 14+

### Installation

```bash
# Clone the repository
git clone https://github.com/FelicityHodgdon/smart-limit-order.git
cd smart-limit-order

# Install dependencies
npm install
```

### Development

```bash
# Check contracts
clarinet check

# Run tests
npm test

# Open Clarinet console
clarinet console
```

## Testing

The project includes comprehensive test coverage for all contract functions. Tests are written using Vitest and the Clarinet SDK.

```bash
npm test
```

## Security

- All contracts have been designed with security-first principles
- Strict access controls on vault operations
- Comprehensive input validation
- Protection against reentrancy and common vulnerabilities

## License

MIT
