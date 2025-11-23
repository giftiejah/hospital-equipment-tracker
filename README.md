# Hospital Equipment Tracker

A decentralized tracking system for hospital equipment and inventory built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Hospital Equipment Tracker system provides a transparent and immutable solution for managing medical equipment throughout its lifecycle. By leveraging blockchain technology, hospitals can maintain accurate records of equipment registration, usage patterns, maintenance schedules, and allocation history.

## Features

### Asset Registry
- Register medical equipment with unique identifiers
- Store equipment metadata (type, model, manufacturer, purchase date)
- Track equipment ownership and current location
- Maintain comprehensive equipment profiles

### Usage Log
- Record equipment usage events
- Track maintenance schedules and service history
- Monitor allocation and transfer history
- Generate usage statistics and reports

## Smart Contracts

### 1. asset-registry.clar
Registers medical equipment and assigns unique IDs. This contract handles:
- Equipment registration with unique asset IDs
- Metadata storage (equipment type, model, serial number)
- Ownership tracking
- Location management

### 2. usage-log.clar
Tracks usage, maintenance schedules, and allocation history. This contract manages:
- Usage event logging
- Maintenance schedule tracking
- Allocation history
- Service record management

## Benefits

- **Transparency**: All equipment records are immutable and auditable
- **Accountability**: Track equipment usage and responsibility
- **Efficiency**: Streamline equipment management processes
- **Compliance**: Maintain regulatory compliance with detailed records
- **Cost Savings**: Optimize equipment utilization and maintenance

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet

## Getting Started

### Prerequisites
- Clarinet installed ([Installation Guide](https://docs.hiro.so/clarinet/installation))
- Node.js (for running tests)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/giftiejah/hospital-equipment-tracker.git
cd hospital-equipment-tracker
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

## Usage

### Registering Equipment
Equipment can be registered through the asset-registry contract by providing:
- Equipment type
- Model information
- Serial number
- Purchase date
- Initial location

### Logging Usage
Usage events are recorded through the usage-log contract including:
- Asset ID
- Usage timestamp
- User/Department
- Purpose
- Duration

### Maintenance Tracking
Maintenance activities are logged with:
- Asset ID
- Maintenance type
- Service date
- Technician information
- Notes

## Contract Architecture

The system uses two independent contracts:
- **asset-registry**: Core equipment registration and tracking
- **usage-log**: Historical usage and maintenance records

Both contracts operate independently without cross-contract calls, ensuring simplicity and reliability.

## Security Considerations

- Only authorized personnel can register equipment
- Usage logs are immutable once recorded
- Equipment transfers require proper authorization
- All actions are permanently recorded on the blockchain

## Future Enhancements

- Integration with hospital management systems
- Real-time equipment availability tracking
- Automated maintenance scheduling
- Analytics dashboard for equipment utilization
- Mobile application for field updates

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is open source and available under the MIT License.

## Support

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarinet and the Stacks blockchain platform.
