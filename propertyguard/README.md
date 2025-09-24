# PropertyGuard Escrow Ìø†

A specialized real estate escrow system built with Clarity smart contracts that manages property transactions with milestone-based payments, multi-party approvals, and secure fund management. Perfect for real estate agencies, title companies, and property transaction platforms.

## Overview

PropertyGuard Escrow implements a comprehensive real estate transaction management system that handles the entire property purchase process from earnest money deposit to closing. The system ensures secure fund handling, milestone verification, and automated disbursement upon transaction completion.

## Features

- **ÌøòÔ∏è Property Registration**: Comprehensive property detail management
- **Ì≤∞ Escrow Fund Management**: Secure STX deposit and withdrawal system
- **Ì≥ã Milestone Tracking**: Inspection, appraisal, and loan approval stages
- **‚úçÔ∏è Digital Signatures**: Buyer and seller closing document signing
- **‚öñÔ∏è Multi-Party Approval**: Agent, buyer, and seller coordination
- **‚è∞ Deadline Management**: Time-based transaction controls
- **Ì≤∏ Automated Distribution**: Commission and fee calculations

## Smart Contract Architecture

### Core Components

1. **Property Registry**: Store and manage property details
2. **Transaction Management**: Handle real estate purchase workflows
3. **Escrow System**: Secure fund deposits and distributions
4. **Milestone Approvals**: Inspection, appraisal, loan verification
5. **Closing Process**: Digital signatures and final fund distribution

### Transaction States

- `STATE-CREATED (1)`: Initial transaction setup
- `STATE-DEPOSIT-MADE (2)`: Earnest money deposited
- `STATE-INSPECTION-APPROVED (3)`: Property inspection completed
- `STATE-APPRAISAL-APPROVED (4)`: Property appraisal verified
- `STATE-LOAN-APPROVED (5)`: Buyer financing confirmed
- `STATE-READY-TO-CLOSE (6)`: All parties signed, ready for closing
- `STATE-CLOSED (7)`: Transaction completed successfully
- `STATE-CANCELLED (8)`: Transaction cancelled

## Getting Started

### Prerequisites

- Clarinet for local development and testing
- Understanding of Clarity smart contract language
- Knowledge of real estate transaction processes

### Installation

1. Clone the repository:
```bash
git clone https://github.com/your-org/propertyguard-escrow
cd propertyguard-escrow
```

2. Initialize Clarinet project:
```bash
clarinet new propertyguard-escrow
cd propertyguard-escrow
```

3. Add the contract to your `Clarinet.toml`:
```toml
[contracts.property-escrow]
path = "contracts/property-escrow.clar"
```

### Deployment

1. Test the contract:
```bash
clarinet test
```

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

## Usage Guide

### 1. Deposit Escrow Funds

All parties deposit funds for transactions:

```clarity
;; Deposit funds for escrow (buyer deposits earnest money + purchase price)
(contract-call? .property-escrow deposit-funds u500000) ;; 500,000 microSTX
```

### 2. Register Property

Agents register property details:

```clarity
(contract-call? .property-escrow register-property 
  "PROP-123-ABC"                           ;; property ID
  "123 Main St, Anytown, NY 12345"        ;; address
  u2500                                    ;; square feet
  u4                                       ;; bedrooms
  u3                                       ;; bathrooms
  u2015                                    ;; year built
  u450000)                                 ;; listed price
```

### 3. Create Transaction

Buyer initiates property purchase:

```clarity
(contract-call? .property-escrow create-transaction 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; seller
  'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE  ;; agent
  "PROP-123-ABC"                              ;; property ID
  u450000                                     ;; purchase price
  u10000                                      ;; earnest deposit
  u45)                                        ;; closing period (days)
```

### 4. Complete Milestones

Navigate through transaction milestones:

```clarity
;; Approve property inspection
(contract-call? .property-escrow approve-inspection u1)

;; Approve property appraisal
(contract-call? .property-escrow approve-appraisal u1 u455000)

;; Confirm loan approval
(contract-call? .property-escrow approve-loan u1)
```

### 5. Sign and Close

Complete the transaction:

```clarity
;; Both buyer and seller sign closing documents
(contract-call? .property-escrow sign-closing u1)

;; Agent executes closing
(contract-call? .property-escrow close-transaction u1)
```

### 6. Monitor Status

Track transaction progress:

```clarity
;; Get transaction details
(contract-call? .property-escrow get-transaction u1)

;; Check property information
(contract-call? .property-escrow get-property "PROP-123-ABC")
```

## Configuration

### System Parameters

- **Minimum Deposit**: `100,000` microSTX
- **Platform Fee**: `1%` (100 basis points)
- **Agent Commission**: `6%` of purchase price
- **Inspection Period**: `14 days` (2,016 blocks)
- **Closing Period**: `30 days` (4,320 blocks)

### Fee Structure

```clarity
;; Update platform fee (max 5%)
(contract-call? .property-escrow set-platform-fee u200) ;; 2%
```

## Transaction Workflow

### Complete Process Flow
1. **Property Registration** ‚Üí Agent registers property details
2. **Fund Deposit** ‚Üí Buyer deposits earnest money and purchase funds
3. **Create Transaction** ‚Üí Buyer initiates purchase with terms
4. **Inspection Period** ‚Üí Property inspection and approval
5. **Appraisal Process** ‚Üí Professional property valuation
6. **Loan Approval** ‚Üí Buyer secures financing
7. **Document Signing** ‚Üí Both parties sign closing documents
8. **Transaction Closing** ‚Üí Agent executes final fund distribution

### Fund Distribution at Closing
- **Seller**: Purchase price minus platform fee and commission
- **Agent**: 6% commission of purchase price
- **Platform**: 1% platform fee
- **Buyer**: Receives property ownership rights

## Security Features

### Input Validation
- Principal address verification
- Property ID format validation
- Amount and date range checking
- Transaction state verification

### Access Controls
- Role-based permissions (buyer, seller, agent)
- State-based action restrictions
- Timeline enforcement
- Multi-party approval requirements

### Fund Protection
- Escrow isolation
- Milestone-based releases
- Cancellation refunds
- Commission automation

## Error Handling

Comprehensive error management:

- `u100`: Unauthorized access
- `u101`: Transaction/property not found
- `u102`: Invalid state for operation
- `u103`: Insufficient escrow funds
- `u104`: Invalid input parameters
- `u105`: Already approved milestone
- `u106`: Approval requirements not met
- `u107`: Transaction deadline passed

## Real Estate Use Cases

### Residential Sales
- Single-family home purchases
- Condominium transactions
- Multi-family property sales

### Commercial Real Estate
- Office building acquisitions
- Retail space purchases
- Industrial property transactions

### Investment Properties
- Rental property acquisitions
- Fix-and-flip transactions
- Portfolio acquisitions

## Testing

### Unit Tests

```clarity
;; Test property registration
(define-test test-register-property
  (let ((result (contract-call? .property-escrow register-property 
                  "TEST-001"
                  "123 Test St, Test City, TS 12345"
                  u2000 u3 u2 u2010 u300000)))
    (unwrap! result false)))

;; Test transaction creation
(define-test test-create-transaction
  (begin
    (unwrap! (contract-call? .property-escrow deposit-funds u400000) false)
    (let ((tx-id (unwrap! (contract-call? .property-escrow create-transaction 
                            'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
                            'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
                            "TEST-001" u300000 u15000 u30) false)))
      (is-eq tx-id u1))))
```

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Roadmap

- [ ] Integration with MLS (Multiple Listing Service)
- [ ] Automated property valuation models
- [ ] Insurance and warranty management
- [ ] Mobile app for all parties
- [ ] Integration with traditional banking systems
- [ ] Smart home device integration for inspections

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Real estate industry best practices
- Title company operational procedures
- Clarity language documentation
- Property transaction legal frameworks

## Support

For questions and support:

- Create an issue in this repository
- Join our community Discord
- Check the documentation wiki

---

**Built with Ìø† for secure real estate transactions**
