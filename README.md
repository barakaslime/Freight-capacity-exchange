# Freight Capacity Exchange

A blockchain-based logistics marketplace that matches shippers with available truck capacity for freight transportation, featuring real-time tracking, route optimization, payment processing, and capacity management.

## Overview

This platform provides a decentralized solution for freight logistics, connecting shippers who need to transport goods with carriers who have available truck capacity. Built on the Stacks blockchain using Clarity smart contracts, it ensures transparent matching, verifiable delivery tracking, and automated payment processing.

## Features

### 1. Shipment Management
- Create shipment requests with origin, destination, weight, and cargo details
- Track shipment status throughout the delivery lifecycle
- Support for various cargo types and special requirements
- Priority-based shipment handling

### 2. Carrier Capacity Management
- Register available truck capacity with vehicle details
- Specify capacity availability windows
- Track capacity utilization
- Update capacity status in real-time

### 3. Intelligent Matching
- Match shipments with suitable carriers based on route and capacity
- Consider vehicle type, capacity, and availability
- Optimize for cost and delivery time
- Support for partial loads and consolidation

### 4. Real-Time Tracking
- Track shipment location and status updates
- Monitor delivery progress with timestamps
- Verify pickup and delivery events
- Maintain complete audit trail

### 5. Payment Processing
- Record payment transactions for completed deliveries
- Support for milestone-based payments
- Track carrier earnings and shipper expenses
- Automated payment reconciliation

### 6. Route Optimization
- Calculate optimal routes for deliveries
- Track estimated vs. actual delivery times
- Monitor fuel efficiency and costs
- Historical route analysis

## Smart Contract: freight-matcher

The `freight-matcher` contract manages all core functionality through the following capabilities:

- **Shipment Creation**: Register freight transportation requests
- **Capacity Registration**: List available truck capacity
- **Matching Algorithm**: Connect shipments with carriers
- **Delivery Tracking**: Monitor shipment progress
- **Payment Management**: Process delivery payments
- **Access Control**: Role-based permissions for shippers and carriers

## Technical Architecture

### Contract Structure
- Data maps for shipments, capacity, matches, and payments
- Counter variables for generating unique identifiers
- Error codes for comprehensive error handling
- Public functions for state-changing operations
- Read-only functions for queries

### Data Models
- **Shipment**: shipment-id, shipper, origin, destination, weight, cargo-type, status, created-date
- **Capacity**: capacity-id, carrier, vehicle-type, max-weight, available-from, available-until, route, status
- **Match**: match-id, shipment-id, capacity-id, agreed-price, pickup-time, delivery-time, status
- **Tracking**: event-id, match-id, location, event-type, timestamp
- **Payment**: payment-id, match-id, amount, payment-date, status

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Smart contract development tool
- Node.js and npm (for testing)
- Git

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Freight-capacity-exchange
```

2. Install dependencies:
```bash
npm install
```

### Development

1. Check contract syntax:
```bash
clarinet check
```

2. Run tests:
```bash
clarinet test
```

3. Open Clarinet console:
```bash
clarinet console
```

## Usage Examples

### Creating a Shipment
```clarity
(contract-call? .freight-matcher create-shipment
  "Chicago, IL"
  "Dallas, TX"
  u15000
  "Electronics"
  u1)
```

### Registering Capacity
```clarity
(contract-call? .freight-matcher register-capacity
  "Dry Van"
  u25000
  u1704067200
  u1706745600
  "I-35 Corridor")
```

### Creating a Match
```clarity
(contract-call? .freight-matcher create-match
  u1
  u1
  u2500)
```

### Recording Tracking Event
```clarity
(contract-call? .freight-matcher record-tracking
  u1
  "Memphis, TN"
  "In Transit")
```

## Security Considerations

- Only shippers can create shipments
- Only carriers can register capacity
- Matches require both parties' consent
- All delivery events are timestamped
- Payment processing is tracked immutably
- Complete transparency in pricing

## Testing

The project includes comprehensive test suites covering:
- Shipment creation and validation
- Capacity registration
- Matching algorithms
- Tracking event recording
- Payment processing
- Authorization and access control
- Error handling and edge cases

Run tests with:
```bash
npm test
```

## Deployment

### Testnet Deployment
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the MIT License.

## Support

For questions or issues:
- Open an issue on GitHub
- Contact the development team
- Review documentation at [Clarity Documentation](https://docs.stacks.co/clarity)

## Acknowledgments

- Built with Clarity smart contract language
- Powered by Stacks blockchain
- Developed with Clarinet framework

---

**Important**: This system handles commercial freight logistics. Ensure compliance with DOT regulations and transportation laws in your jurisdiction.
