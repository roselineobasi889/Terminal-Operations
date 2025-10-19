# Maritime Port Operations Manager Smart Contract

## Overview

The Maritime Port Operations Manager is a comprehensive blockchain-based system built on the Stacks blockchain using Clarity smart contract language. It provides a complete solution for managing port infrastructure, vessel traffic, cargo operations, and berth allocation with robust role-based access control and comprehensive audit trails.

## Features

### Core Functionality

- **Berth Management**: Create, update, and manage port berths with detailed specifications including capacity, dimensions, and docking fees
- **Vessel Registration**: Register and track vessels with complete maritime information including IMO numbers, dimensions, and current status
- **Cargo Tracking**: Create and manage cargo manifests with weight, volume, classification, and customs clearance status
- **Berth Booking System**: Reserve berths for specific time slots with automated fee calculation
- **Access Control**: Role-based permission system for port authorities and administrators
- **Audit Trail**: Comprehensive logging of all operations for compliance and tracking

### Security Features

- Contract owner privileges for critical operations
- Port authority role management with configurable permissions
- Authorization checks on all sensitive operations
- Emergency override capabilities for critical situations

## Contract Architecture

### Data Structures

#### Berths
Stores port berth infrastructure information including:
- Berth identification and naming
- Physical specifications (length, width, depth)
- Capacity and classification
- Current status and assigned vessel
- Hourly docking fees
- Creation and modification timestamps

#### Vessels
Tracks registered vessels with:
- Vessel name and IMO number
- Owner information
- Physical dimensions (length, beam, draft, gross tonnage)
- Current status and berth assignment
- Arrival and departure timestamps
- Registration history

#### Cargo
Manages cargo manifests including:
- Cargo description and classification
- Weight, volume, and insurance value
- Shipping and receiving parties
- Associated vessel
- Current status and berth location
- Customs clearance status
- Special handling instructions

#### Berth Bookings
Handles berth reservations with:
- Reserved berth and vessel identification
- Booking party information
- Time slot reservation (start and end)
- Calculated fees based on duration
- Booking status tracking
- Special requirements notes

#### Port Authorities
Manages administrative access with:
- Principal address
- Role designation
- Permission level
- Active status
- Assignment timestamp

#### Operation Logs
Maintains audit trail with:
- Operation category
- Affected entity details
- Operating principal
- Operation details and timestamp

## Status Codes

### Berth Status
- `1`: Available
- `2`: Occupied
- `3`: Maintenance

### Vessel Status
- `1`: Docked
- `2`: Anchored
- `3`: Departed

### Cargo Status
- `1`: Pending
- `2`: Loading
- `3`: Loaded
- `4`: Unloading
- `5`: Unloaded
- `6`: Cleared

### Booking Status
- `1`: Pending
- `2`: Confirmed
- `3`: Active
- `4`: Completed
- `5`: Cancelled

## Public Functions

### Berth Operations

#### create-berth
```clarity
(create-berth (name (string-ascii 50)) (capacity uint) (dock-fee-per-hour uint) 
              (berth-type (string-ascii 20)) (depth uint) (length uint) (width uint))
```
Creates a new berth in the port system. Requires admin privileges.

#### update-berth-status
```clarity
(update-berth-status (berth-id uint) (new-status uint))
```
Updates the operational status of a berth. Requires admin privileges.

#### allocate-berth
```clarity
(allocate-berth (berth-id uint) (vessel-id uint))
```
Assigns a berth to a vessel. Requires admin privileges.

#### deallocate-berth
```clarity
(deallocate-berth (berth-id uint))
```
Releases a berth from a vessel. Requires admin privileges.

### Vessel Operations

#### register-vessel
```clarity
(register-vessel (name (string-ascii 100)) (imo-number (string-ascii 20)) (vessel-type (string-ascii 30))
                 (length uint) (beam uint) (draft uint) (gross-tonnage uint))
```
Registers a new vessel in the port system. Can be called by any user.

#### update-vessel-status
```clarity
(update-vessel-status (vessel-id uint) (new-status uint))
```
Updates vessel status. Can be called by vessel owner or admin.

### Cargo Operations

#### create-cargo
```clarity
(create-cargo (description (string-ascii 200)) (weight uint) (volume uint) (cargo-type (string-ascii 50))
              (consignee principal) (vessel-id uint) (insurance-value uint) 
              (handling-instructions (string-ascii 300)))
```
Creates a new cargo manifest entry.

#### update-cargo-status
```clarity
(update-cargo-status (cargo-id uint) (new-status uint))
```
Updates cargo status. Can be called by shipping party, receiving party, or admin.

#### clear-cargo-customs
```clarity
(clear-cargo-customs (cargo-id uint))
```
Marks cargo as cleared through customs. Requires admin privileges.

### Booking Operations

#### create-berth-booking
```clarity
(create-berth-booking (berth-id uint) (vessel-id uint) (start-time uint) 
                       (end-time uint) (special-requirements (string-ascii 200)))
```
Creates a berth reservation with automatic fee calculation.

#### update-booking-status
```clarity
(update-booking-status (booking-id uint) (new-status uint))
```
Updates booking status. Can be called by booking party or admin.

### Authority Management

#### add-port-authority
```clarity
(add-port-authority (authority principal) (role (string-ascii 50)) (permissions uint))
```
Grants port authority access. Requires contract owner privileges.

#### remove-port-authority
```clarity
(remove-port-authority (authority principal))
```
Revokes port authority access. Requires contract owner privileges.

#### update-authority-status
```clarity
(update-authority-status (authority principal) (active bool))
```
Updates authority active status. Requires contract owner privileges.

### Emergency Operations

#### emergency-release-berth
```clarity
(emergency-release-berth (berth-id uint))
```
Emergency berth release for critical situations. Requires contract owner privileges.

#### pause-port-operations
```clarity
(pause-port-operations)
```
Pauses all port operations. Requires contract owner privileges.

#### resume-port-operations
```clarity
(resume-port-operations)
```
Resumes port operations. Requires contract owner privileges.

## Read-Only Functions

### Information Retrieval

- `get-berth`: Retrieve berth information by ID
- `get-vessel`: Retrieve vessel information by ID
- `get-cargo`: Retrieve cargo information by ID
- `get-booking`: Retrieve booking information by ID
- `get-port-authority`: Retrieve authority information
- `get-operation-log`: Retrieve operation log entry
- `get-port-stats`: Get comprehensive port statistics

### Status Checks

- `is-berth-available`: Check if berth is available for allocation
- `is-authorized`: Check if principal has authorization
- `get-berth-occupancy-status`: Get detailed berth occupancy information
- `get-vessel-location`: Get vessel location and status details
- `get-cargo-summary`: Get cargo summary information
- `get-vessel-cargo-count`: Get total cargo count for vessel

## Error Codes

- `100`: Unauthorized access
- `101`: Berth not found
- `102`: Berth already occupied
- `103`: Berth not occupied
- `104`: Invalid vessel ID
- `105`: Vessel already exists
- `106`: Vessel not found
- `107`: Cargo not found
- `108`: Cargo already exists
- `109`: Invalid cargo status
- `110`: Berth already exists
- `111`: Insufficient berth capacity
- `112`: Invalid time slot
- `113`: Booking not found
- `114`: Booking already exists
- `115`: Invalid booking status
- `116`: Invalid input
- `117`: Invalid dimensions
- `118`: Invalid fee
- `119`: Invalid weight
- `120`: Invalid volume
- `121`: Authority already exists
- `122`: Authority not found

## Validation Rules

### Capacity Limits
- Maximum berth capacity: 10,000 units
- Maximum dimensions: 50,000 units
- Maximum weight: 1,000,000,000 units
- Maximum volume: 10,000,000 units
- Maximum docking fee: 1,000,000 units
- Maximum insurance value: 1,000,000,000,000 units

### Booking Duration
- Minimum booking duration: 1 hour
- Maximum booking duration: 168 hours (7 days)

### Input Validation
- All string inputs must be non-empty
- All ID values must be greater than zero
- All dimension values must be positive and within limits
- All principals must be valid addresses

## Usage Examples

### Registering a Vessel
```clarity
(contract-call? .port-operations register-vessel 
  "SS Atlantic Voyager" 
  "IMO1234567" 
  "Container Ship" 
  u30000 
  u4000 
  u1200 
  u50000)
```

### Creating a Berth
```clarity
(contract-call? .port-operations create-berth 
  "Berth A-1" 
  u5000 
  u100 
  "Container" 
  u1500 
  u35000 
  u5000)
```

### Allocating a Berth to Vessel
```clarity
(contract-call? .port-operations allocate-berth u1 u1)
```

### Creating a Booking
```clarity
(contract-call? .port-operations create-berth-booking 
  u1 
  u1 
  u1000 
  u1024 
  "Refrigerated containers")
```

## Security Considerations

- Contract owner has ultimate control over critical operations
- Port authorities have delegated administrative privileges
- Vessel owners can only update their own vessel status
- Cargo parties can only update their associated cargo
- All operations are logged for audit purposes
- Emergency functions exist for critical situations