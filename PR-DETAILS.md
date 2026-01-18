## Overview

This PR introduces the limit-order-vault contract, a secure vault system for managing on-chain limit orders with transparent accounting and atomic settlement.

## Changes

### Contracts Added

**limit-order-vault.clar** (243 lines)
- Secure vault for holding and releasing assets related to limit orders
- Order placement, cancellation, and execution functionality
- Deposit and withdrawal operations with vault balance tracking
- Fee calculation and admin controls

## Key Features

- **Order Management**: Create, fill, and cancel limit orders with comprehensive state tracking
- **Vault Security**: Secure asset custody with strict access controls and balance validation
- **Fee System**: Configurable fee rate (default 0.25%) with admin controls
- **Pause Mechanism**: Emergency pause functionality for contract security
- **User Tracking**: Maintains per-user order lists for easy querying

## Contract Functions

### Public Functions
- `create-order`: Place a new limit order in the vault
- `fill-order`: Execute an existing order (partial or full)
- `cancel-order`: Cancel an open order and release locked tokens
- `deposit`: Deposit tokens into the vault
- `withdraw`: Withdraw available tokens from the vault
- `set-paused`: Admin function to pause/unpause contract
- `set-fee-rate`: Admin function to update fee rate (max 10%)

### Read-Only Functions
- `get-order`: Retrieve order details by ID
- `get-user-orders`: Get list of order IDs for a user
- `get-vault-balance`: Check vault balance for user and token
- `get-order-nonce`: Get current order counter
- `is-paused`: Check if contract is paused
- `get-fee-rate`: Get current fee rate
- `calculate-fee`: Calculate fee for a given amount

## Technical Details

- **Order States**: Open, Filled, Cancelled, Partial
- **Error Handling**: Comprehensive error codes for all failure scenarios
- **Balance Tracking**: Per-user, per-token balance mapping
- **Atomic Operations**: All state changes happen atomically to prevent inconsistencies

## Testing

Contract passes `clarinet check` with only standard warnings about unchecked principals (expected for token addresses).

## Security Considerations

- Owner-only admin functions
- Comprehensive input validation
- Balance checks before withdrawals
- Authorization checks for order cancellation
- Pause mechanism for emergency situations
