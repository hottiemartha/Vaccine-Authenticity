# VaxChain: Decentralized Immunization Management System

## Overview

VaxChain is a blockchain-based platform built on the Stacks blockchain for comprehensive vaccine supply chain management and patient immunization tracking. The system provides end-to-end pharmaceutical traceability, cold-chain compliance monitoring, healthcare provider authorization, and patient safety through immutable distributed ledger technology.

## Key Features

- **Complete Vaccine Lifecycle Tracking**: Monitor vaccine batches from manufacturing through patient administration
- **Automated Cold-Chain Monitoring**: Real-time temperature compliance validation with violation tracking
- **Healthcare Provider Credentials**: Role-based authorization and license management system
- **Patient Immunization Records**: Multi-dose scheduling, validation, and complete vaccination history
- **Anti-Counterfeiting**: Cryptographic batch verification to prevent counterfeit vaccines
- **Adverse Event Reporting**: Pharmacovigilance system for post-vaccination monitoring
- **Inventory Management**: Cross-facility distribution oversight with capacity tracking
- **Regulatory Compliance**: Immutable timestamped audit trail for regulatory requirements

## Technical Specifications

### Language
Clarity smart contract language (Stacks blockchain)

### Cold-Chain Parameters
- Minimum safe storage temperature: -70°C
- Maximum safe storage temperature: 8°C
- Maximum allowed temperature violations: 2 per batch

### Immunization Protocol
- Minimum interval between doses: 21 blocks
- Maximum doses per patient: 4
- Maximum vaccination history records: 10 per patient
- Maximum adverse events tracked: 5 per patient

## Data Structures

### Batch Records
Tracks complete vaccine batch information including:
- Manufacturer and product details
- Production and expiry dates
- Remaining dose inventory
- Storage temperature and violations
- Current status and facility location
- Administrative notes

### Patient Records
Maintains comprehensive immunization history:
- Vaccination events with batch traceability
- Dose numbers and administration timestamps
- Healthcare provider and facility information
- Next dose scheduling
- Adverse event reports
- Medical contraindications

### Provider Credentials
Healthcare provider authorization management:
- Professional role designation
- Facility affiliation
- License expiration tracking

### Facility Registry
Healthcare facility management:
- Physical address information
- Maximum storage capacity
- Current inventory levels
- Temperature monitoring logs

## Error Codes

- `u100`: Unauthorized access
- `u101`: Invalid batch data
- `u102`: Batch already exists
- `u103`: Batch not found
- `u104`: Insufficient inventory
- `u105`: Invalid patient ID
- `u106`: Duplicate vaccination record
- `u107`: Temperature out of range
- `u108`: Batch expired
- `u109`: Facility not registered
- `u110`: Dose limit exceeded
- `u111`: Minimum interval not met
- `u112`: Owner-only operation
- `u113`: Invalid input format
- `u114`: Expiry must be future date
- `u115`: Invalid storage capacity
- `u116`: Invalid principal address
- `u117`: Cannot transfer to self

## Public Functions

### Administrative Functions

#### transfer-ownership
Transfers contract ownership to a new principal address.

**Parameters:**
- `new-owner`: Principal address of the new contract owner

**Authorization:** Contract owner only

#### register-provider
Registers a new healthcare provider with credentials.

**Parameters:**
- `provider-address`: Principal address of the provider
- `provider-role`: Role designation (max 20 characters)
- `provider-facility`: Affiliated facility name (max 100 characters)
- `license-expiry`: Block height when license expires

**Authorization:** Contract owner only

#### register-facility
Registers a new healthcare facility.

**Parameters:**
- `facility-name`: Name of the facility (max 100 characters)
- `facility-address`: Physical address (max 200 characters)
- `storage-capacity`: Maximum vaccine storage capacity

**Authorization:** Contract owner only

### Supply Chain Functions

#### create-batch
Creates a new vaccine batch record in the system.

**Parameters:**
- `batch-id`: Unique batch identifier (max 32 characters)
- `manufacturer`: Manufacturer name (max 50 characters)
- `product`: Product name (max 50 characters)
- `manufactured`: Production date (block height)
- `expires`: Expiry date (block height)
- `dose-count`: Total doses in batch
- `temp`: Storage temperature (integer)
- `facility`: Storage facility name (max 100 characters)

**Authorization:** Authorized healthcare providers only

**Validations:**
- Batch ID must be unique
- Expiry date must be in the future
- Expiry must be after production date
- Temperature must be within cold-chain range
- Dose count must be positive

#### update-batch-status
Updates the operational status of a vaccine batch.

**Parameters:**
- `batch-id`: Batch identifier
- `new-status`: New status designation (max 20 characters)

**Authorization:** Authorized healthcare providers only

#### record-temp-violation
Records a temperature violation incident for cold-chain monitoring.

**Parameters:**
- `batch-id`: Batch identifier
- `violation-temp`: Temperature at time of violation

**Authorization:** Authorized healthcare providers only

**Behavior:**
- Increments violation counter
- Automatically marks batch as "compromised" after exceeding maximum violations

### Patient Care Functions

#### administer-vaccine
Records a vaccination administration event.

**Parameters:**
- `patient-id`: Patient identifier (max 32 characters)
- `batch-id`: Vaccine batch identifier
- `facility-name`: Administration facility name

**Authorization:** Authorized healthcare providers only

**Validations:**
- Batch must be active and not expired
- Sufficient doses must be available
- Patient must not exceed maximum dose limit
- Minimum interval between doses must be met (for subsequent doses)

**Effects:**
- Decrements batch inventory
- Creates or updates patient vaccination record
- Calculates next dose due date
- Maintains complete audit trail

#### report-adverse-event
Records an adverse event following vaccination.

**Parameters:**
- `patient-id`: Patient identifier
- `event-description`: Description of adverse event (max 200 characters)

**Authorization:** Authorized healthcare providers only

## Read-Only Functions

### get-contract-owner
Returns the current contract owner principal.

### is-provider-authorized
Checks if a provider has valid, unexpired credentials.

**Parameters:**
- `provider`: Principal address to check

**Returns:** Boolean indicating authorization status

### get-batch-info
Retrieves complete batch information.

**Parameters:**
- `batch-id`: Batch identifier

**Returns:** Batch record or none if not found

### get-patient-history
Retrieves complete vaccination history for a patient.

**Parameters:**
- `patient-id`: Patient identifier

**Returns:** Patient record or none if not found

### get-facility-info
Retrieves facility registration and capacity data.

**Parameters:**
- `facility-name`: Facility name

**Returns:** Facility record or none if not found

### can-administer-batch
Validates whether a batch is eligible for administration.

**Parameters:**
- `batch-id`: Batch identifier

**Returns:** Boolean indicating eligibility

**Checks:**
- Batch status is "active"
- Doses remaining greater than zero
- Not expired
- Temperature violations within acceptable limit

## Usage Examples

### Registering a Healthcare Provider

```clarity
(contract-call? .vaxchain register-provider
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    "Physician"
    "City General Hospital"
    u1000000)
```

### Creating a Vaccine Batch

```clarity
(contract-call? .vaxchain create-batch
    "BATCH2024-001"
    "PharmaCore Inc"
    "COVID-19 mRNA Vaccine"
    u500000
    u600000
    u1000
    -60
    "City General Hospital")
```

### Administering a Vaccine

```clarity
(contract-call? .vaxchain administer-vaccine
    "PATIENT-12345"
    "BATCH2024-001"
    "City General Hospital")
```

### Reporting an Adverse Event

```clarity
(contract-call? .vaxchain report-adverse-event
    "PATIENT-12345"
    "Mild fever and fatigue reported 24 hours post-vaccination")
```

## Security Considerations

- All administrative functions restricted to contract owner
- Provider authorization required for supply chain and patient care operations
- License expiration enforced automatically
- Input validation on all string parameters
- Temperature compliance monitoring with automatic batch status updates
- Immutable audit trail for regulatory compliance

## Deployment Requirements

1. Deploy contract to Stacks blockchain
2. Register contract owner
3. Register healthcare facilities
4. Register authorized healthcare providers
5. Begin batch creation and vaccine administration operations

## Regulatory Compliance

The system maintains an immutable audit trail suitable for:
- FDA regulatory requirements
- WHO immunization program standards
- National vaccine registries
- Pharmacovigilance reporting
- Cold-chain compliance documentation