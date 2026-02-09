
## Overview

This smart contract system manages the complete lifecycle of blood donations from collection to transfusion. It ensures transparency in blood supply tracking, maintains donor records, monitors blood unit expiration, and creates an auditable trail of all transfusion activities.

## Core Features

### Donor Management
- Register blood donors with complete profile information
- Track donation history per donor with timestamps
- Maintain donor eligibility status
- Record blood type and total donation count
- Support for donor blacklisting when necessary

### Blood Unit Tracking
- Unique identification for each donated blood unit
- Blood type classification (A+, A-, B+, B-, AB+, AB-, O+, O-)
- Volume tracking in milliliters
- Collection and expiration date management
- Current status monitoring (available, reserved, used, expired)
- Complete donation source traceability

### Inventory Management
- Real-time blood supply monitoring by type
- Automatic expiration tracking and unit invalidation
- Blood unit reservation system for scheduled procedures
- Minimum threshold alerts for critical supply levels
- Statistical reporting on available units

### Transfusion Records
- Complete transfusion documentation
- Patient identification (anonymized)
- Blood unit usage verification
- Hospital/facility tracking
- Timestamp recording for compliance
- Audit trail for medical and legal purposes

### Administrative Controls
- Contract owner privileges for system management
- Blood bank staff authorization
- Emergency override capabilities
- Supply threshold configuration
- System pause functionality for maintenance

## Blood Types Supported

The system supports all major blood types:
- A+ (A Positive)
- A- (A Negative)
- B+ (B Positive)
- B- (B Negative)
- AB+ (AB Positive)
- AB- (AB Negative)
- O+ (O Positive)
- O- (O Negative)

## Key Benefits

- **Transparency**: All stakeholders can verify blood supply and usage
- **Immutability**: Historical records cannot be altered or deleted
- **Traceability**: Complete chain of custody from donor to recipient
- **Accountability**: Clear authorization and approval workflows
- **Compliance**: Built-in audit trails for regulatory requirements
- **Efficiency**: Automated expiration tracking and inventory alerts

## Technical Implementation

Built entirely in Clarity smart contract language for the Stacks blockchain. The system uses maps for efficient data storage and retrieval, implements proper access controls, and follows best practices for error handling.

## Security Considerations

- Role-based access control for sensitive operations
- Donor privacy protection through controlled data access
- Authorization requirements for critical functions
- Input validation on all public functions
- Owner-only administrative capabilities

## Use Cases

1. **Blood Banks**: Manage donations and inventory
2. **Hospitals**: Request and track blood transfusions
3. **Regulatory Bodies**: Audit blood usage and compliance
4. **Donors**: Verify donation records and contribution history
5. **Healthcare Administrators**: Monitor supply levels across facilities

## Getting Started

This contract requires deployment to a Stacks blockchain environment. Configuration and testing can be performed using Clarinet development tools.

## License

This project is developed as a demonstration of blockchain technology applied to healthcare supply chain management.
