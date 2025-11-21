# LongVault

Longevity science protocol providing synthetic exposure to anti-aging biotech, life extension research, and healthspan innovation.

## Overview

LongVault is a decentralized vault protocol built on the Stacks blockchain that enables community-driven funding for longevity research and life extension projects. Users deposit STX tokens to mint vault shares (LONG tokens) and participate in governance to allocate funds to vetted anti-aging and healthspan innovation research.

## Features

- **Vault Deposits & Withdrawals**: Deposit STX to mint LONG tokens representing proportional vault shares
- **Dynamic Share Pricing**: Share price adjusts based on vault performance and total value locked
- **Research Project Proposals**: Scientists and researchers can submit funding proposals
- **Governance System**: Token-weighted voting for research project funding allocation
- **Verification Mechanism**: Authorized verifiers ensure project legitimacy before funding
- **Transparent Fund Allocation**: On-chain tracking of all research funding and allocations
- **Emergency Controls**: Protocol pause functionality for security incidents
- **Flexible Participation**: Configurable minimum deposit requirements

## Technical Specifications

- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Language**: Clarity (Version 3)
- **Token Standard**: SIP-010 Fungible Token (LONG)
- **Share Precision**: 1,000,000 (for accurate price calculations)
- **Initial Share Ratio**: 1 LONG = 1 STX
- **Minimum Deposit**: 1 STX (1,000,000 microSTX) - configurable

## Architecture

### Token Model

The LONG token represents:
1. Proportional ownership of vault assets
2. Governance voting weight for research funding decisions
3. Redemption rights for underlying STX deposits

### Key Components

1. **Vault Management**: Handles STX deposits, LONG token minting/burning, and share price calculations
2. **Research Registry**: Stores and manages research project proposals and metadata
3. **Governance System**: Token-weighted voting mechanism for community decision-making
4. **Verification Layer**: Authorized verifiers validate research project legitimacy
5. **Fund Allocation**: Controlled distribution of vault assets to approved projects

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for tests)
- [Stacks Wallet](https://www.hiro.so/wallet) for mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd LongVault
```

2. Navigate to the contract directory:
```bash
cd LongVault_contract
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run the Clarinet console:
```bash
clarinet console
```

## Usage Examples

### For Users (Vault Participants)

#### 1. Initialize the Protocol (Owner Only)
```clarity
(contract-call? .LongVault initialize)
```

#### 2. Deposit STX to Receive LONG Tokens
```clarity
;; Deposit 10 STX (10000000 microSTX)
(contract-call? .LongVault deposit u10000000)
```

#### 3. Check Your Balance
```clarity
;; Get LONG token balance
(contract-call? .LongVault get-balance tx-sender)

;; Get detailed deposit info
(contract-call? .LongVault get-user-deposit-info tx-sender)
```

#### 4. Vote for Research Projects
```clarity
;; Vote for project with ID 1 (weighted by LONG token holdings)
(contract-call? .LongVault vote-for-project u1)
```

#### 5. Withdraw STX by Burning LONG Tokens
```clarity
;; Withdraw by burning 5 LONG tokens
(contract-call? .LongVault withdraw u5000000)
```

### For Researchers

#### Submit a Research Proposal
```clarity
(contract-call? .LongVault submit-research-project
    "Senolytics Phase II Study"
    "Clinical trial investigating senolytic compounds for cellular rejuvenation in aging populations"
    u50000000000) ;; 50,000 STX funding goal
```

#### Check Project Status
```clarity
;; Get project details (project ID 1)
(contract-call? .LongVault get-project-details u1)

;; Check vote count
(contract-call? .LongVault get-project-votes u1)
```

### For Verifiers

#### Verify a Research Project
```clarity
;; Verify project with ID 1
(contract-call? .LongVault verify-project u1)
```

### For Contract Owner

#### Add Research Verifier
```clarity
(contract-call? .LongVault add-verifier 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Allocate Funds to Verified Project
```clarity
;; Allocate 10,000 STX to project 1
(contract-call? .LongVault allocate-funds u1 u10000000000)
```

#### Emergency Protocol Controls
```clarity
;; Pause protocol
(contract-call? .LongVault pause-protocol)

;; Resume protocol
(contract-call? .LongVault resume-protocol)

;; Update minimum deposit (to 5 STX)
(contract-call? .LongVault set-minimum-deposit u5000000)
```

### Read-Only Queries

#### Get Vault Statistics
```clarity
(contract-call? .LongVault get-vault-stats)
;; Returns: total-stx-deposited, total-stx-allocated, available-stx,
;;          total-shares, next-project-id, protocol-active
```

#### Get Current Share Price
```clarity
(contract-call? .LongVault get-share-price)
;; Returns price with precision of 1,000,000
```

#### Check Protocol Status
```clarity
(contract-call? .LongVault is-protocol-active)
```

## Contract Functions Documentation

### Public Functions

#### Vault Operations

**`initialize()`**
- Initializes the protocol and sets deployer as first verifier
- Owner only
- Must be called once after deployment

**`deposit(amount uint)`**
- Deposits STX and mints proportional LONG tokens
- Parameters: `amount` - STX amount in microSTX
- Returns: Number of shares minted
- Minimum: 1 STX (configurable)

**`withdraw(shares uint)`**
- Burns LONG tokens and withdraws proportional STX
- Parameters: `shares` - Number of LONG tokens to burn
- Returns: Amount of STX withdrawn
- Requires: Sufficient available vault balance (not allocated to projects)

#### Research Project Management

**`submit-research-project(name, description, funding-goal)`**
- Submit a new research project proposal
- Parameters:
  - `name` - Project name (max 64 characters)
  - `description` - Project description (max 256 characters)
  - `funding-goal` - Required funding in microSTX
- Returns: Project ID

**`verify-project(project-id uint)`**
- Verify a research project as legitimate
- Verifiers only
- Parameters: `project-id` - ID of project to verify
- Required before project can receive votes or funding

#### Governance

**`vote-for-project(project-id uint)`**
- Vote to support a research project (weighted by LONG holdings)
- Parameters: `project-id` - ID of project to vote for
- Restrictions: One vote per user per project, project must be verified
- Vote weight equals voter's LONG token balance at time of vote

**`allocate-funds(project-id uint, amount uint)`**
- Allocate vault funds to a verified research project
- Owner only
- Parameters:
  - `project-id` - ID of project to fund
  - `amount` - Funding amount in microSTX
- Transfers STX directly to principal investigator

#### Administrative Functions

**`add-verifier(verifier principal)`**
- Grant verifier status to an address
- Owner only

**`remove-verifier(verifier principal)`**
- Revoke verifier status from an address
- Owner only

**`pause-protocol()`**
- Emergency pause (disables deposits and new projects)
- Owner only

**`resume-protocol()`**
- Resume protocol operations
- Owner only

**`set-minimum-deposit(new-minimum uint)`**
- Update minimum deposit requirement
- Owner only

### Read-Only Functions

**`get-total-supply()`**
- Returns total LONG token supply

**`get-balance(account principal)`**
- Returns LONG token balance for an account

**`get-user-shares(account principal)`**
- Returns user's share count

**`get-user-deposit-info(account principal)`**
- Returns complete deposit information: total deposited, shares owned, last deposit block

**`get-project-details(project-id uint)`**
- Returns all project information: name, description, PI, funding status, verification status

**`get-project-votes(project-id uint)`**
- Returns total vote weight for a project

**`get-user-vote(project-id uint, voter principal)`**
- Returns user's vote details for a specific project

**`is-verifier(account principal)`**
- Checks if address has verifier status

**`get-vault-stats()`**
- Returns comprehensive vault statistics

**`get-share-price()`**
- Returns current LONG token price in STX (with precision)

**`is-protocol-active()`**
- Returns protocol active status

**`get-minimum-deposit()`**
- Returns minimum deposit requirement

### Private Functions

**`calculate-shares-to-mint(stx-amount uint)`**
- Calculates LONG tokens to mint based on deposit amount
- Initial deposits: 1:1 ratio
- Subsequent deposits: Proportional to current share price

**`calculate-stx-to-withdraw(shares uint)`**
- Calculates STX to return when burning shares
- Based on current share price and total vault value

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p testnet
```

3. Initialize the protocol:
```bash
clarinet deployments call initialize --testnet
```

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p mainnet
```

4. Execute post-deployment steps:
   - Call `initialize()` function
   - Add initial research verifiers via `add-verifier()`
   - Set appropriate minimum deposit via `set-minimum-deposit()`
   - Announce contract address to community

## Security Considerations

### Access Controls

- **Owner-only functions**: Protocol initialization, verifier management, fund allocation, emergency controls
- **Verifier-only functions**: Research project verification
- **User restrictions**: One vote per project, sufficient balance requirements

### Safety Mechanisms

1. **Protocol Pause**: Emergency shutdown capability to prevent operations during security incidents
2. **Withdrawal Limits**: Users can only withdraw from unallocated vault funds
3. **Funding Caps**: Project allocations cannot exceed funding goals
4. **Verification Requirement**: Projects must be verified before receiving votes or funds
5. **Vote Lock**: Users cannot vote twice for the same project

### Best Practices

- **Initial Setup**: Always call `initialize()` immediately after deployment
- **Verifier Selection**: Only authorize trusted, qualified individuals as research verifiers
- **Fund Allocation**: Verify community consensus (vote counts) before allocating large amounts
- **Emergency Response**: Monitor protocol activity and use pause function if suspicious activity detected
- **Minimum Deposit**: Set reasonable minimums to prevent spam while maintaining accessibility

### Known Limitations

1. **No Vote Changing**: Once cast, votes cannot be changed or withdrawn
2. **Linear Governance**: Vote weight is directly proportional to token holdings (whale risk)
3. **No Withdrawal Lock**: Users can withdraw immediately after deposit (no time lock)
4. **Centralized Allocation**: Final funding decisions require owner approval
5. **No Refunds**: Allocated funds cannot be reclaimed if projects fail

### Audit Recommendations

Before mainnet deployment:
- Conduct formal security audit by reputable Clarity auditors
- Implement comprehensive unit and integration tests
- Perform economic modeling to validate tokenomics
- Test emergency procedures (pause/resume functionality)
- Validate all edge cases in share price calculations
- Review verifier authorization procedures

## Error Codes

- `u100` - Owner only operation
- `u101` - Not authorized (protocol paused or insufficient permissions)
- `u102` - Insufficient balance
- `u103` - Invalid amount (below minimum or zero)
- `u104` - Project not found
- `u105` - Project already exists
- `u106` - Project not active
- `u107` - Insufficient vault balance (not enough unallocated funds)
- `u108` - Invalid allocation (exceeds funding goal)
- `u109` - Already voted for this project

## Contributing

This is a scientific funding protocol. Contributions should focus on:
- Security improvements
- Governance mechanism enhancements
- Transparency features
- Research verification processes
- Economic model optimizations

## License

Review the project license before deployment or modification.

## Disclaimer

This smart contract manages financial assets. Users should:
- Understand all risks before depositing funds
- Verify contract code independently
- Recognize that research funding carries inherent risks
- Acknowledge that projects may fail to deliver results
- Be aware that share prices can decrease if allocated research fails

This protocol does not guarantee returns and is experimental technology supporting early-stage longevity research.

## Contact & Resources

- **Contract**: LongVault.clar
- **Blockchain**: Stacks (Bitcoin Layer 2)
- **Clarity Version**: 3
- **Documentation**: This README

For questions about longevity research proposals or protocol governance, engage with the community through appropriate channels after deployment.