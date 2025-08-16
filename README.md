# 🎓 Learning Hub NFT Badge System

> 🚀 **Master Web3 concepts while earning unique NFT badges for your achievements!**

## 📖 Overview

The Learning Hub NFT Badge System is a gamified educational platform that teaches NFT-based milestone tracking through hands-on experience. Users progress through structured learning paths, complete milestones, and earn unique NFT badges that represent their achievements.

## ✨ Key Features

- 🏆 **NFT Badge Rewards**: Earn unique NFT badges for completing learning milestones
- 📊 **Progress Tracking**: Monitor your learning journey with detailed statistics
- 🎯 **Milestone System**: Complete specific goals to unlock badges
- 🏅 **Multiple Badge Types**: Three difficulty levels with different requirements
- 📈 **Leaderboard**: Compare scores and track learning streaks
- 🔄 **Transferable Badges**: NFT badges can be transferred between users

## 🎮 Available Badge Types

### 🟢 Web3 Fundamentals (Beginner)
**5 Milestones Required**
- Blockchain Basics (10 pts)
- Cryptocurrency 101 (15 pts)
- Smart Contracts (20 pts)
- DeFi Concepts (25 pts)
- Web3 Security (30 pts)

### 🟡 NFT Creator (Intermediate)
**7 Milestones Required**
- NFT Standards (15 pts)
- Metadata Design (20 pts)
- Smart Contract Development (30 pts)
- Marketplace Integration (25 pts)
- Royalty Systems (35 pts)
- Collection Management (40 pts)
- Advanced Features (50 pts)

### 🔴 DApp Developer (Advanced)
**8 Milestones Required**
- Frontend Integration (25 pts)
- Wallet Connection (30 pts)
- Transaction Handling (35 pts)
- State Management (40 pts)
- Testing Framework (45 pts)
- Gas Optimization (50 pts)
- Security Auditing (55 pts)
- Production Deployment (60 pts)

## 🛠️ Usage Instructions

### For Learners

#### 📚 Complete a Milestone
```clarity
(contract-call? .nft-token-based-apps complete-milestone u1 u0)
```

#### 📊 Check Your Progress
```clarity
(contract-call? .nft-token-based-apps get-badge-progress tx-sender u1)
```

#### 🏆 View Your Stats
```clarity
(contract-call? .nft-token-based-apps get-user-stats tx-sender)
```

#### 🔍 Check Badge Ownership
```clarity
(contract-call? .nft-token-based-apps get-owner-of-badge u1)
```

### For Administrators

#### 🎯 Create New Badge Type
```clarity
(contract-call? .nft-token-based-apps create-badge-type "Advanced DeFi" "Master complex DeFi protocols" u6 "Expert")
```

#### 📝 Add Milestone Definition
```clarity
(contract-call? .nft-token-based-apps add-milestone-definition u1 u0 "Milestone Name" "Description" u20 true)
```

#### 🔧 Toggle Badge Type Status
```clarity
(contract-call? .nft-token-based-apps toggle-badge-type u1)
```

## 🏗️ Smart Contract Architecture

### 📦 Core Components

- **NFT Badge System**: Unique tokens representing achievements
- **Milestone Tracking**: Progress monitoring for each learning path
- **Badge Metadata**: Detailed information about earned badges
- **User Statistics**: Global stats including streaks and scores
- **Administrative Controls**: Owner-only functions for system management

### 🗂️ Data Structures

- `badge-types`: Available badge categories and requirements
- `user-milestones`: Individual progress tracking
- `badge-metadata`: NFT badge information
- `milestone-definitions`: Detailed milestone specifications
- `user-global-stats`: Overall user statistics

## 🚀 Getting Started

### Prerequisites
- ✅ Clarinet CLI installed
- ✅ Stacks wallet configured
- ✅ Basic understanding of Clarity smart contracts

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd nft-token-based-apps
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Deploy locally**
   ```bash
   clarinet integrate
   ```

4. **Run tests**
   ```bash
   npm test
   ```

## 🧪 Testing

The project uses Vitest for testing with Clarinet SDK integration:

- **Run all tests**: `npm test`
- **Watch mode**: `npm run test:watch`
- **Coverage report**: `npm run test:report`

## 📋 Contract Functions

### 🔍 Read-Only Functions
- `get-badge-type(uint)` - Get badge type information
- `get-user-progress(principal, uint)` - Get user's milestone progress
- `get-badge-metadata(uint)` - Get NFT badge details
- `get-user-stats(principal)` - Get user's global statistics
- `get-badge-progress(principal, uint)` - Get detailed progress for a badge

### ✍️ Public Functions
- `complete-milestone(uint, uint)` - Complete a learning milestone
- `transfer(uint, principal, principal)` - Transfer badge ownership
- `create-badge-type(...)` - Create new badge category (owner only)
- `add-milestone-definition(...)` - Add milestone to badge type (owner only)

## 🎯 Learning Objectives

By using this system, learners will understand:

- 📚 **NFT Fundamentals**: How NFTs work as digital certificates
- 🔗 **Milestone Tracking**: Progress monitoring in decentralized systems
- 💎 **Token Standards**: Implementation of NFT standards
- 📊 **Data Management**: Storing and retrieving progress data on-chain
- 🛡️ **Access Control**: Owner permissions and user authorization
- 🎮 **Gamification**: Using tokens to incentivize learning

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Add tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## 📄 License

MIT License - see LICENSE file for details

---

*Built with ❤️ using Stacks blockchain and Clarity smart contracts*
