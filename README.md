# 🏠 Renting Agreement Smart Contract

A Clarity smart contract for managing property rentals with time-bound access and deposit handling on the Stacks blockchain.

## 🌟 Features

- 🏡 **Property Management**: Create and manage rental properties
- ⏰ **Time-bound Rentals**: Automatic expiration based on block height
- 💰 **Deposit System**: Secure deposit handling with damage deductions
- 🔄 **Rental Extensions**: Extend active rentals with additional payment
- 🚨 **Emergency Eviction**: Property owners can terminate rentals early
- 📊 **Real-time Status**: Check rental status and time remaining

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity and Stacks blockchain

### Installation

1. Clone this repository
2. Navigate to the project directory
3. Run Clarinet commands to interact with the contract

## 📋 Contract Functions

### 🏗️ Public Functions

#### `create-property`
Create a new rental property
```clarity
(create-property rent-price deposit-amount description)
```

#### `rent-property`
Rent an available property for a specified duration
```clarity
(rent-property property-id duration-blocks)
```

#### `end-rental`
End a rental agreement (property owner only)
```clarity
(end-rental rental-id damage-deduction)
```

#### `extend-rental`
Extend an active rental period (tenant only)
```clarity
(extend-rental rental-id additional-blocks)
```

#### `emergency-evict`
Emergency eviction by property owner
```clarity
(emergency-evict rental-id)
```

### 🔍 Read-only Functions

#### `get-property`
Get property details by ID
```clarity
(get-property property-id)
```

#### `get-rental`
Get rental agreement details by ID
```clarity
(get-rental rental-id)
```

#### `is-rental-expired`
Check if a rental has expired
```clarity
(is-rental-expired rental-id)
```

#### `get-rental-time-remaining`
Get remaining blocks for active rental
```clarity
(get-rental-time-remaining rental-id)
```

## 💡 Usage Examples

### Creating a Property
```bash
clarinet console
```
```clarity
(contract-call? .renting-agreement create-property u1000 u500 "Beautiful 2BR apartment")
```

### Renting a Property
```clarity
(contract-call? .renting-agreement rent-property u1 u1440)
```

### Checking Rental Status
```clarity
(contract-call? .renting-agreement get-rental u1)
(contract-call? .renting-agreement is-rental-expired u1)
```

## 🔒 Security Features

- ✅ Owner authorization checks
- ✅ Tenant verification
- ✅ Deposit protection
- ✅ Time-bound access control
- ✅ Transfer validation

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 📈 Contract Economics

- **Rent Payment**: Paid upfront for the rental period
- **Security Deposit**: Held in contract, returned minus damages
- **Extensions**: Calculated based on additional time requested
- **Automatic Refunds**: Deposits returned when rental ends properly

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📄 License

This project is open source and available under the MIT License.

---

Built with ❤️ using Clarity and Stacks blockchain technology
```

**Git Commit Message:**
```
feat: implement MVP renting agreement smart contract with time-bound access and deposits
```

**GitHub Pull Request Title:**
```
🏠 Add Renting Agreement Smart Contract MVP
```

**GitHub Pull Request Description:**
```
## Summary
Added a complete MVP implementation of a renting agreement smart contract that demonstrates time-bound access control and deposit management.

## Features Added
- Property creation and management system
- Time-bound rental agreements using block height
- Secure deposit handling with damage deduction support
- Rental extension functionality for active tenants
- Emergency eviction capabilities for property owners
- Comprehensive read-only functions for status checking

## Technical Details
- 150+ lines of clean Clarity code
- Proper error handling with descriptive error codes
- STX transfer integration for payments and deposits
- Block-height based time management
- Role-based access control (owners vs tenants)

## Testing
- All functions are syntactically valid
- Logical flow tested for core rental lifecycle
- Error conditions properly handled

This MVP provides a solid foundation for a decentralized rental platform on Stacks blockchain.

