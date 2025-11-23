# ChainCore

A unified, high-level protocol for multi-industry product tracking, aggregating and tokenizing supply chain data into synthetic indices on the Stacks blockchain.

## Overview

ChainCore is a comprehensive supply chain management protocol built in Clarity for the Stacks blockchain. It enables transparent product tracking across multiple industries while providing tokenized representations of supply chain data through synthetic indices.

## Features

### Product Tracking
- Register and track products across their entire supply chain journey
- Record location updates with detailed checkpoint history
- Support for multiple product statuses: Created, In-Transit, Delivered, Verified
- Complete audit trail with timestamp and handler information

### Multi-Industry Support
- Agriculture
- Manufacturing
- Pharmaceuticals
- Logistics
- Retail

### Synthetic Indices
- Aggregate supply chain data into tokenized synthetic indices
- Track industry-specific metrics including total value and transit times
- Weighted product components for customized index composition
- Reliability scoring for supply chain performance

### Token Economy
- Native CCT (ChainCore Token) with 6 decimals
- Token minting upon product registration
- Stake tokens on synthetic indices
- Standard token transfer functionality

### Participant Management
- Role-based participant registration
- Reputation scoring system
- Verification workflow for authorized handlers
- Track total products handled per participant

## Technical Specifications

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity (Version 3)
- **Token Standard**: SIP-010 compatible fungible token
- **Token Name**: ChainCore Token
- **Token Symbol**: CCT
- **Token Decimals**: 6

### Error Codes

| Code | Description |
|------|-------------|
| u100 | Not authorized |
| u101 | Product not found |
| u102 | Product already exists |
| u103 | Invalid status |
| u104 | Invalid industry |
| u105 | Index not found |
| u106 | Insufficient data |
| u107 | Invalid weight |
| u108 | Participant already exists |
| u109 | Participant not found |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Stacks CLI](https://docs.stacks.co/docs/stacks-academy/stacks-cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/ChainCore.git
cd ChainCore/ChainCore_contract
```

2. Install dependencies and verify setup:
```bash
clarinet check
```

3. Run the test console:
```bash
clarinet console
```

## Usage Examples

### Register as a Participant

Before interacting with the protocol, users must register as authorized participants:

```clarity
(contract-call? .ChainCore register-participant u1 "supplier")
```

Parameters:
- `industry`: Industry code (u1-u5)
- `role`: Role description (string-ascii 32)

### Register a Product

Create a new product entry in the supply chain:

```clarity
(contract-call? .ChainCore register-product
  "Organic Coffee Beans"    ;; name
  u1                        ;; industry (Agriculture)
  "Colombia, Bogota"        ;; origin
  u1000000)                 ;; value in micro-units
```

### Update Product Location

Record product movement through the supply chain:

```clarity
(contract-call? .ChainCore update-product-location
  u1                                    ;; product-id
  "Panama City, Distribution Center"    ;; new-location
  "Cleared customs, awaiting transport" ;; notes
)
```

### Update Product Status

Change the status of a product:

```clarity
(contract-call? .ChainCore update-product-status u1 u3) ;; Mark as Delivered
```

Status codes:
- `u1`: Created
- `u2`: In-Transit
- `u3`: Delivered
- `u4`: Verified

### Create a Synthetic Index

Create an index to aggregate supply chain data:

```clarity
(contract-call? .ChainCore create-synthetic-index
  "Agriculture Supply Index"  ;; name
  u1)                         ;; industry
```

### Add Product to Index

Include a product in a synthetic index with weighted contribution:

```clarity
(contract-call? .ChainCore add-product-to-index
  u1    ;; index-id
  u1    ;; product-id
  u50)  ;; weight (1-100)
```

### Stake Tokens on Index

Stake CCT tokens on a synthetic index:

```clarity
(contract-call? .ChainCore stake-on-index u1 u500000)
```

### Transfer Tokens

Transfer CCT tokens between accounts:

```clarity
(contract-call? .ChainCore transfer
  u100000                      ;; amount
  tx-sender                    ;; sender
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient
  none)                        ;; memo (optional)
```

### Query Functions

```clarity
;; Get product details
(contract-call? .ChainCore get-product u1)

;; Get checkpoint information
(contract-call? .ChainCore get-checkpoint u1 u0)

;; Get synthetic index details
(contract-call? .ChainCore get-index u1)

;; Get participant information
(contract-call? .ChainCore get-participant tx-sender)

;; Get token balance
(contract-call? .ChainCore get-balance tx-sender)

;; Get total products tracked
(contract-call? .ChainCore get-total-products)

;; Get total tracked value
(contract-call? .ChainCore get-total-tracked-value)

;; Get protocol fee rate
(contract-call? .ChainCore get-protocol-fee-rate)
```

## Contract Functions Documentation

### Public Functions

#### Participant Management

| Function | Description | Access |
|----------|-------------|--------|
| `register-participant` | Register as a supply chain participant | Anyone |
| `verify-participant` | Verify a participant's credentials | Contract Owner |

#### Product Management

| Function | Description | Access |
|----------|-------------|--------|
| `register-product` | Register a new product in the supply chain | Authorized Participants |
| `update-product-location` | Update product location and add checkpoint | Authorized Participants |
| `update-product-status` | Update the status of a product | Product Owner / Contract Owner |
| `verify-checkpoint` | Verify a product checkpoint | Contract Owner |

#### Synthetic Index Management

| Function | Description | Access |
|----------|-------------|--------|
| `create-synthetic-index` | Create a new synthetic index | Authorized Participants |
| `add-product-to-index` | Add a product to an index | Index Creator |

#### Token Operations

| Function | Description | Access |
|----------|-------------|--------|
| `stake-on-index` | Stake tokens on a synthetic index | Anyone |
| `unstake-from-index` | Unstake tokens from an index | Token Holder |
| `transfer` | Transfer CCT tokens | Token Holder |

#### Administration

| Function | Description | Access |
|----------|-------------|--------|
| `set-protocol-fee-rate` | Update protocol fee rate (max 10%) | Contract Owner |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-product` | Retrieve product details by ID |
| `get-checkpoint` | Get checkpoint information |
| `get-index` | Get synthetic index details |
| `get-index-component` | Get index component weight and metadata |
| `get-participant` | Get participant information |
| `get-index-holdings` | Get token holdings for an index |
| `get-total-products` | Get total number of products tracked |
| `get-total-indices` | Get total number of indices created |
| `get-total-tracked-value` | Get cumulative value of all tracked products |
| `get-protocol-fee-rate` | Get current protocol fee rate |
| `get-balance` | Get CCT token balance for an account |
| `get-name` | Get token name |
| `get-symbol` | Get token symbol |
| `get-decimals` | Get token decimals |
| `get-total-supply` | Get total CCT token supply |

## Deployment Guide

### Local Development

1. Start the Clarinet console:
```bash
cd ChainCore_contract
clarinet console
```

2. Deploy and test contracts in the REPL environment.

### Testnet Deployment

1. Configure your Stacks wallet and ensure you have testnet STX.

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply deployment:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

2. Review the deployment plan carefully.

3. Apply deployment with your mainnet wallet:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. The deployer address becomes the CONTRACT-OWNER with administrative privileges.

2. Register initial participants and verify them:
```clarity
(contract-call? .ChainCore verify-participant 'SP...)
```

3. Set appropriate protocol fee rate if different from default (0.25%):
```clarity
(contract-call? .ChainCore set-protocol-fee-rate u50) ;; 0.5%
```

## Security Notes

### Access Control

- **Contract Owner**: The deploying address has administrative privileges including participant verification, checkpoint verification, and fee rate updates. This address cannot be changed after deployment.

- **Authorized Participants**: Only registered and verified participants can register products and create indices. Ensure proper vetting before verification.

- **Token Permissions**: Token transfers require sender authorization via `tx-sender` check.

### Important Considerations

1. **Immutable Deployment**: Once deployed, the contract owner address is fixed. Ensure proper key management for the deploying wallet.

2. **Protocol Fee Limits**: The protocol fee rate is capped at 10% (u1000 basis points) to prevent excessive fees.

3. **Weight Validation**: Index component weights are validated to be between 1 and 100 to ensure meaningful contribution calculations.

4. **Industry Validation**: All industry codes are validated to be within the supported range (u1-u5).

5. **Token Minting**: Tokens are minted upon product registration equal to the product value. Consider economic implications when setting product values.

6. **Staking Mechanism**: Staked tokens are burned and re-minted upon unstaking. Ensure users understand the staking/unstaking process.

### Audit Recommendations

- Conduct thorough testing on testnet before mainnet deployment
- Consider a third-party security audit for production use
- Implement monitoring for unusual contract activity
- Establish clear governance procedures for participant verification
- Document key management procedures for the contract owner address

### Known Limitations

- No mechanism to revoke participant authorization
- Contract owner cannot be transferred
- No pause mechanism for emergency situations
- Product ownership cannot be transferred

## Data Structures

### Product Data
```clarity
{
  owner: principal,
  industry: uint,
  name: (string-ascii 64),
  origin: (string-ascii 128),
  current-location: (string-ascii 128),
  status: uint,
  value: uint,
  created-at: uint,
  last-updated: uint,
  checkpoints: uint
}
```

### Checkpoint Data
```clarity
{
  location: (string-ascii 128),
  handler: principal,
  timestamp: uint,
  notes: (string-ascii 256),
  verified: bool
}
```

### Synthetic Index Data
```clarity
{
  name: (string-ascii 64),
  industry: uint,
  total-products: uint,
  total-value: uint,
  avg-transit-time: uint,
  reliability-score: uint,
  last-calculated: uint,
  creator: principal
}
```

### Participant Data
```clarity
{
  industry: uint,
  role: (string-ascii 32),
  reputation-score: uint,
  total-handled: uint,
  verified: bool
}
```

## License

[Specify your license here]

## Contributing

[Add contribution guidelines here]

## Support

[Add support contact information here]
