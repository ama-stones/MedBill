# MedBill

A HIPAA-compliant healthcare invoicing protocol built on the Stacks blockchain with insurance claim integration and flexible patient payment plans.

## Overview

MedBill is a decentralized smart contract system designed to streamline medical billing processes while maintaining patient privacy and regulatory compliance. The protocol enables healthcare providers to create medical bills, patients to submit insurance claims, and facilitates flexible payment options including installment plans.

## Features

### Core Functionality
- **Medical Bill Management**: Healthcare providers can create and track medical bills with encrypted diagnosis information
- **Insurance Claim Integration**: Patients can submit claims to authorized insurance companies for automated processing
- **Flexible Payment Plans**: Patients can set up customized installment payment plans with configurable frequency and duration
- **Direct Payments**: Support for direct patient payments with complete transaction history

### Security and Compliance
- **HIPAA Compliance**: Encrypted storage of sensitive medical information using hash-based encryption
- **Access Control**: Granular permission system allowing patients to grant and revoke access to their medical records
- **Authorization System**: Role-based access for healthcare providers and insurance companies
- **Audit Trail**: Complete payment history tracking for all transactions

### Participant Management
- **Provider Authorization**: Contract owner can authorize and revoke healthcare providers
- **Insurer Authorization**: Managed list of authorized insurance companies
- **Patient Privacy**: Patient-controlled access grants with expiration times

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Architecture

#### Data Structures

**Medical Bills**
- Patient and provider principals
- Bill amount and amount paid tracking
- Encrypted diagnosis hash (HIPAA-compliant)
- Service date and creation timestamp
- Status tracking (pending, submitted to insurance, partially paid, paid, overdue)
- Linked insurance claim reference

**Insurance Claims**
- Bill reference
- Insurance company and patient principals
- Claim and approved amounts
- Processing status (pending, approved, denied, partially approved)
- Submission and processing timestamps
- Encrypted claim notes

**Payment Plans**
- Bill reference and patient principal
- Total and paid amounts
- Installment amount and payment frequency
- Start and end dates
- Active status tracking

**Access Control**
- Provider and insurer authorization maps
- Patient access grants with expiration
- Payment record history

#### Status Constants

**Bill Status**
- `u1`: Pending
- `u2`: Submitted to Insurance
- `u3`: Partially Paid
- `u4`: Paid
- `u5`: Overdue

**Claim Status**
- `u1`: Pending
- `u2`: Approved
- `u3`: Denied
- `u4`: Partially Approved

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) - JavaScript runtime (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet) - For deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd MedBill
```

2. Install Clarinet (if not already installed):
```bash
curl -L https://releases.clarinet.build/install.sh | sh
```

3. Navigate to the contract directory:
```bash
cd MedBill_contract
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### For Contract Owners

**Authorize a Healthcare Provider**
```clarity
(contract-call? .MedBill authorize-provider 'ST1PROVIDER_ADDRESS 0x68656c6c6f)
```

**Authorize an Insurance Company**
```clarity
(contract-call? .MedBill authorize-insurer 'ST1INSURER_ADDRESS 0x696e737572657231)
```

**Revoke Provider Authorization**
```clarity
(contract-call? .MedBill revoke-provider 'ST1PROVIDER_ADDRESS)
```

### For Healthcare Providers

**Create a Medical Bill**
```clarity
(contract-call? .MedBill create-bill
    'ST1PATIENT_ADDRESS
    u500000  ;; amount in micro-STX
    0x64696167686f736973  ;; encrypted diagnosis hash
    u1000  ;; service date (block height)
)
```

### For Patients

**Submit an Insurance Claim**
```clarity
(contract-call? .MedBill submit-insurance-claim
    u1  ;; bill-id
    'ST1INSURANCE_ADDRESS
    u300000  ;; claim amount
    0x636c61696d6e6f746573  ;; encrypted claim notes
)
```

**Make a Direct Payment**
```clarity
(contract-call? .MedBill make-payment
    u1  ;; bill-id
    u100000  ;; payment amount
)
```

**Create a Payment Plan**
```clarity
(contract-call? .MedBill create-payment-plan
    u1  ;; bill-id
    u50000  ;; installment amount
    u144  ;; frequency (blocks, ~1 day)
    u4320  ;; duration (blocks, ~30 days)
)
```

**Pay an Installment**
```clarity
(contract-call? .MedBill pay-installment u1)
```

**Grant Access to Medical Records**
```clarity
(contract-call? .MedBill grant-access
    'ST1ACCESSOR_ADDRESS
    u10000  ;; expiration block height
)
```

**Revoke Access**
```clarity
(contract-call? .MedBill revoke-access 'ST1ACCESSOR_ADDRESS)
```

### For Insurance Companies

**Process an Insurance Claim**
```clarity
(contract-call? .MedBill process-claim
    u1  ;; claim-id
    u250000  ;; approved amount
    u2  ;; claim status (approved)
)
```

### Read-Only Functions

**Get Bill Information**
```clarity
(contract-call? .MedBill get-bill u1)
```

**Get Claim Information**
```clarity
(contract-call? .MedBill get-claim u1)
```

**Get Payment Plan Details**
```clarity
(contract-call? .MedBill get-payment-plan u1)
```

**Check Bill Balance**
```clarity
(contract-call? .MedBill get-bill-balance u1)
```

**Get Payment History**
```clarity
(contract-call? .MedBill get-payment-record u1 u0)
```

**Check Provider Authorization**
```clarity
(contract-call? .MedBill is-authorized-provider 'ST1PROVIDER_ADDRESS)
```

**Check Access Permissions**
```clarity
(contract-call? .MedBill has-access 'ST1PATIENT_ADDRESS 'ST1ACCESSOR_ADDRESS)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**authorize-provider**
- **Description**: Authorizes a healthcare provider to create bills
- **Access**: Contract owner only
- **Parameters**:
  - `provider`: principal - Provider's address
  - `name-hash`: (buff 32) - Encrypted provider name
- **Returns**: `(response bool uint)`

**revoke-provider**
- **Description**: Revokes a provider's authorization
- **Access**: Contract owner only
- **Parameters**: `provider`: principal
- **Returns**: `(response bool uint)`

**authorize-insurer**
- **Description**: Authorizes an insurance company
- **Access**: Contract owner only
- **Parameters**:
  - `insurer`: principal - Insurance company address
  - `name-hash`: (buff 32) - Encrypted insurer name
- **Returns**: `(response bool uint)`

**revoke-insurer**
- **Description**: Revokes an insurer's authorization
- **Access**: Contract owner only
- **Parameters**: `insurer`: principal
- **Returns**: `(response bool uint)`

#### Billing Functions

**create-bill**
- **Description**: Creates a new medical bill
- **Access**: Authorized providers only
- **Parameters**:
  - `patient`: principal - Patient's address
  - `amount`: uint - Bill amount
  - `diagnosis-hash`: (buff 32) - Encrypted diagnosis
  - `service-date`: uint - Date of service
- **Returns**: `(response uint uint)` - Returns bill-id on success

**make-payment**
- **Description**: Makes a direct payment on a bill
- **Access**: Bill's patient only
- **Parameters**:
  - `bill-id`: uint - Bill identifier
  - `amount`: uint - Payment amount
- **Returns**: `(response bool uint)`

#### Insurance Functions

**submit-insurance-claim**
- **Description**: Submits an insurance claim for a bill
- **Access**: Bill's patient only
- **Parameters**:
  - `bill-id`: uint - Bill identifier
  - `insurance-company`: principal - Insurer's address
  - `claim-amount`: uint - Claimed amount
  - `notes-hash`: (buff 32) - Encrypted claim notes
- **Returns**: `(response uint uint)` - Returns claim-id on success

**process-claim**
- **Description**: Processes an insurance claim
- **Access**: Claim's insurance company only
- **Parameters**:
  - `claim-id`: uint - Claim identifier
  - `approved-amount`: uint - Approved amount
  - `claim-status`: uint - Status code (1-4)
- **Returns**: `(response bool uint)`

#### Payment Plan Functions

**create-payment-plan**
- **Description**: Creates an installment payment plan
- **Access**: Bill's patient only
- **Parameters**:
  - `bill-id`: uint - Bill identifier
  - `installment-amount`: uint - Amount per installment
  - `frequency-days`: uint - Payment frequency in blocks
  - `duration-days`: uint - Plan duration in blocks
- **Returns**: `(response uint uint)` - Returns plan-id on success

**pay-installment**
- **Description**: Makes a payment plan installment payment
- **Access**: Plan's patient only
- **Parameters**: `plan-id`: uint - Plan identifier
- **Returns**: `(response bool uint)`

#### Access Control Functions

**grant-access**
- **Description**: Grants access to medical records
- **Access**: Patient (tx-sender)
- **Parameters**:
  - `accessor`: principal - Address to grant access to
  - `expires-at`: uint - Expiration block height
- **Returns**: `(response bool uint)`

**revoke-access**
- **Description**: Revokes previously granted access
- **Access**: Patient (tx-sender)
- **Parameters**: `accessor`: principal - Address to revoke
- **Returns**: `(response bool uint)`

### Read-Only Functions

**get-bill**
- **Parameters**: `bill-id`: uint
- **Returns**: `(response (optional {...}) uint)`

**get-claim**
- **Parameters**: `claim-id`: uint
- **Returns**: `(response (optional {...}) uint)`

**get-payment-plan**
- **Parameters**: `plan-id`: uint
- **Returns**: `(response (optional {...}) uint)`

**get-bill-balance**
- **Parameters**: `bill-id`: uint
- **Returns**: `(response uint uint)`

**get-payment-record**
- **Parameters**: `bill-id`: uint, `payment-index`: uint
- **Returns**: `(response (optional {...}) uint)`

**get-payment-count**
- **Parameters**: `bill-id`: uint
- **Returns**: `(response uint uint)`

**is-authorized-provider**
- **Parameters**: `provider`: principal
- **Returns**: `bool`

**is-authorized-insurer**
- **Parameters**: `insurer`: principal
- **Returns**: `bool`

**has-access**
- **Parameters**: `patient`: principal, `accessor`: principal
- **Returns**: `bool`

## Deployment Guide

### Local Deployment (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .MedBill authorize-provider tx-sender 0x70726f766964657231)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production settings

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify the contract on Stacks Explorer

### Post-Deployment Steps

1. Authorize initial healthcare providers:
```clarity
(contract-call? .MedBill authorize-provider 'ST1... 0x...)
```

2. Authorize insurance companies:
```clarity
(contract-call? .MedBill authorize-insurer 'ST1... 0x...)
```

3. Test core functionality with small transactions

4. Monitor contract interactions and gas usage

## Security Considerations

### HIPAA Compliance
- All sensitive medical information (diagnosis, claim notes, provider names) is stored as encrypted hashes
- Patient data is never stored in plaintext on-chain
- Implement off-chain encryption before submitting data to the contract
- Use strong encryption algorithms (AES-256 or equivalent) for data hashing

### Access Control
- Only authorized providers can create bills
- Only authorized insurers can process claims
- Patients have exclusive control over their bills and payment plans
- Access grants include expiration times to enforce time-limited permissions
- Contract owner should be a multi-signature wallet for production deployments

### Financial Security
- All payment amounts are validated against bill totals
- Payment plans cannot exceed remaining bill balances
- Insurance approvals cannot exceed claim amounts
- Payment history is immutably recorded for audit purposes

### Best Practices
1. **Off-chain encryption**: Encrypt all sensitive data before creating hashes for on-chain storage
2. **Key management**: Implement secure key management for data encryption/decryption
3. **Authorization review**: Regularly audit authorized providers and insurers
4. **Access monitoring**: Monitor access grants and revoke unnecessary permissions
5. **Testing**: Thoroughly test all functions before production deployment
6. **Gas optimization**: Monitor transaction costs and optimize for efficiency
7. **Upgrades**: Plan for potential contract upgrades using proxy patterns if needed

### Known Limitations
- Contract cannot be upgraded once deployed (consider proxy pattern for production)
- Block height is used for time tracking (approximately 10 minutes per block)
- No automatic payment plan enforcement (requires manual installment payments)
- No integration with external payment processors (STX transfers only)

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Requested resource not found |
| u102 | err-unauthorized | Caller lacks required permissions |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-amount | Invalid payment or bill amount |
| u105 | err-invalid-status | Invalid status transition |
| u106 | err-payment-plan-not-active | Payment plan is inactive |
| u107 | err-insufficient-payment | Payment amount too low |
| u108 | err-claim-already-processed | Claim has been processed |
| u109 | err-bill-already-paid | Bill is fully paid |

## Development

### Project Structure
```
MedBill/
├── MedBill_contract/
│   ├── contracts/
│   │   └── MedBill.clar          # Main contract
│   ├── settings/
│   │   ├── Devnet.toml           # Local development config
│   │   ├── Testnet.toml          # Testnet config
│   │   └── Mainnet.toml          # Production config
│   ├── Clarinet.toml             # Project configuration
│   └── package.json              # Node dependencies
└── README.md                      # Documentation
```

### Testing

Run the contract checker:
```bash
clarinet check
```

Run unit tests:
```bash
clarinet test
```

Interactive testing in console:
```bash
clarinet console
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## License

This project is provided as-is for healthcare billing applications. Ensure compliance with local healthcare regulations and data protection laws before deployment.

## Support and Contact

For issues, questions, or contributions, please open an issue in the repository or contact the development team.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contracts. Designed with healthcare privacy regulations and industry best practices in mind.
