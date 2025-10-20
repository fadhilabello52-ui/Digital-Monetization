# Digital Content Marketplace

Version: 1.0.1

A decentralized marketplace smart contract for digital content with subscription-based access and NFT license management, built on the Stacks blockchain using Clarity.

## Overview

This smart contract enables creators to monetize digital content through direct purchases and subscription models. It supports premium content gating, NFT-based license ownership, automated revenue distribution between platform and creators, and flexible subscription management. Content licenses are issued as non-fungible tokens providing proof of ownership.

## Features

- Direct content purchase with NFT-based licensing
- Subscription system for premium content access
- Automated revenue split between platform and creators
- NFT licenses as proof of content ownership
- Configurable creator revenue shares
- Content registry with pricing and metadata
- Premium content gating requiring active subscriptions

## Contract Architecture

### Token Systems

**Fungible Token**: `content-token`
- Used for all transactions within the marketplace
- Handles payments for content purchases and subscriptions

**Non-Fungible Token**: `content-license`
- Represents ownership of purchased content
- Unique combination of content-id and user principal
- Provides verifiable proof of license ownership

### Data Structures

**content-registry**
- Stores all registered content information
- Fields: creator, price, total-revenue, requires-subscription

**user-subscriptions**
- Tracks active user subscriptions
- Fields: expiration-block

**creator-revenue-shares**
- Custom revenue split configurations per creator
- Fields: share-percentage

## Configuration Constants

| Constant | Value | Description |
|----------|-------|-------------|
| platform-fee-percentage | 20% | Platform's share of content sales |
| creator-fee-percentage | 80% | Creator's share of content sales |
| subscription-cost-per-unit | 10 tokens | Cost per time unit of subscription |
| blocks-per-time-unit | 144 blocks | Blocks per subscription time unit |
| max-content-price | 1,000,000,000 | Maximum allowed content price |
| max-subscription-duration | 365 units | Maximum subscription duration |

## Public Functions

### register-content

Registers new content in the marketplace.

**Parameters:**
- `content-price` (uint): Price of the content in tokens
- `requires-subscription` (bool): Whether content requires active subscription

**Returns:** Content ID (uint)

**Access:** Contract owner only

**Requirements:**
- Price must be greater than 0 and less than max-content-price
- Only contract owner can register content

### activate-subscription

Activates or extends a user subscription.

**Parameters:**
- `duration-units` (uint): Number of time units for subscription

**Returns:** Expiration block height (uint)

**Requirements:**
- Duration must be between 1 and 365 units
- User must have sufficient content-token balance
- Transfers tokens to contract

**Cost Calculation:**
```
total_cost = duration_units × subscription_cost_per_unit
expiration = current_block + (duration_units × blocks_per_time_unit)
```

### purchase-content-license

Purchases a content license and mints an NFT.

**Parameters:**
- `content-id` (uint): ID of the content to purchase

**Returns:** Success boolean

**Requirements:**
- Content must exist
- If content requires subscription, user must have active subscription
- User must have sufficient token balance
- Automatically distributes revenue between platform and creator

**Process:**
1. Validates content exists and subscription status
2. Transfers payment from buyer to contract
3. Splits revenue between platform (20%) and creator (80%)
4. Mints NFT license to buyer
5. Updates total revenue for content

### configure-creator-share

Configures custom revenue share for specific creator.

**Parameters:**
- `creator-address` (principal): Address of the creator
- `share-percentage` (uint): Custom share percentage (0-100)

**Returns:** Success boolean

**Access:** Contract owner only

**Requirements:**
- Share percentage must be 100 or less
- Creator address cannot be contract owner

## Read-Only Functions

### get-content-details

Retrieves content information from registry.

**Parameters:**
- `content-id` (uint)

**Returns:** Optional content data object

### get-user-subscription-status

Checks if user has active subscription.

**Parameters:**
- `user-address` (principal)

**Returns:** Optional expiration block height (none if expired/not found)

### verify-content-license

Verifies if user owns a content license.

**Parameters:**
- `user-address` (principal)
- `content-id` (uint)

**Returns:** Boolean indicating license ownership

### get-creator-share-percentage

Retrieves creator's revenue share configuration.

**Parameters:**
- `creator-address` (principal)

**Returns:** Share percentage object (defaults to 80% if not configured)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required permissions |
| u101 | ERR-CONTENT-NOT-FOUND | Content ID does not exist |
| u102 | ERR-SUBSCRIPTION-REQUIRED | Active subscription needed for premium content |
| u103 | ERR-OWNER-ONLY | Function restricted to contract owner |
| u104 | ERR-INVALID-SHARE-PERCENTAGE | Share percentage exceeds 100% |
| u105 | ERR-INVALID-PRICE | Price is zero or exceeds maximum |
| u106 | ERR-INVALID-DURATION | Duration is zero or exceeds maximum |
| u107 | ERR-OVERFLOW-ERROR | Arithmetic overflow detected |
| u108 | ERR-INVALID-CONTENT-ID | Content ID must be greater than zero |
| u109 | ERR-INVALID-ADDRESS | Invalid address provided |