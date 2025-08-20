# Small Batch & Artisan Production System

A comprehensive blockchain-based platform for managing artisan production, authentication, and direct-to-consumer sales using Clarity smart contracts on the Stacks blockchain.

## 🚀 Quick Start

### Prerequisites
- Node.js 18+
- Clarinet CLI
- Stacks wallet for blockchain interaction

### Installation
\`\`\`bash
# Clone the repository
git clone <repository-url>
cd artisan-production-system

# Install dependencies
npm install

# Start development server
npm run dev
\`\`\`

### Smart Contract Development
\`\`\`bash
# Test contracts
npm test

# Deploy to local testnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet
\`\`\`

## 🏗️ System Architecture

### Smart Contracts (`/contracts`)
- **`product-registry.clar`** - Limited edition product registration and authentication
- **`artisan-management.clar`** - Artisan profiles and traditional technique certification
- **`supply-chain.clar`** - Material provenance and production step tracking
- **`sales-communication.clar`** - Customer management and order processing
- **`cooperative-management.clar`** - Shared resource coordination and governance

### Frontend (`/app` & `/components`)
- **Next.js 14** with App Router and React 19
- **TypeScript** for type safety
- **Tailwind CSS** with shadcn/ui components
- **Radix UI** for accessible component primitives

## 🎯 Key Features

- 🏭 **Product Authentication** - Blockchain-verified limited edition numbering
- 👨‍🎨 **Artisan Certification** - Traditional technique documentation and verification
- 🔗 **Supply Chain Transparency** - End-to-end material provenance tracking
- 💬 **Direct Sales** - Customer-artisan communication and order management
- 🤝 **Cooperative Management** - Shared resources and democratic governance

## 📖 Usage Examples

### Register as Artisan
```clarity
(contract-call? .artisan-management register-artisan 
  "Master Woodworker" 
  (list "woodworking" "carving" "finishing"))
