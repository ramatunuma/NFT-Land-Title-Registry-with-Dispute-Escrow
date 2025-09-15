# 🏡 NFT Land Title Registry with Dispute Escrow

A secure blockchain-based land title registry system built on Stacks that tokenizes property ownership as NFTs and includes a built-in dispute resolution mechanism with escrow functionality.

## ✨ Features

- 📋 **Property Registration**: Register land titles as NFTs with property details
- 🔄 **Secure Transfers**: Transfer ownership with blockchain verification
- ⚖️ **Dispute Resolution**: Built-in arbitration system for ownership conflicts
- 💰 **Escrow Protection**: Automatic fund holding during disputes
- ⏰ **Timeout Mechanism**: Automatic resolution if arbitrators don't respond
- 🔒 **Immutable Records**: Permanent property history on blockchain

## 🚀 Quick Start

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation
```bash
git clone <repository-url>
cd NFT-Land-Title-Registry-with-Dispute-Escrow
clarinet console
```

## 📖 Usage

### Register a New Property Title
```clarity
(contract-call? .NFT-Land-Title-Registry register-title "123 Main St, City, State" u5000)
```

### Transfer Title Ownership
```clarity
(contract-call? .NFT-Land-Title-Registry transfer-title u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Create a Dispute
```clarity
(contract-call? .NFT-Land-Title-Registry create-dispute u1 'ST1ARBITRATOR123...)
```

### Resolve Dispute (Arbitrator Only)
```clarity
(contract-call? .NFT-Land-Title-Registry resolve-dispute u1 'ST1WINNER123...)
```

### Claim Timeout (Defendant Only)
```clarity
(contract-call? .NFT-Land-Title-Registry claim-timeout u1)
```

## 📊 Contract Functions

### Read-Only Functions
- `get-title-info(title-id)` - Get property details
- `get-title-owner(title-id)` - Get current owner
- `get-dispute-info(dispute-id)` - Get dispute details
- `is-dispute-expired(dispute-id)` - Check if dispute timed out

### Public Functions
- `register-title(address, size)` - Register new property
- `transfer-title(title-id, new-owner)` - Transfer ownership
- `create-dispute(title-id, arbitrator)` - Start dispute process
- `resolve-dispute(dispute-id, winner)` - Arbitrator resolves dispute
- `claim-timeout(dispute-id)` - Claim after timeout
- `update-arbitrator(dispute-id, new-arbitrator)` - Change arbitrator

## 💡 How It Works

1. **Registration**: Property owners register their land as NFTs with detailed information
2. **Transfers**: Owners can securely transfer titles to new owners
3. **Disputes**: Anyone can challenge ownership by depositing 1 STX in escrow
4. **Arbitration**: Designated arbitrators review evidence and decide winners
5. **Resolution**: Winners receive the property and/or escrow funds
6. **Timeouts**: If arbitrators don't respond within 144 blocks (~24 hours), defendants can claim escrow

## 🔐 Security Features

- Only current owners can transfer titles
- Escrow funds protect against frivolous disputes
- Timeout mechanism prevents indefinite disputes
- All actions are recorded immutably on blockchain

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 📄 License

MIT License - see LICENSE file for details

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

---

Built with ❤️ on Stacks blockchain
