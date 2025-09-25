# Content Creator IP Registry

A comprehensive smart contract solution for social media content creators to register intellectual property rights, establish ownership, and manage monetization permissions on the Stacks blockchain.

## Description

The Content Creator IP Registry enables content creators to securely register their digital content, prove ownership, and monetize their work through flexible licensing mechanisms. This smart contract provides a decentralized framework for managing intellectual property rights in the digital content ecosystem.

## Features

### Core Functionality
- **Content Registration**: Register any digital content with IPFS hash, metadata, and ownership proof
- **Ownership Management**: Track and transfer content ownership with cryptographic verification
- **License Management**: Grant and manage usage licenses with customizable terms
- **Monetization Controls**: Set pricing for personal and commercial use cases
- **Revenue Tracking**: Automatic revenue distribution and tracking for creators
- **Flexible Licensing**: Support for exclusive, non-exclusive, Creative Commons, and custom licenses

### Content Types Supported
- Images
- Videos
- Audio files
- Text content
- Any digital media with content hash

### License Types
- **Personal Use**: Lower-cost licenses for personal/non-commercial use
- **Commercial Use**: Full commercial usage rights
- **Exclusive**: One-time exclusive ownership transfer
- **Creative Commons**: Open licensing with attribution

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Contract Version**: 1.0.0
- **Epoch**: 2.5
- **Token Standard**: STX for payments

### Contract Architecture

#### Data Structures

**Content Registry**
- Creator principal
- Content hash (IPFS/content identifier)
- Title and description
- Content type classification
- Creation timestamp (block height)
- License type and monetization settings
- Base pricing in micro-STX

**License Grants**
- Content ID and licensee mapping
- Grant timestamp and expiration
- License type and payment amount
- Custom terms and conditions

**Monetization Settings**
- Royalty percentages (0-100%)
- Resale permissions
- Separate pricing for commercial/personal use

## Installation

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet) installed
- [Node.js](https://nodejs.org/) v16 or higher
- Stacks wallet for testnet/mainnet deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd content-creator
```

2. Navigate to the contract directory:
```bash
cd content-creator_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

## Usage Examples

### Register New Content

```clarity
(register-content
    "QmHash123..." ;; IPFS hash
    "My Digital Art" ;; title
    "Beautiful digital artwork" ;; description
    "image" ;; content type
    "non-exclusive" ;; license type
    u1000000) ;; base price in micro-STX
```

### Purchase License

```clarity
(purchase-license
    u1 ;; content ID
    "commercial" ;; license type
    (some u52560)) ;; duration in blocks (optional)
```

### Transfer Ownership

```clarity
(transfer-ownership u1 'ST2NEWOWNER...)
```

### Update Monetization Settings

```clarity
(update-monetization-settings
    u1 ;; content ID
    u15 ;; 15% royalty
    true ;; resale allowed
    u2000000 ;; commercial price
    u500000) ;; personal price
```

## Contract Functions

### Public Functions

#### `register-content`
Register new content with intellectual property rights.

**Parameters:**
- `content-hash`: IPFS hash or content identifier
- `title`: Content title (max 256 chars)
- `description`: Content description (max 1024 chars)
- `content-type`: Type classification (image, video, audio, text)
- `license-type`: Default license type
- `base-price`: Base price in micro-STX

**Returns:** Content ID on success

#### `purchase-license`
Purchase usage license for registered content.

**Parameters:**
- `content-id`: Unique content identifier
- `license-type`: "personal" or "commercial"
- `duration-blocks`: Optional expiration in blocks

**Returns:** Success confirmation

#### `transfer-ownership`
Transfer content ownership (creator or current owner only).

**Parameters:**
- `content-id`: Content to transfer
- `new-owner`: Principal of new owner

**Returns:** Success confirmation

#### `update-monetization-settings`
Update pricing and royalty settings (creator only).

**Parameters:**
- `content-id`: Content to update
- `royalty-percentage`: Royalty rate (0-100)
- `resale-allowed`: Allow resale permissions
- `commercial-price`: Commercial use price
- `personal-price`: Personal use price

**Returns:** Success confirmation

#### `toggle-monetization`
Enable or disable monetization for content.

**Parameters:**
- `content-id`: Content to modify
- `enabled`: Monetization status

**Returns:** Success confirmation

### Read-Only Functions

#### `get-content-details`
Retrieve complete content information.

#### `get-content-owner`
Get current owner of content.

#### `get-license-info`
Get license details for specific user and content.

#### `has-valid-license`
Check if user has valid, unexpired license.

#### `get-creator-revenue`
Get total revenue earned by creator.

#### `get-monetization-settings`
Retrieve current monetization configuration.

## Development

### Running Tests

```bash
npm test
```

### Watch Mode
```bash
npm run test:watch
```

### Coverage Report
```bash
npm run test:report
```

## Deployment

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`
2. Deploy contract:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`
2. Ensure sufficient STX for deployment fees
3. Deploy contract:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Notes

### Access Controls
- Only content creators can update their content settings
- Ownership transfers require creator or current owner authorization
- License purchases are validated against monetization settings

### Error Handling
The contract implements comprehensive error codes:
- `ERR-UNAUTHORIZED` (100): Access denied
- `ERR-NOT-FOUND` (101): Content does not exist
- `ERR-ALREADY-EXISTS` (102): Content already registered
- `ERR-INVALID-PARAMS` (103): Invalid input parameters
- `ERR-EXPIRED` (104): License has expired
- `ERR-INSUFFICIENT-PAYMENT` (105): Payment amount too low

### Best Practices
- Always verify content hash authenticity off-chain
- Use IPFS for decentralized content storage
- Implement proper key management for wallet security
- Consider gas costs for frequent license purchases
- Validate license terms before granting usage rights

### Limitations
- Content creator queries require off-chain indexing for scalability
- License validation happens on-chain; enforcement requires off-chain mechanisms
- Content storage occurs off-chain (IPFS recommended)

## License

This project is licensed under the ISC License.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit a pull request

For bugs and feature requests, please open an issue with detailed information about the problem or enhancement.