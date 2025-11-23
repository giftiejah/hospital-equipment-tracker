# Hospital Equipment Smart Contracts

## Overview
This PR introduces two comprehensive smart contracts for tracking hospital equipment, usage patterns, and maintenance schedules on the Stacks blockchain.

## Changes

### New Contracts

#### asset-registry.clar (292 lines)
Complete equipment registration and tracking system featuring:
- Equipment registration with unique asset IDs and serial number validation
- Comprehensive metadata storage (type, model, manufacturer, purchase info)
- Location tracking with full history
- Ownership transfer capabilities with audit trail
- Status management for equipment lifecycle
- Authorization system for controlled access
- Secure serial number indexing for quick lookups

**Key Functions:**
- `register-asset` - Register new medical equipment
- `update-location` - Track equipment movement
- `transfer-ownership` - Transfer equipment between departments/users
- `update-status` - Manage equipment lifecycle status
- `authorize-user` / `revoke-authorization` - Access control

#### usage-log.clar (450 lines)
Comprehensive usage and maintenance tracking system featuring:
- Detailed usage event logging with timestamps and departments
- Maintenance scheduling and completion tracking
- Equipment allocation history
- Usage statistics and summaries per asset
- Cost tracking for maintenance activities
- Multi-sequence logging for historical analysis

**Key Functions:**
- `log-usage` - Record equipment usage events
- `schedule-maintenance` - Schedule maintenance activities
- `complete-maintenance` - Mark maintenance as completed with costs
- `create-allocation` - Allocate equipment to departments
- `close-allocation` - Close equipment allocations

## Technical Details

### Data Structures
- Maps for assets, usage logs, maintenance logs, and allocations
- Sequential history tracking with unique identifiers
- Usage summaries for quick analytics
- Authorization lists for access control

### Security Features
- Contract owner authorization model
- User-level permission system
- Input validation on all public functions
- Immutable audit trails

### Error Handling
- Comprehensive error codes (100-104 for asset-registry, 200-204 for usage-log)
- Clear error messages for authorization, validation, and not-found scenarios

## Testing
Both contracts pass `clarinet check` with proper syntax validation. Ready for comprehensive unit testing.

## Contract Statistics
- **asset-registry**: 292 lines, 9 public functions, 8 maps
- **usage-log**: 450 lines, 9 public functions, 10 maps
- **Total**: 742 lines of production Clarity code

## Benefits
- Immutable equipment records
- Complete audit trail for compliance
- Transparent usage tracking
- Efficient maintenance scheduling
- Department-level accountability
