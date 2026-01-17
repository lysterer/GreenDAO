# GreenDAO

A sustainability governance protocol enabling community voting on green programs and eco-friendly policies with tokenized incentives and impact verification oracles, built on the Stacks blockchain using Clarity smart contracts.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

GreenDAO is a decentralized autonomous organization (DAO) designed to fund and govern environmental sustainability initiatives. The protocol allows token holders to propose, vote on, and fund green programs while leveraging oracle-verified impact metrics to measure real-world environmental outcomes.

The protocol introduces the GREEN token as both a governance and incentive mechanism, rewarding active participation in sustainability initiatives.

## Features

### Governance System
- **Proposal Creation**: Token holders with sufficient stake can create proposals for green programs and policies
- **Token-Weighted Voting**: Voting power is proportional to staked GREEN tokens
- **Quorum Requirements**: Proposals require 20% of total token supply participation to pass
- **Automatic Finalization**: Proposals are finalized after the voting period with automatic program creation for passed proposals

### Token Economics
- **GREEN Token**: Fungible governance and incentive token (SIP-010 compatible)
- **Staking Mechanism**: Users stake tokens to participate in governance
- **Voting Rewards**: Voters receive 1,000 micro-tokens as rewards for participation
- **Initial Supply**: 1,000,000,000,000 micro-tokens (1 million tokens)

### Impact Verification
- **Oracle Integration**: Authorized oracles submit verified impact reports
- **Environmental Metrics**: Track carbon reduction, trees planted, and energy saved
- **Impact Scoring**: Programs receive cumulative impact scores based on verified reports
- **Verification Status**: Multi-stage verification (Unverified, Pending, Verified, Rejected)

### Green Programs
- **Funding Allocation**: Approved proposals automatically create funded programs
- **Progress Tracking**: Monitor funding spent vs. allocated
- **Carbon Offset Tracking**: Aggregate carbon offset measurements per program
- **Activity Management**: Programs can be activated or deactivated

### Member Statistics
- **Participation Tracking**: Track proposals created, votes cast, and rewards earned
- **Impact Contribution**: Measure individual member contributions to environmental impact

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | SIP-010 Fungible Token |
| Voting Period | 1,440 blocks (~10 days) |
| Minimum Proposal Threshold | 1,000,000 micro-tokens |
| Quorum Percentage | 20% |
| Vote Reward | 1,000 micro-tokens |
| Initial Token Supply | 1,000,000,000,000 micro-tokens |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller is not authorized |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal does not exist |
| u102 | ERR-PROPOSAL-EXPIRED | Proposal has expired |
| u103 | ERR-PROPOSAL-NOT-ACTIVE | Proposal is not in active state |
| u104 | ERR-ALREADY-VOTED | User has already voted on this proposal |
| u105 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u106 | ERR-INVALID-PROPOSAL | Invalid proposal parameters |
| u107 | ERR-VOTING-ENDED | Voting period has ended |
| u108 | ERR-VOTING-NOT-ENDED | Voting period has not ended yet |
| u109 | ERR-ORACLE-NOT-AUTHORIZED | Oracle is not authorized |
| u110 | ERR-ALREADY-VERIFIED | Already verified |
| u111 | ERR-PROGRAM-NOT-FOUND | Green program not found |
| u112 | ERR-INVALID-AMOUNT | Invalid amount specified |
| u113 | ERR-TRANSFER-FAILED | Token transfer failed |

### Status Codes

**Proposal Status:**
| Code | Status |
|------|--------|
| u0 | Pending |
| u1 | Active |
| u2 | Passed |
| u3 | Rejected |
| u4 | Executed |

**Impact Verification Status:**
| Code | Status |
|------|--------|
| u0 | Unverified |
| u1 | Pending |
| u2 | Verified |
| u3 | Rejected |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/GreenDAO.git
cd GreenDAO
```

2. Install dependencies:
```bash
cd GreenDAO_contract
npm install
```

3. Verify Clarinet installation:
```bash
clarinet --version
```

4. Run tests:
```bash
clarinet test
```

5. Start a local development console:
```bash
clarinet console
```

## Usage

### Token Operations

**Transfer GREEN tokens:**
```clarity
(contract-call? .GreenDAO transfer u1000000 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKQ9WEH2M none)
```

**Stake tokens for governance:**
```clarity
(contract-call? .GreenDAO stake-tokens u5000000)
```

**Unstake tokens:**
```clarity
(contract-call? .GreenDAO unstake-tokens u2000000)
```

### Governance Operations

**Create a proposal:**
```clarity
(contract-call? .GreenDAO create-proposal
    "Solar Panel Initiative"
    "Fund installation of solar panels on community buildings to reduce carbon emissions and energy costs."
    "Renewable Energy"
    u50000000)
```

**Vote on a proposal:**
```clarity
;; Vote in favor
(contract-call? .GreenDAO vote u1 true)

;; Vote against
(contract-call? .GreenDAO vote u1 false)
```

**Finalize a proposal after voting ends:**
```clarity
(contract-call? .GreenDAO finalize-proposal u1)
```

### Oracle Operations (Admin Only)

**Add an authorized oracle:**
```clarity
(contract-call? .GreenDAO add-oracle 'SP3FGQ8Z7JY9BWYZ5WM53E0M9NK7WHJF0691NZ159 "Climate Oracle")
```

**Submit an impact report:**
```clarity
(contract-call? .GreenDAO submit-impact-report
    u1          ;; program-id
    u5000       ;; carbon-reduced (kg CO2)
    u100        ;; trees-planted
    u10000)     ;; energy-saved (kWh)
```

### Query Functions

**Get proposal details:**
```clarity
(contract-call? .GreenDAO get-proposal u1)
```

**Check voting status:**
```clarity
(contract-call? .GreenDAO is-voting-active u1)
```

**Get quorum status:**
```clarity
(contract-call? .GreenDAO get-quorum-status u1)
```

**Get member statistics:**
```clarity
(contract-call? .GreenDAO get-member-stats 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKQ9WEH2M)
```

**Get green program details:**
```clarity
(contract-call? .GreenDAO get-green-program u1)
```

## Contract Functions

### Administrative Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `initialize` | None | Initialize contract with initial token supply (owner only) |
| `transfer-ownership` | `new-owner: principal` | Transfer contract ownership |
| `add-oracle` | `oracle: principal, name: string-ascii` | Add authorized impact oracle |
| `remove-oracle` | `oracle: principal` | Remove authorized oracle |
| `mint-rewards` | `recipient: principal, amount: uint` | Mint reward tokens (owner only) |

### Token Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `transfer` | `amount: uint, sender: principal, recipient: principal, memo: optional buff` | Transfer GREEN tokens |
| `stake-tokens` | `amount: uint` | Stake tokens for governance participation |
| `unstake-tokens` | `amount: uint` | Withdraw staked tokens |

### Proposal Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `create-proposal` | `title: string-ascii, description: string-ascii, category: string-ascii, requested-funding: uint` | Create new governance proposal |
| `vote` | `proposal-id: uint, vote-for: bool` | Cast vote on active proposal |
| `finalize-proposal` | `proposal-id: uint` | Finalize proposal after voting period |

### Oracle Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `submit-impact-report` | `program-id: uint, carbon-reduced: uint, trees-planted: uint, energy-saved: uint` | Submit verified impact metrics |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-proposal` | `proposal-id: uint` | Proposal details |
| `get-proposal-count` | None | Total number of proposals |
| `get-vote` | `proposal-id: uint, voter: principal` | Vote details for user |
| `get-staked-balance` | `staker: principal` | Staked token amount |
| `get-total-staked` | None | Total staked tokens |
| `get-balance` | `account: principal` | GREEN token balance |
| `get-total-supply` | None | Total GREEN token supply |
| `get-green-program` | `program-id: uint` | Green program details |
| `get-program-count` | None | Total number of programs |
| `get-impact-report` | `program-id: uint, report-id: uint` | Impact report details |
| `is-oracle-authorized` | `oracle: principal` | Oracle authorization status |
| `get-member-stats` | `member: principal` | Member participation statistics |
| `get-contract-owner` | None | Current contract owner |
| `is-voting-active` | `proposal-id: uint` | Whether voting is active |
| `get-quorum-status` | `proposal-id: uint` | Quorum progress and status |
| `get-voting-period` | None | Voting period in blocks |
| `get-min-proposal-threshold` | None | Minimum tokens to create proposal |

## Data Structures

### Proposal
```clarity
{
    proposer: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    requested-funding: uint,
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    status: uint,
    executed: bool
}
```

### Green Program
```clarity
{
    proposal-id: uint,
    name: (string-ascii 100),
    funding-allocated: uint,
    funding-spent: uint,
    impact-score: uint,
    verification-status: uint,
    verified-by: (optional principal),
    carbon-offset: uint,
    active: bool
}
```

### Impact Report
```clarity
{
    oracle: principal,
    carbon-reduced: uint,
    trees-planted: uint,
    energy-saved: uint,
    timestamp: uint,
    verified: bool
}
```

### Member Stats
```clarity
{
    proposals-created: uint,
    votes-cast: uint,
    total-rewards-earned: uint,
    impact-contributed: uint
}
```

## Deployment

### Local Development

1. Start Clarinet console:
```bash
cd GreenDAO_contract
clarinet console
```

2. Deploy and initialize:
```clarity
(contract-call? .GreenDAO initialize)
```

### Testnet Deployment

1. Configure your Clarinet.toml with testnet settings

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply deployment:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Configure mainnet deployment in Clarinet.toml

3. Generate mainnet deployment:
```bash
clarinet deployments generate --mainnet
```

4. Review and apply:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Steps

1. **Initialize the contract** by calling `initialize` to mint the initial token supply

2. **Add authorized oracles** for impact verification:
```clarity
(contract-call? .GreenDAO add-oracle 'ORACLE_ADDRESS "Oracle Name")
```

3. **Distribute tokens** to initial participants or set up a distribution mechanism

4. **Transfer ownership** if deploying on behalf of a DAO multisig

## Security Notes

### Access Control
- Contract owner functions are protected by the `is-owner` check
- Oracle functions require authorization via `is-authorized-oracle`
- Token transfers require sender authorization (`tx-sender` must equal sender)

### Voting Security
- Users can only vote once per proposal (enforced by `ERR-ALREADY-VOTED`)
- Voting power is determined by staked tokens at vote time
- Proposals cannot be voted on after the voting period ends

### Token Security
- Staked tokens are locked in the contract until unstaked
- Users cannot unstake more than their staked balance
- Zero-amount operations are rejected

### Oracle Trust Model
- Oracles are trusted entities authorized by the contract owner
- Impact reports are immediately marked as verified when submitted by authorized oracles
- Consider implementing a multi-oracle consensus mechanism for production deployments

### Recommendations

1. **Timelock**: Consider adding a timelock for administrative functions
2. **Multi-sig**: Deploy with a multi-signature wallet as the contract owner
3. **Oracle Redundancy**: Use multiple oracles for critical impact verification
4. **Audit**: Conduct a professional security audit before mainnet deployment
5. **Gradual Rollout**: Start with limited funding and gradually increase limits
6. **Emergency Pause**: Consider implementing an emergency pause mechanism

### Known Limitations

- Votes cannot be changed once cast
- No delegation mechanism for voting power
- Impact reports cannot be contested after submission
- No built-in funding disbursement mechanism (requires separate treasury management)

## License

This project is licensed under the MIT License. See the LICENSE file for details.

---

For questions and support, please open an issue in the repository or contact the development team.
