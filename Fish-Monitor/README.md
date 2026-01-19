# Marine Fisheries Sustainability Tracker Contract

A blockchain-based certification and monitoring system for sustainable commercial fishing operations built on the Stacks blockchain using Clarity smart contracts.

## Overview

This smart contract provides a transparent, tamper-proof system for tracking fishing activities, enforcing catch quotas, validating sustainability practices, and incentivizing responsible fishing through a reward mechanism. It enables regulatory authorities and commercial fishers to maintain verifiable records of marine resource management.

## Key Features

- Fisher registration and profile management
- Sustainability certification issuance and tracking
- Fishing activity logging with geographic coordinates
- Species quota management and enforcement
- Fishing equipment approval registry
- Sustainability reward calculations
- Certification expiration and revocation capabilities

## Constants

### Sustainability Metrics
- **Minimum Certification Threshold**: 70 points
- **Maximum Sustainability Rating**: 100 points
- **Certification Duration**: 365 blocks
- **Sustainability Reward Factor**: 10x multiplier

### Geographic Boundaries
- **Latitude Range**: -90 to 90 degrees
- **Longitude Range**: -180 to 180 degrees

### Operational Limits
- **Maximum Yearly Quota**: 1,000,000 units
- **Maximum Single Trip Catch**: 10,000 units
- **Maximum Environmental Impact Score**: 100 points

## Data Structures

### Commercial Fisher Registry
Stores comprehensive profile data for each registered fisher:
- Fisher full name
- Vessel registration name
- Commercial license ID
- Registration block height
- Active status
- Cumulative catch weight
- Current sustainability rating
- Most recent activity block

### Sustainability Certification Records
Tracks all issued certifications:
- Certified fisher address
- Issue and expiration block heights
- Certification category
- Score value
- Issuing authority
- Active status

### Fishing Activity Log
Maintains detailed records of all fishing trips:
- Fisher address
- Activity timestamp (block height)
- Species caught
- Total catch weight
- Geographic coordinates (latitude/longitude)
- Equipment used
- Trip sustainability score

### Species Quota Regulations
Manages regulatory limits for fish species:
- Allocated annual quota
- Consumed quota amount
- Seasonal opening and closing blocks
- Minimum legal size requirements

### Approved Fishing Equipment
Registry of approved gear with sustainability assessments:
- Equipment sustainability score
- Regulatory approval status
- Environmental impact rating

## Public Functions

### register-new-fisher
Registers a new commercial fisher with vessel and licensing credentials.

**Parameters:**
- `fisher-name` (string-ascii 50): Full name of the fisher
- `vessel-name` (string-ascii 50): Name of the fishing vessel
- `license-number` (string-ascii 20): Commercial fishing license ID

**Returns:** Principal address of the registered fisher

**Validations:**
- All text fields must be non-empty
- Fisher cannot be already registered

### grant-sustainability-certification
Issues a sustainability certification to a qualified fisher.

**Parameters:**
- `recipient-fisher-address` (principal): Address of the fisher receiving certification
- `certification-type` (string-ascii 30): Category of certification
- `awarded-score` (uint): Sustainability score (must be 70-100)

**Returns:** Certification ID

**Authorization:** Administrative authority only

**Validations:**
- Score must meet minimum threshold (70)
- Fisher must be registered
- Valid principal address required

### record-completed-fishing-trip
Records a completed fishing trip with comprehensive catch and location data.

**Parameters:**
- `species-caught` (string-ascii 30): Name of the fish species
- `catch-weight-amount` (uint): Total weight of catch
- `latitude-coordinate` (int): Fishing location latitude
- `longitude-coordinate` (int): Fishing location longitude
- `equipment-type-used` (string-ascii 30): Type of fishing gear used

**Returns:** Activity log ID

**Validations:**
- Coordinates must be within valid geographic ranges
- Catch amount must not exceed trip limit
- Species quota must not be exceeded
- Equipment must be approved
- Fisher must be registered

**Effects:**
- Updates fisher's cumulative catch weight
- Recalculates sustainability rating
- Updates species quota consumption
- Logs activity with timestamp and location

### compute-fisher-sustainability-reward
Calculates sustainability reward based on fisher performance metrics.

**Parameters:**
- `fisher-to-evaluate` (principal): Address of the fisher to evaluate

**Returns:** Calculated reward amount

**Formula:** (Total Catch × Sustainability Score) × Reward Factor (10)

**Requirements:**
- Fisher must have sustainability score of at least 70
- Fisher must be registered

### establish-species-quota-regulations
Sets regulatory catch limits and seasonal restrictions for a fish species.

**Parameters:**
- `target-species` (string-ascii 30): Species name
- `annual-quota-limit` (uint): Maximum annual catch allowed
- `season-opening-block` (uint): Block height when season opens
- `season-closing-block` (uint): Block height when season closes
- `minimum-size-requirement` (uint): Minimum legal size in centimeters

**Authorization:** Administrative authority only

**Validations:**
- Quota must be within limits (1-1,000,000)
- Season closing must be after opening
- Minimum size must be positive

### register-approved-fishing-gear
Registers fishing equipment with sustainability rating and environmental assessment.

**Parameters:**
- `gear-equipment-name` (string-ascii 30): Name of the equipment
- `sustainability-rating-score` (uint): Sustainability score (70-100)
- `environmental-impact-score` (uint): Impact rating (0-100)

**Authorization:** Administrative authority only

### revoke-fisher-certification
Revokes a previously issued certification due to compliance violations.

**Parameters:**
- `certification-id-to-revoke` (uint): ID of certification to revoke

**Authorization:** Administrative authority only

## Read-Only Functions

### verify-fisher-has-active-certification
Checks whether a fisher currently holds any valid active certifications.

**Parameters:**
- `fisher-to-check` (principal): Fisher address to verify

**Returns:** Boolean indicating active certification status

### validate-specific-fisher-certification
Validates a specific certification ID for a given fisher address.

**Parameters:**
- `fisher-to-validate` (principal): Fisher address
- `certification-id-to-validate` (uint): Certification ID

**Returns:** Boolean indicating validity

### retrieve-fisher-profile-data
Retrieves complete profile information for a registered fisher.

**Parameters:**
- `fisher-lookup-address` (principal): Fisher address

**Returns:** Fisher profile data or none

### retrieve-certification-details
Retrieves detailed information for a specific certification record.

**Parameters:**
- `certification-lookup-id` (uint): Certification ID

**Returns:** Certification record or none

### retrieve-activity-log-details
Retrieves detailed information for a specific fishing activity record.

**Parameters:**
- `activity-lookup-id` (uint): Activity log ID

**Returns:** Activity record or none

### retrieve-species-quota-data
Retrieves quota regulations and current status for a fish species.

**Parameters:**
- `species-lookup-name` (string-ascii 30): Species name

**Returns:** Quota data or none

### retrieve-equipment-approval-data
Retrieves approval status and ratings for fishing equipment.

**Parameters:**
- `equipment-lookup-name` (string-ascii 30): Equipment name

**Returns:** Equipment data or none

### retrieve-system-statistics
Retrieves comprehensive system-wide operational statistics.

**Returns:** Object containing:
- Total registered fishers
- Next certification ID
- Next activity log ID
- Total rewards distributed
- System administrator address

## Error Codes

### Authorization Errors
- **ERR-UNAUTHORIZED-ACCESS (100)**: Caller lacks administrative privileges
- **ERR-FISHER-NOT-FOUND (101)**: Fisher not registered in system
- **ERR-FISHER-ALREADY-REGISTERED (102)**: Fisher already exists
- **ERR-CERTIFICATION-NOT-FOUND (106)**: Certification ID not found
- **ERR-CERTIFICATION-EXPIRED (107)**: Certification has expired

### Validation Errors
- **ERR-INVALID-COORDINATES (103)**: Geographic coordinates out of range
- **ERR-INVALID-CATCH-AMOUNT (104)**: Catch amount exceeds limits
- **ERR-INVALID-SPECIES-NAME (111)**: Species name invalid
- **ERR-INVALID-DATA (114)**: General data validation failure

### Business Logic Errors
- **ERR-QUOTA-EXCEEDED (105)**: Species quota limit exceeded
- **ERR-INSUFFICIENT-SUSTAINABILITY-SCORE (108)**: Score below minimum threshold
- **ERR-REWARD-CALCULATION-FAILED (109)**: Reward calculation error
- **ERR-TRANSFER-FAILED (110)**: Token transfer failed
- **ERR-SEASON-CLOSED (112)**: Fishing season closed
- **ERR-EQUIPMENT-NOT-APPROVED (113)**: Equipment not approved for use

## Usage Examples

### Registering a New Fisher

```clarity
(contract-call? .fisheries-tracker register-new-fisher 
    "John Smith" 
    "Ocean Voyager" 
    "FL-12345-2025")
```

### Recording a Fishing Trip

```clarity
(contract-call? .fisheries-tracker record-completed-fishing-trip 
    "Atlantic Cod" 
    u500 
    42 
    -70 
    "Sustainable Net")
```

### Issuing a Certification (Admin Only)

```clarity
(contract-call? .fisheries-tracker grant-sustainability-certification 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 
    "MSC Certified" 
    u85)
```

### Setting Species Quota (Admin Only)

```clarity
(contract-call? .fisheries-tracker establish-species-quota-regulations 
    "Atlantic Cod" 
    u100000 
    u1000 
    u2000 
    u35)
```

## Security Considerations

- Only the administrative authority (contract deployer) can issue certifications, set quotas, approve equipment, and revoke certifications
- All fishing activities are permanently recorded on the blockchain
- Geographic coordinates are validated to prevent invalid location data
- Quota enforcement prevents overfishing at the contract level
- Certification expiration is enforced based on block height
- All data inputs are validated before processing

## Integration Notes

- Block heights are used for time-based operations (seasons, certification expiry)
- Sustainability scores are calculated as weighted averages based on catch volumes
- Equipment approval directly influences trip sustainability scores
- The system maintains running totals of catches per species for quota management