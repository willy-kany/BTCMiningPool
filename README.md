# BTCMiningPool

BTCMiningPool is a cross-chain AMM liquidity pool for Bitcoin mining rewards and Stacks tokens. This decentralized protocol enables Bitcoin miners to efficiently swap their BTC rewards for STX tokens while providing liquidity providers with yield farming opportunities through an automated market maker (AMM) mechanism.

## Features

- **Cross-Chain AMM**: Automated market maker connecting Bitcoin mining rewards with Stacks ecosystem
- **Mining Reward Swaps**: Direct BTC to STX swapping for miners
- **Liquidity Provision**: Add/remove liquidity with proportional pool token rewards
- **Yield Farming**: Earn rewards as a liquidity provider with built-in APY mechanism
- **Slippage Protection**: Configurable minimum output amounts for all swaps
- **Fee Structure**: 0.3% trading fee on all swaps
- **Pool Management**: Administrative controls for pool activation and fee management

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 2)
- **Token Standard**: Fungible Token (SIP-010)
- **AMM Formula**: Constant Product (x * y = k)
- **Fee Rate**: 0.3% (30 basis points)
- **Minimum Liquidity**: 1,000 units (prevents division by zero)

## Architecture

The contract implements a standard AMM design with the following components:

- **Pool Token**: Native fungible token representing liquidity shares
- **Reserve Management**: Tracks BTC and STX reserves using constant product formula
- **Fee Collection**: Automatic fee deduction on all swaps
- **Yield Distribution**: Block-based reward calculation for liquidity providers

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) for contract development and testing
- Node.js 16+ for running tests
- Git for version control

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BTCMiningPool
```

2. Navigate to the contract directory:
```bash
cd BTCMiningPool_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Initialize Pool (Owner Only)

```clarity
(contract-call? .BTCMiningPool initialize-pool u1000000 u5000000)
;; Initializes pool with 1M BTC and 5M STX
```

### Add Liquidity

```clarity
(contract-call? .BTCMiningPool add-liquidity u100000 u500000 u450000)
;; Adds 100K BTC and 500K STX, expects minimum 450K liquidity tokens
```

### Swap BTC for STX (Miners)

```clarity
(contract-call? .BTCMiningPool swap-btc-for-stx u50000 u240000)
;; Swaps 50K BTC, expects minimum 240K STX output
```

### Swap STX for BTC

```clarity
(contract-call? .BTCMiningPool swap-stx-for-btc u250000 u48000)
;; Swaps 250K STX, expects minimum 48K BTC output
```

### Remove Liquidity

```clarity
(contract-call? .BTCMiningPool remove-liquidity u100000 u19000 u95000)
;; Burns 100K liquidity tokens, expects minimum 19K BTC and 95K STX
```

### Claim Yield Rewards

```clarity
(contract-call? .BTCMiningPool claim-yield-rewards)
;; Claims accumulated yield farming rewards
```

## Contract Functions Documentation

### Public Functions

#### Core AMM Functions

- **`initialize-pool`** - Initialize pool with initial reserves (owner only)
- **`add-liquidity`** - Add liquidity to receive pool tokens
- **`remove-liquidity`** - Remove liquidity by burning pool tokens
- **`swap-btc-for-stx`** - Swap BTC for STX (primary use case for miners)
- **`swap-stx-for-btc`** - Swap STX for BTC

#### Yield Farming

- **`claim-yield-rewards`** - Claim accumulated yield farming rewards based on liquidity provision

#### Administrative

- **`set-pool-active`** - Enable/disable pool operations (owner only)
- **`set-fee-recipient`** - Set fee collection address (owner only)

### Read-Only Functions

#### Pool Information

- **`get-reserves`** - Returns current BTC reserve, STX reserve, and total liquidity
- **`is-pool-active`** - Check if pool is currently accepting transactions
- **`quote-btc-to-stx`** - Get quote for BTC to STX swap
- **`quote-stx-to-btc`** - Get quote for STX to BTC swap

#### User Information

- **`get-user-liquidity`** - Get user's liquidity token balance
- **`get-mining-rewards`** - Get user's total mining rewards swapped
- **`get-pool-token-balance`** - Get user's pool token balance

#### Utility Functions

- **`get-amount-out`** - Calculate output amount for given input using AMM formula

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

3. Initialize pool:
```clarity
(contract-call? .BTCMiningPool initialize-pool u1000000000 u5000000000)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy using Clarinet:
```bash
clarinet deployments apply --devnet
```

### Mainnet Deployment

1. Update mainnet configuration in `settings/Mainnet.toml`
2. Ensure thorough testing on testnet
3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

## Security Notes

### Access Control

- Contract owner has exclusive rights to initialize pool and modify settings
- All user functions include proper authorization checks
- Pool can be paused by owner in emergency situations

### Economic Security

- Minimum liquidity requirement prevents division by zero attacks
- Slippage protection on all swaps prevents sandwich attacks
- Fee mechanism ensures sustainable protocol revenue

### Best Practices

- Always specify appropriate slippage tolerance
- Verify pool reserves before large transactions
- Monitor pool token balance for accurate liquidity tracking
- Use read-only functions to preview swap amounts before execution

### Known Limitations

- Pool initialization is irreversible
- Liquidity removal is proportional and cannot target specific assets
- Yield farming rewards are calculated using simplified block-based formula
- No automatic rebalancing mechanism for maintaining optimal reserves

## Error Codes

- `u100` - ERR-OWNER-ONLY: Function restricted to contract owner
- `u101` - ERR-NOT-AUTHORIZED: Pool is inactive or unauthorized operation
- `u102` - ERR-INSUFFICIENT-BALANCE: Insufficient balance for operation
- `u103` - ERR-INVALID-AMOUNT: Invalid amount specified (zero or negative)
- `u104` - ERR-POOL-EXISTS: Pool already initialized
- `u105` - ERR-POOL-NOT-FOUND: Pool not found or not initialized
- `u106` - ERR-SLIPPAGE-TOO-HIGH: Output below minimum specified
- `u107` - ERR-DEADLINE-EXCEEDED: Transaction deadline exceeded
- `u108` - ERR-INSUFFICIENT-LIQUIDITY: Insufficient liquidity for swap

## Testing

Run the test suite:

```bash
# Run all tests
npm test

# Run tests with coverage report
npm run test:report

# Watch mode for development
npm run test:watch
```

## License

This project is licensed under the ISC License.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit a pull request

For bug reports and feature requests, please open an issue on the repository.