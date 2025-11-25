# VoiceRight

A Clarity smart contract protocol for minting and managing voice actor performance rights and audio content ownership on the Stacks blockchain.

## Overview

VoiceRight enables voice actors to tokenize their performance rights as NFTs, providing a decentralized platform for ownership verification, royalty management, licensing, and marketplace transactions. Each NFT represents a unique voice performance with associated metadata, audio content hash, and customizable royalty structures.

## Features

- **NFT-Based Performance Rights**: Mint unique tokens representing voice actor performances
- **Audio Content Verification**: Store IPFS/content hashes for audio file verification
- **Customizable Royalties**: Set royalty percentages (up to 50%) for secondary sales
- **Built-in Marketplace**: List, unlist, and purchase performance rights with automated royalty distribution
- **Licensing System**: Grant and revoke licenses for specific use cases with optional expiration dates
- **Royalty Tracking**: Automatic tracking of creator earnings from secondary sales
- **Platform Fee Management**: Configurable platform fees (max 10%) managed by contract owner
- **Ownership Transfer**: Transfer performance rights between principals

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Token Standard**: Non-Fungible Token (NFT)
- **Token Name**: voice-performance-right
- **Version**: 1.0.0

### Contract Constants

- **Maximum Royalty**: 50% (5000 basis points)
- **Default Platform Fee**: 2.5% (250 basis points)
- **Platform Fee Cap**: 10% (1000 basis points)

### Data Structures

**Performance Rights Metadata**
- Creator address
- Title (up to 256 ASCII characters)
- Audio content hash (64 ASCII characters)
- Creation block height
- Royalty percentage

**Licenses**
- Licensee principal
- License grant block height
- Optional expiration block height
- License type descriptor
- Payment amount

**Marketplace Listings**
- Seller principal
- Price in microSTX
- Listing block height

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (v14 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd VoiceRight
```

2. Navigate to the contract directory:
```bash
cd VoiceRight_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Minting a Performance Right

```clarity
(contract-call? .VoiceRight mint-performance-right
  "My Voice Performance Title"
  "QmX7Y8Z9...contentHash"
  u1000) ;; 10% royalty
```

**Returns**: `(ok uint)` with the new token ID

### Listing for Sale

```clarity
(contract-call? .VoiceRight list-for-sale
  u1           ;; token-id
  u1000000)    ;; price in microSTX (1 STX)
```

### Purchasing a Listed NFT

```clarity
(contract-call? .VoiceRight purchase u1)
```

**Payment Distribution**:
- Platform fee (2.5%) to contract owner
- Creator royalty (if secondary sale)
- Remaining amount to seller

### Granting a License

```clarity
(contract-call? .VoiceRight grant-license
  u1                    ;; token-id
  'SP2...LICENSEE       ;; licensee principal
  "commercial-use"      ;; license type
  (some u144000)        ;; expires at block height
  u500000)              ;; payment amount
```

### Transferring Ownership

```clarity
(contract-call? .VoiceRight transfer-performance-right
  u1                    ;; token-id
  'SP2...RECIPIENT)     ;; recipient principal
```

### Querying Performance Right Details

```clarity
(contract-call? .VoiceRight get-performance-right u1)
```

**Returns**:
```clarity
(some {
  creator: principal,
  title: "My Voice Performance Title",
  audio-hash: "QmX7Y8Z9...contentHash",
  created-at: u12345,
  royalty-percentage: u1000
})
```

### Checking License Status

```clarity
(contract-call? .VoiceRight is-license-active
  u1                    ;; token-id
  'SP2...LICENSEE)      ;; licensee principal
```

## Contract Functions Documentation

### Public Functions

#### mint-performance-right
Mints a new voice performance right NFT.

**Parameters**:
- `title` (string-ascii 256): Performance title
- `audio-hash` (string-ascii 64): Content hash of audio file
- `royalty-percentage` (uint): Royalty in basis points (max 5000 = 50%)

**Returns**: `(ok uint)` with token ID

**Errors**:
- `err-invalid-royalty (u104)`: Royalty exceeds maximum

#### transfer-performance-right
Transfers NFT ownership to another principal.

**Parameters**:
- `token-id` (uint): Token to transfer
- `recipient` (principal): New owner address

**Returns**: `(ok true)`

**Errors**:
- `err-not-found (u101)`: Token does not exist
- `err-not-authorized (u102)`: Caller is not owner

#### list-for-sale
Lists a performance right on the marketplace.

**Parameters**:
- `token-id` (uint): Token to list
- `price` (uint): Price in microSTX

**Returns**: `(ok true)`

**Errors**:
- `err-not-found (u101)`: Token does not exist
- `err-not-authorized (u102)`: Caller is not owner
- `err-invalid-price (u106)`: Price must be greater than 0

#### unlist
Removes a marketplace listing.

**Parameters**:
- `token-id` (uint): Token to unlist

**Returns**: `(ok true)`

**Errors**:
- `err-not-found (u101)`: Listing does not exist
- `err-not-authorized (u102)`: Caller is not seller

#### purchase
Purchases a listed performance right.

**Parameters**:
- `token-id` (uint): Token to purchase

**Returns**: `(ok true)`

**Payment Flow**:
1. Platform fee sent to contract owner
2. Royalty sent to original creator (if secondary sale)
3. Remaining amount sent to seller
4. NFT transferred to buyer

**Errors**:
- `err-not-found (u101)`: Listing does not exist
- `err-transfer-failed (u105)`: STX transfer failed

#### grant-license
Grants a license to use a performance right.

**Parameters**:
- `token-id` (uint): Token to license
- `licensee` (principal): Address receiving license
- `license-type` (string-ascii 32): License descriptor
- `expires-at` (optional uint): Expiration block height
- `payment` (uint): License fee amount

**Returns**: `(ok true)`

**Errors**:
- `err-not-found (u101)`: Token does not exist
- `err-not-authorized (u102)`: Caller is not owner

#### revoke-license
Revokes a previously granted license.

**Parameters**:
- `token-id` (uint): Token with license
- `licensee` (principal): Address to revoke from

**Returns**: `(ok true)`

**Errors**:
- `err-not-found (u101)`: Token does not exist
- `err-not-authorized (u102)`: Caller is not owner

#### set-platform-fee
Updates the platform fee percentage (contract owner only).

**Parameters**:
- `new-fee` (uint): New fee in basis points (max 1000 = 10%)

**Returns**: `(ok true)`

**Errors**:
- `err-owner-only (u100)`: Caller is not contract owner
- `err-invalid-royalty (u104)`: Fee exceeds maximum

### Read-Only Functions

#### get-performance-right
Returns metadata for a performance right.

**Parameters**: `token-id` (uint)

**Returns**: `(optional {...})` with metadata or none

#### get-owner
Returns the current owner of a token.

**Parameters**: `token-id` (uint)

**Returns**: `(ok (optional principal))`

#### get-license
Returns license details for a specific token and licensee.

**Parameters**: `token-id` (uint), `licensee` (principal)

**Returns**: `(optional {...})` with license data or none

#### is-license-active
Checks if a license is currently active.

**Parameters**: `token-id` (uint), `licensee` (principal)

**Returns**: `(ok bool)`

#### get-listing
Returns marketplace listing details.

**Parameters**: `token-id` (uint)

**Returns**: `(optional {...})` with listing data or none

#### get-royalty-earnings
Returns total royalty earnings for a creator.

**Parameters**: `creator` (principal)

**Returns**: `{total-earned: uint}`

#### get-last-token-id
Returns the most recently minted token ID.

**Returns**: `(ok uint)`

#### get-platform-fee
Returns the current platform fee percentage.

**Returns**: `(ok uint)`

#### get-contract-owner
Returns the contract owner address.

**Returns**: `(ok principal)`

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Note the deployed contract address for integration

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment fees

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify deployment on Stacks Explorer

### Post-Deployment Configuration

After deployment, the contract owner may want to:
- Adjust platform fee if needed using `set-platform-fee`
- Document the contract address for frontend integration
- Set up monitoring for marketplace activity

## Security Notes

### Auditing
This contract has not been professionally audited. Users should conduct thorough testing and security review before mainnet deployment with significant value.

### Key Security Features

1. **Authorization Checks**: All sensitive functions verify caller permissions
2. **Royalty Caps**: Maximum royalty enforced at 50% to prevent excessive fees
3. **Platform Fee Limits**: Platform fee capped at 10%
4. **Owner-Only Functions**: Critical administrative functions restricted to contract owner
5. **Payment Validation**: Price and payment amount validation prevents zero-value transactions

### Considerations

- **Immutable Contract Owner**: The contract owner is set at deployment and cannot be changed
- **No Upgrade Path**: Clarity contracts are immutable once deployed
- **License Revocation**: Licenses can be revoked by current NFT owner at any time
- **Block Height Dependencies**: License expiration uses block heights, not timestamps
- **STX Transfer Risk**: Purchase function assumes sufficient STX balance from buyer
- **No Batch Operations**: All operations are single-token only

### Best Practices for Users

1. **Verify Audio Hashes**: Always verify audio content matches the stored hash
2. **Test on Testnet**: Thoroughly test all operations on testnet before mainnet use
3. **Monitor Licenses**: Track license expirations and renewals
4. **Set Reasonable Royalties**: Consider market standards when setting royalty percentages
5. **Secure Private Keys**: NFT ownership depends on wallet security
6. **Verify Listings**: Check listing details before purchasing

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Function restricted to contract owner |
| u101 | err-not-found | Token or listing not found |
| u102 | err-not-authorized | Caller lacks required permissions |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-royalty | Royalty percentage exceeds maximum |
| u105 | err-transfer-failed | STX transfer failed |
| u106 | err-invalid-price | Invalid price specified |
| u107 | err-insufficient-payment | Payment amount insufficient |

## License

This project is open source and available under standard open source licensing terms.

## Support

For questions, issues, or contributions, please open an issue in the project repository.

## Disclaimer

This smart contract is provided as-is without warranties. Users assume all risks associated with blockchain transactions and digital asset management. Always conduct due diligence before deploying to mainnet or transacting with significant value.
