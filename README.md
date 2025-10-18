# Offset Stake

A Clarity smart contract for the Stacks blockchain that enables users to stake carbon credits to generate yield while maintaining environmental impact commitments.

## Overview

Offset Stake provides a decentralized platform where users can stake carbon credits and earn yield over time. The contract tracks environmental impact metrics and enforces minimum staking periods to ensure long-term commitment to environmental sustainability.

## Features

- **Carbon Credit Staking**: Stake carbon credits to earn yield over time
- **Yield Generation**: Earn 5% APY on staked carbon credits
- **Flexible Staking Options**: Claim yield without unstaking or increase existing stakes
- **Environmental Impact Tracking**: Monitor total carbon offset and commitment levels
- **Minimum Lock Period**: 1-week minimum staking period (1,008 blocks) to prevent gaming
- **Commitment Levels**: Users can set their environmental commitment tier (1-5)
- **Admin Controls**: Contract owner can pause/unpause the contract
- **Testing Support**: Built-in carbon credit minting for development and testing

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Key Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Yield Rate | 5% APY | Annual percentage yield (500 basis points) |
| Basis Points | 10,000 | Denominator for percentage calculations |
| Minimum Staking Period | 1,008 blocks | Approximately 1 week (~10 min/block) |
| Blocks Per Year | 52,560 | Used for yield calculations |

### Data Structures

**Stakes Map**
```clarity
{
  amount: uint,
  start-block: uint,
  last-claim-block: uint,
  total-yield-earned: uint
}
```

**Carbon Balances Map**
- Tracks simulated carbon credit balances per user

**Impact Metrics Map**
```clarity
{
  total-carbon-offset: uint,
  commitment-level: uint
}
```

### Contract State Variables

- `total-carbon-staked`: Total carbon credits currently staked across all users
- `total-yield-distributed`: Cumulative yield distributed to all users
- `contract-active`: Boolean flag to enable/disable contract operations

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/stacks-cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd offset-stake
```

2. Navigate to the contract directory:
```bash
cd offset-stake_contract
```

3. Install dependencies (if using npm scripts):
```bash
npm install
```

4. Run Clarinet console to interact with the contract:
```bash
clarinet console
```

## Usage Examples

### 1. Mint Carbon Credits (Testing/Demo)

```clarity
(contract-call? .offset-stake mint-carbon-credits u1000)
```

### 2. Check Carbon Balance

```clarity
(contract-call? .offset-stake get-carbon-balance tx-sender)
```

### 3. Stake Carbon Credits

```clarity
(contract-call? .offset-stake stake-carbon u500)
```

### 4. Check Stake Information

```clarity
(contract-call? .offset-stake get-stake tx-sender)
```

### 5. Calculate Pending Yield

```clarity
(contract-call? .offset-stake calculate-pending-yield tx-sender)
```

### 6. Claim Yield (Without Unstaking)

```clarity
(contract-call? .offset-stake claim-yield)
```

### 7. Increase Existing Stake

```clarity
(contract-call? .offset-stake increase-stake u200)
```

### 8. Update Commitment Level

```clarity
(contract-call? .offset-stake update-commitment-level u3)
```

### 9. Unstake Carbon Credits

```clarity
(contract-call? .offset-stake unstake-carbon)
```

### 10. View Impact Metrics

```clarity
(contract-call? .offset-stake get-impact-metrics tx-sender)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-stake (user principal)`
Returns stake information for a specific user.

**Returns**: `(optional { amount: uint, start-block: uint, last-claim-block: uint, total-yield-earned: uint })`

#### `get-carbon-balance (user principal)`
Returns the carbon credit balance for a user.

**Returns**: `uint`

#### `get-impact-metrics (user principal)`
Returns environmental impact metrics for a user.

**Returns**: `(optional { total-carbon-offset: uint, commitment-level: uint })`

#### `get-total-staked`
Returns the total amount of carbon credits staked in the contract.

**Returns**: `uint`

#### `get-total-yield`
Returns the total yield distributed by the contract.

**Returns**: `uint`

#### `calculate-pending-yield (user principal)`
Calculates the pending yield for a user based on blocks elapsed since last claim.

**Formula**: `(amount * blocks * rate) / (basis-points * blocks-per-year)`

**Returns**: `(response uint uint)`

#### `is-contract-active`
Checks if the contract is currently active.

**Returns**: `bool`

### Public Functions

#### `mint-carbon-credits (amount uint)`
Mints carbon credits to the caller's balance. For testing and demo purposes only.

**Parameters**:
- `amount`: Number of carbon credits to mint

**Returns**: `(response uint uint)`

**Errors**:
- `err-invalid-amount` (u103): Amount must be greater than 0

#### `stake-carbon (amount uint)`
Stakes carbon credits to earn yield.

**Parameters**:
- `amount`: Number of carbon credits to stake

**Returns**: `(response uint uint)`

**Errors**:
- `err-owner-only` (u100): Contract is not active
- `err-invalid-amount` (u103): Amount must be greater than 0
- `err-already-staked` (u104): User already has an active stake
- `err-insufficient-balance` (u102): Insufficient carbon credit balance

#### `claim-yield`
Claims accumulated yield without unstaking principal.

**Returns**: `(response uint uint)`

**Errors**:
- `err-owner-only` (u100): Contract is not active
- `err-not-staked` (u105): User has no active stake
- `err-invalid-amount` (u103): No pending yield available
- `err-not-found` (u101): Stake data not found

#### `unstake-carbon`
Unstakes carbon credits and claims all pending yield.

**Returns**: `(response uint uint)` - Returns total (principal + yield)

**Errors**:
- `err-owner-only` (u100): Contract is not active
- `err-not-staked` (u105): User has no active stake
- `err-withdrawal-too-early` (u106): Minimum staking period not met
- `err-not-found` (u101): Stake data not found

#### `increase-stake (additional-amount uint)`
Adds more carbon credits to an existing stake. Automatically claims pending yield.

**Parameters**:
- `additional-amount`: Amount of carbon credits to add to stake

**Returns**: `(response uint uint)` - Returns new total staked amount

**Errors**:
- `err-owner-only` (u100): Contract is not active
- `err-not-staked` (u105): User has no active stake
- `err-invalid-amount` (u103): Amount must be greater than 0
- `err-insufficient-balance` (u102): Insufficient carbon credit balance
- `err-not-found` (u101): Stake data not found

#### `update-commitment-level (level uint)`
Updates the user's environmental commitment level (1-5).

**Parameters**:
- `level`: Commitment level (must be between 1 and 5)

**Returns**: `(response uint uint)`

**Errors**:
- `err-invalid-amount` (u103): Level must be between 1 and 5

### Admin Functions

#### `toggle-contract-status`
Toggles the contract between active and paused states. Only callable by contract owner.

**Returns**: `(response bool uint)` - Returns new contract status

**Errors**:
- `err-owner-only` (u100): Only contract owner can call this function

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. The contract is automatically deployed in the console environment.

3. Test contract functions using the examples above.

### Testnet Deployment

1. Configure your testnet settings in `offset-stake_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and configure mainnet settings in `offset-stake_contract/settings/Mainnet.toml`

2. Thoroughly test on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify the contract on a Stacks blockchain explorer

## Security Notes

### Important Security Considerations

1. **Carbon Credit Source**: The `mint-carbon-credits` function is for testing/demo purposes only. In a production environment, this should either be:
   - Removed entirely
   - Restricted to authorized minters only
   - Connected to a verified carbon credit token standard (SIP-010)

2. **Yield Funding**: The contract calculates and distributes yield but does not currently have a funding mechanism. For production use:
   - Implement a treasury or reserve system to fund yield payments
   - Verify sufficient funds exist before yield distribution
   - Consider integrating with external yield sources

3. **Minimum Staking Period**: The 1-week minimum staking period prevents early withdrawals but should be carefully considered based on your use case.

4. **Integer Overflow Protection**: Clarity prevents integer overflows by design, but always verify calculations in production.

5. **Access Control**:
   - Contract owner is set to `tx-sender` at deployment
   - Only the owner can toggle contract status
   - Consider implementing multi-sig or DAO governance for production

6. **Re-entrancy**: Clarity's design prevents re-entrancy attacks, but always follow best practices when updating state.

7. **Testing**: Thoroughly test all functions with edge cases:
   - Zero amounts
   - Maximum uint values
   - Minimum staking period boundary conditions
   - Multiple stake/unstake cycles

### Audit Recommendations

Before production deployment:

- Conduct a professional smart contract audit
- Perform comprehensive unit and integration testing
- Test on testnet with multiple users for extended periods
- Review all economic parameters (yield rate, staking periods)
- Implement monitoring and emergency pause mechanisms
- Document incident response procedures

### Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation requires owner privileges or contract is paused |
| u101 | err-not-found | Requested data not found |
| u102 | err-insufficient-balance | Insufficient carbon credit balance |
| u103 | err-invalid-amount | Invalid amount (zero, out of range, or no yield) |
| u104 | err-already-staked | User already has an active stake |
| u105 | err-not-staked | User has no active stake |
| u106 | err-withdrawal-too-early | Minimum staking period not met |

## Contributing

Contributions are welcome. Please ensure:

- All code follows Clarity best practices
- New features include comprehensive tests
- Documentation is updated accordingly
- Security implications are considered and documented

## License

Please refer to the LICENSE file in the repository.

## Support

For questions, issues, or feature requests, please open an issue in the project repository.

## Disclaimer

This smart contract is provided as-is for educational and development purposes. Users should conduct their own security audits and testing before deploying to production. The developers assume no liability for any losses incurred through the use of this contract.
