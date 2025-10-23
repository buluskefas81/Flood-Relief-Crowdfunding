# 🌊 Flood Relief Crowdfunding Smart Contract

A decentralized crowdfunding platform built on Stacks blockchain specifically designed for flood relief and emergency disaster response campaigns. This smart contract enables transparent, secure, and efficient fundraising for communities affected by flooding and other natural disasters.

## 🎯 Features

### 💡 Core Functionality
- **Campaign Creation**: Launch targeted fundraising campaigns with customizable goals and deadlines
- **Secure Donations**: STX-based donations with full transparency and traceability  
- **Emergency Mode**: Fast-track emergency campaigns for urgent disaster response
- **Automatic Refunds**: Built-in refund system for unsuccessful campaigns
- **Platform Fees**: Configurable fee structure to sustain platform operations

### 🔒 Security Features
- **Access Controls**: Role-based permissions for organizers, beneficiaries, and platform admin
- **Emergency Withdrawals**: Admin override capabilities for critical situations
- **Donation Tracking**: Complete audit trail of all contributions
- **Campaign Validation**: Built-in checks to prevent fraud and ensure campaign integrity

### 📊 Analytics & Transparency  
- **Real-time Progress**: Live campaign progress tracking with percentage completion
- **Donor Statistics**: Individual donor profiles with total contribution history
- **Campaign Analytics**: Detailed metrics for each fundraising campaign

## 🚀 Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/stacks/clarinet) installed
- [Stacks CLI](https://docs.stacks.co/stacks-cli) for deployment
- STX tokens for testing and deployment

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd Flood-Relief-Crowdfunding
   ```

2. **Verify contract compilation**
   ```bash
   clarinet check
   ```

3. **Run tests**
   ```bash
   npm install
   npm test
   ```

## 📖 Usage Guide

### 🏗️ Creating a Campaign

```clarity
(contract-call? .flood-relief-crowdfunding create-campaign
  "Emergency Flood Relief - Community XYZ"    ;; title (max 64 chars)
  "Urgent funds needed for flood victims"      ;; description (max 256 chars)
  u1000000                                     ;; target amount in microSTX
  u2016                                        ;; duration in blocks (~2 weeks)
  true                                         ;; emergency campaign flag
  'SP1ABC123...                               ;; beneficiary principal
)
```

### 💰 Making a Donation

```clarity
(contract-call? .flood-relief-crowdfunding donate
  u1        ;; campaign ID
  u50000    ;; donation amount in microSTX
)
```

### 🏦 Withdrawing Funds

```clarity
;; Available to campaign organizer or beneficiary
(contract-call? .flood-relief-crowdfunding withdraw-funds
  u1        ;; campaign ID
)
```

### 🔄 Requesting Refunds

```clarity
;; Available if campaign fails to meet target after deadline
(contract-call? .flood-relief-crowdfunding refund-donation
  u1        ;; campaign ID
)
```

## 🔍 Read-Only Functions

### Campaign Information
```clarity
;; Get campaign details
(contract-call? .flood-relief-crowdfunding get-campaign u1)

;; Check campaign progress
(contract-call? .flood-relief-crowdfunding get-campaign-progress u1)

;; Verify if campaign has ended
(contract-call? .flood-relief-crowdfunding is-campaign-ended u1)
```

### Donation Tracking
```clarity
;; Check individual donation
(contract-call? .flood-relief-crowdfunding get-donation u1 'SP1ABC123...)

;; View donor statistics
(contract-call? .flood-relief-crowdfunding get-donor-stats 'SP1ABC123...)
```

### Platform Information
```clarity
;; Get total number of campaigns
(contract-call? .flood-relief-crowdfunding get-campaign-count)

;; Check current platform fee rate
(contract-call? .flood-relief-crowdfunding get-platform-fee-rate)

;; Verify emergency mode status
(contract-call? .flood-relief-crowdfunding is-emergency-mode)
```

## ⚙️ Administrative Functions

### Platform Management (Owner Only)
```clarity
;; Enable/disable emergency mode
(contract-call? .flood-relief-crowdfunding set-emergency-mode true)

;; Update platform fee (basis points, max 10%)
(contract-call? .flood-relief-crowdfunding update-platform-fee u300)

;; Emergency withdrawal (emergency mode only)
(contract-call? .flood-relief-crowdfunding emergency-withdraw u1)
```

## 💼 Contract Architecture

### Data Structures

**Campaigns Map**
- `organizer`: Campaign creator's principal
- `title`: Campaign name (64 chars max)
- `description`: Campaign details (256 chars max)  
- `target-amount`: Funding goal in microSTX
- `raised-amount`: Current funds raised
- `end-block`: Campaign deadline block height
- `is-active`: Campaign status flag
- `is-emergency`: Emergency campaign flag
- `beneficiary`: Fund recipient's principal

**Donations Map**
- `amount`: Total donated by individual donor
- `block-donated`: Last donation block height

**Donor Totals Map**
- `total-donated`: Lifetime donation amount
- `campaigns-supported`: Number of campaigns supported

## 🛡️ Security Considerations

### Access Control
- **Campaign Management**: Only organizers can close their campaigns
- **Fund Withdrawal**: Limited to organizers and beneficiaries
- **Platform Settings**: Restricted to contract owner
- **Emergency Functions**: Admin-only access with emergency mode requirement

### Financial Safety
- **Platform Fees**: Capped at 10% maximum (1000 basis points)
- **Refund Protection**: Automatic refunds for failed campaigns
- **Emergency Protocols**: Admin override for disaster situations
- **Validation Checks**: Comprehensive input validation and error handling

## 📈 Error Codes

| Code | Description |
|------|-------------|
| `u1001` | Not authorized for this action |
| `u1002` | Campaign not found |
| `u1003` | Campaign has ended |
| `u1004` | Invalid amount specified |
| `u1005` | Insufficient funds available |
| `u1006` | Withdrawal operation failed |
| `u1007` | Emergency mode required |
| `u1008` | Campaign still active |
| `u1009` | Funding goal already reached |
| `u1010` | Refund operation failed |

## 🌟 Contributing

We welcome contributions to improve the Flood Relief Crowdfunding platform! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🆘 Support

For support and questions:
- Create an issue on GitHub
- Join our Discord community
- Check the [Stacks Documentation](https://docs.stacks.co/)

## 🌍 Making a Difference

Every contribution helps communities recover from natural disasters. Together, we're building a more resilient and connected world through blockchain technology.

---

**Built with ❤️ for disaster relief and community support**

# Flood Relief Crowdfunding

