# Digital Twin Asset Exchange Smart Contract

## Overview

The Digital Twin Asset Exchange is a comprehensive smart contract built on the Stacks blockchain that provides a decentralized marketplace for creating, trading, and managing digital twin assets. This contract enables users to mint digital representations of physical assets, manage access permissions, track interactions, and facilitate secure trading with built-in royalty mechanisms.

## Features

### Core Asset Management
- **Asset Creation**: Mint new digital twin assets with metadata, categories, and access controls
- **Ownership Transfer**: Secure transfer of asset ownership between users
- **Asset Locking**: Temporary prevention of transfers for security purposes
- **Metadata Management**: Update asset information including names, descriptions, and URI references

### Marketplace Trading
- **Listing Creation**: List assets for sale with customizable pricing and duration
- **Purchase Execution**: Automated purchase processing with fee distribution
- **Royalty System**: Automatic royalty payments to original creators
- **Listing Management**: Create, cancel, and manage marketplace listings

### Access Control System
- **Permission Levels**: Three-tier access system (public, restricted, private)
- **User Authorization**: Grant and revoke specific user permissions
- **Time-based Access**: Optional expiration dates for access permissions
- **Interaction Tracking**: Record and monitor asset interactions

### User Profile Management
- **Profile Registration**: Create user profiles with display names
- **Statistics Tracking**: Monitor user activity, sales, and purchases
- **Reputation System**: Track user reputation scores
- **Account Verification**: Administrative verification system

## Contract Architecture

### Data Structures

#### Primary Maps
- `digital-twin-assets`: Core asset registry with ownership and metadata
- `active-marketplace-listings`: Current marketplace listings
- `asset-access-permissions`: User access control permissions
- `asset-interaction-history`: Historical interaction records
- `registered-user-profiles`: User account information
- `asset-category-registry`: Asset categorization system

#### State Variables
- Asset ID counters and sequence tracking
- Marketplace fee configuration
- Platform-wide statistics
- Operational status flags

### Constants and Limits

#### Business Logic Limits
- Maximum royalty: 10% (1000 basis points)
- Maximum marketplace fee: 10% (1000 basis points)
- Maximum asset price: 1,000,000 STX
- Maximum listing duration: ~1 year (525,600 blocks)

#### String and Data Limits
- Asset names: 64 characters
- Descriptions: 256 characters
- Metadata URIs: 256 characters
- Categories: 32 characters
- Usernames: 32 characters

## Function Reference

### Asset Management Functions

#### `create-new-digital-twin-asset`
Creates a new digital twin asset with specified metadata and access controls.

**Parameters:**
- `asset-name`: Display name for the asset (max 64 chars)
- `asset-description`: Detailed description (max 256 chars)
- `metadata-uri`: URI pointing to additional metadata (max 256 chars)
- `category-identifier`: Asset category (max 32 chars)
- `access-level`: Access permission level (0=public, 1=restricted, 2=private)
- `royalty-percentage`: Creator royalty in basis points (max 1000 = 10%)

**Returns:** New asset ID

#### `modify-digital-twin-asset-metadata`
Updates metadata for an existing asset (owner only).

#### `transfer-asset-ownership`
Transfers asset ownership to another user.

#### `lock-asset-transfers` / `unlock-asset-transfers`
Temporarily prevents or allows asset transfers.

### Marketplace Functions

#### `create-marketplace-listing`
Lists an asset for sale on the marketplace.

**Parameters:**
- `asset-id`: ID of the asset to list
- `asking-price`: Price in microSTX
- `listing-duration`: Duration in blocks

#### `execute-asset-purchase`
Purchases a listed asset, handling payments and ownership transfer.

#### `cancel-marketplace-listing`
Removes an asset from the marketplace (owner only).

### Access Control Functions

#### `grant-user-access-permission`
Grants specific access permissions to a user for a restricted asset.

#### `revoke-user-access-permission`
Removes user access permissions.

#### `record-asset-interaction`
Records an interaction with an asset for tracking purposes.

### User Management Functions

#### `register-user-profile`
Creates a user profile with display name and statistics tracking.

#### `update-user-display-name`
Updates the user's display name.

### Administrative Functions

#### `update-marketplace-fee-percentage`
Updates the marketplace fee (administrator only).

#### `toggle-marketplace-operational-status`
Enables or disables marketplace operations.

#### `verify-user-account`
Marks a user account as verified (administrator only).

#### `register-new-asset-category`
Adds new asset categories to the registry.

### Read-Only Query Functions

- `get-digital-twin-asset-details`: Retrieve complete asset information
- `get-marketplace-listing-details`: Get listing information
- `get-user-profile-information`: Fetch user profile data
- `get-platform-marketplace-statistics`: Platform-wide statistics
- `calculate-asset-purchase-cost-breakdown`: Purchase cost analysis
- `check-user-asset-interaction-permissions`: Verify user permissions

## Pre-configured Asset Categories

The contract initializes with six predefined categories:

1. **iot-devices**: Internet of Things devices, sensors, and smart hardware
2. **smart-buildings**: Buildings, infrastructure, and architectural digital twins
3. **transportation**: Vehicles, logistics, and transportation systems
4. **manufacturing**: Industrial equipment, production lines, and manufacturing processes
5. **energy-systems**: Power generation, distribution, and energy management systems
6. **healthcare**: Medical devices, healthcare facilities, and patient monitoring systems

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR-UNAUTHORIZED-ACCESS | User lacks required permissions |
| 101 | ERR-ASSET-NOT-FOUND | Specified asset does not exist |
| 102 | ERR-ASSET-ALREADY-EXISTS | Asset or profile already exists |
| 103 | ERR-INVALID-PRICE-VALUE | Price outside acceptable range |
| 104 | ERR-INSUFFICIENT-BALANCE | Insufficient STX balance |
| 105 | ERR-ASSET-NOT-FOR-SALE | Asset not currently listed |
| 106 | ERR-CANNOT-PURCHASE-OWN-ASSET | Cannot buy your own asset |
| 107 | ERR-INVALID-ROYALTY-PERCENTAGE | Royalty exceeds maximum |
| 108 | ERR-MARKETPLACE-LISTING-EXPIRED | Listing has expired |
| 109 | ERR-INVALID-ACCESS-PERMISSION-LEVEL | Invalid permission level |
| 110 | ERR-ACCESS-PERMISSION-DENIED | Access not permitted |
| 111 | ERR-INVALID-METADATA-FORMAT | Metadata format invalid |
| 112 | ERR-ASSET-CURRENTLY-LOCKED | Asset transfers locked |
| 113 | ERR-INVALID-FEE-PERCENTAGE | Fee percentage invalid |
| 114 | ERR-INVALID-FIELD-IDENTIFIER | Invalid field identifier |
| 115 | ERR-INVALID-ASSET-IDENTIFIER | Invalid asset ID |
| 116 | ERR-INVALID-TIME-DURATION | Invalid time duration |
| 117 | ERR-INVALID-PRINCIPAL-ADDRESS | Invalid principal address |
| 118 | ERR-INVALID-INTERACTION-TYPE | Invalid interaction type |
| 119 | ERR-INVALID-DATA-HASH-FORMAT | Invalid data hash format |

## Security Features

### Access Control
- Owner-only functions for asset management
- Administrator-only functions for platform management
- Permission-based interaction system
- Asset transfer locking mechanism

### Validation
- Comprehensive input validation for all parameters
- String length limits to prevent overflow
- Price and fee range validation
- Principal address validation

### Financial Security
- Automatic fee calculation and distribution
- Royalty payment to original creators
- Prevention of self-purchase
- Listing expiration handling

## Usage Examples

### Creating a Digital Twin Asset
```clarity
(contract-call? .digital-twin-exchange create-new-digital-twin-asset
  "Smart Thermostat #001"
  "IoT thermostat with temperature and humidity monitoring"
  "https://metadata.example.com/thermostat-001.json"
  "iot-devices"
  u0  ;; Public access
  u500) ;; 5% royalty
```

### Listing an Asset for Sale
```clarity
(contract-call? .digital-twin-exchange create-marketplace-listing
  u1  ;; Asset ID
  u1000000  ;; 1 STX asking price
  u144000)  ;; ~1 month duration
```

### Purchasing an Asset
```clarity
(contract-call? .digital-twin-exchange execute-asset-purchase u1)
```