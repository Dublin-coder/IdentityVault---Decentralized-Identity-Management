# IdentityVault - Decentralized Identity Management

A self-sovereign identity platform built on the Stacks blockchain, enabling users to create and manage decentralized identities, issue and verify credentials, and maintain privacy-preserving verification systems.

## Overview

IdentityVault provides a comprehensive decentralized identity (DID) solution that puts users in complete control of their digital identities. The platform enables issuance of verifiable credentials, privacy-preserving verification requests, and a trust framework for credential issuers, all secured by blockchain technology.

## Key Features

### For Identity Holders
- **Self-Sovereign Identity**: Create and control your own decentralized identity (DID)
- **Credential Management**: Store and manage verifiable credentials on-chain
- **Privacy Controls**: Configure visibility and discoverability settings
- **Recovery Mechanism**: Set recovery addresses for account restoration
- **Verification Requests**: Request verification from trusted verifiers
- **Credential Tracking**: View all issued credentials in one place

### For Verifiers & Issuers
- **Verifier Registration**: Establish reputation as credential issuer
- **Credential Issuance**: Issue verifiable credentials to identity holders
- **Expiration Management**: Set time-limited credentials
- **Revocation Control**: Revoke credentials when necessary
- **Reputation System**: Build trust through credential issuance history
- **Verification Processing**: Handle verification requests from users

### For Platform Governance
- **Trusted Issuer Approval**: Whitelist verified credential issuers
- **Type-specific Trust**: Approve issuers per credential type
- **Platform Statistics**: Monitor ecosystem growth and adoption
- **Quality Control**: Maintain credential integrity standards

## Identity & Credential Flow

```
1. Create Identity
   ↓
2. Register as Verifier (optional)
   ↓
3. Issue Credentials (verifiers only)
   ↓
4. Request Verification (identity holders)
   ↓
5. Complete Verification (verifiers)
   ↓
6. Verify & Use Credentials
```

## Smart Contract Functions

### Public Functions

#### Identity Management

**create-identity**
```clarity
(create-identity (did (string-ascii 128)) 
                 (public-key-hash (string-ascii 64)) 
                 (recovery-address (optional principal)))
```
Creates a new decentralized identity for the caller.
- Parameters: DID string, public key hash, optional recovery address
- Returns: Success confirmation
- One-time action: Cannot create multiple identities per address
- Initial Status: Unverified (requires verification process)

**update-identity**
```clarity
(update-identity (new-public-key-hash (string-ascii 64)) 
                 (new-recovery-address (optional principal)))
```
Updates identity's public key hash and recovery address.
- Authorization: Identity owner only
- Updates: Public key hash, recovery address, last-updated timestamp
- Use Case: Key rotation, security updates

**recover-identity**
```clarity
(recover-identity (old-address principal))
```
Recovers identity to new address using recovery mechanism.
- Authorization: Must be called from designated recovery address
- Effect: Transfers identity from old address to new address
- Security: Removes recovery address after recovery
- Use Case: Lost access to original wallet

**update-privacy-settings**
```clarity
(update-privacy-settings (public-profile bool) 
                         (discoverable bool) 
                         (allowed-verifiers (list 20 principal)))
```
Configures privacy and visibility preferences.
- Public Profile: Controls profile visibility
- Discoverable: Controls search/discovery
- Allowed Verifiers: Whitelist of permitted verifiers (max 20)

#### Verifier Functions

**register-verifier**
```clarity
(register-verifier (organization (string-ascii 128)))
```
Registers caller as credential issuer/verifier.
- Parameters: Organization name
- Initial Reputation: 100
- Initial Status: Unverified (requires platform approval)
- Enables: Credential issuance capability

**issue-credential**
```clarity
(issue-credential (subject principal) 
                  (credential-type (string-ascii 64)) 
                  (claims-hash (string-ascii 64)) 
                  (expiry-blocks (optional uint)))
```
Issues a verifiable credential to an identity holder.
- Authorization: Registered verifier only
- Target: Must have created identity
- Storage: Credential stored on-chain with claims hash
- Expiration: Optional block-height based expiry
- Updates: Verifier's credentials-issued count
- Limit: Max 50 credentials per identity

**revoke-credential**
```clarity
(revoke-credential (credential-id uint))
```
Revokes a previously issued credential.
- Authorization: Original issuer only
- Immutability: Cannot revoke already-revoked credentials
- Timestamp: Records revocation block height
- Effect: Credential marked as invalid

#### Verification Functions

**request-verification**
```clarity
(request-verification (verifier principal) 
                      (credential-types (list 5 (string-ascii 64))))
```
Submits verification request to a specific verifier.
- Requirements: Both requester and verifier must exist
- Credential Types: List up to 5 credential types needed
- Initial Status: "pending"
- Returns: Unique verification request ID

**complete-verification**
```clarity
(complete-verification (verification-id uint) (approved bool))
```
Processes a verification request (verifier action).
- Authorization: Designated verifier only
- Status Required: "pending" requests only
- Outcomes: "approved" or "rejected"
- Effect: If approved, marks identity as verified
- Timestamp: Records completion block height

#### Governance Functions

**approve-issuer**
```clarity
(approve-issuer (credential-type (string-ascii 64)) (issuer principal))
```
Approves an issuer for specific credential type (owner only).
- Authorization: Contract owner only
- Granular Control: Approval per credential type
- Records: Approval timestamp and approver
- Purpose: Establish trusted issuer network

### Read-Only Functions

**get-identity**
```clarity
(get-identity (subject principal))
```
Retrieves complete identity information for an address.

**get-credential**
```clarity
(get-credential (credential-id uint))
```
Returns full credential details including issuer and claims hash.

**get-user-credentials**
```clarity
(get-user-credentials (subject principal))
```
Returns list of all credential IDs for a user (max 50).

**get-verifier**
```clarity
(get-verifier (verifier principal))
```
Retrieves verifier information including reputation and issued count.

**get-verification-request**
```clarity
(get-verification-request (verification-id uint))
```
Returns verification request details and status.

**is-credential-valid**
```clarity
(is-credential-valid (credential-id uint))
```
Validates credential status (checks revocation and expiration).
- Returns: Boolean indicating validity
- Checks: Not revoked AND not expired

**is-issuer-trusted**
```clarity
(is-issuer-trusted (credential-type (string-ascii 64)) (issuer principal))
```
Checks if issuer is approved for specific credential type.

**get-privacy-settings**
```clarity
(get-privacy-settings (subject principal))
```
Returns privacy configuration for an identity.

**get-platform-stats**
```clarity
(get-platform-stats)
```
Returns global statistics: total identities and credentials.

## Data Structures

### Identity
```clarity
{
  did: (string-ascii 128),
  public-key-hash: (string-ascii 64),
  recovery-address: (optional principal),
  created-at: uint,
  last-updated: uint,
  verified: bool
}
```

### Credential
```clarity
{
  subject: principal,
  issuer: principal,
  credential-type: (string-ascii 64),
  claims-hash: (string-ascii 64),
  issued-at: uint,
  expires-at: (optional uint),
  revoked: bool,
  revoked-at: (optional uint)
}
```

### Verifier
```clarity
{
  organization: (string-ascii 128),
  verified: bool,
  credentials-issued: uint,
  reputation: uint
}
```

**Default Reputation**: 100 (for new verifiers)

### Verification Request
```clarity
{
  subject: principal,
  verifier: principal,
  credential-types: (list 5 (string-ascii 64)),
  status: (string-ascii 16),
  requested-at: uint,
  completed-at: (optional uint)
}
```

**Status Values**: "pending", "approved", "rejected"

### Trusted Issuer
```clarity
{
  approved: bool,
  approved-by: principal,
  approved-at: uint
}
```
Keyed by: `{credential-type: (string-ascii 64), issuer: principal}`

### Privacy Settings
```clarity
{
  public-profile: bool,
  discoverable: bool,
  allowed-verifiers: (list 20 principal)
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Identity, credential, or verifier not found |
| u102 | err-unauthorized | Caller not authorized for this action |
| u103 | err-revoked | Credential already revoked |
| u104 | err-expired | Credential has expired |
| u105 | err-already-verified | Identity already verified or request not pending |

## Usage Examples

### Complete Identity Lifecycle

**1. Create Identity**
```clarity
(contract-call? .identity-vault create-identity 
  "did:stacks:mainnet:SP2USER..." 
  "0x1234abcd..." 
  (some 'SP2RECOVERY...))
;; Returns: (ok true)
```

**2. Register as Verifier**
```clarity
(contract-call? .identity-vault register-verifier 
  "University of Technology")
;; Returns: (ok true)
```

**3. Issue Credential**
```clarity
;; Issue degree credential with 2-year expiry
(contract-call? .identity-vault issue-credential 
  'SP2STUDENT... 
  "university-degree" 
  "QmHashOfDegreeData..." 
  (some u105120)) ;; ~2 years in blocks
;; Returns: (ok u1)
```

**4. Request Verification**
```clarity
(contract-call? .identity-vault request-verification 
  'SP2EMPLOYER... 
  (list "university-degree" "professional-certification"))
;; Returns: (ok u1)
```

**5. Complete Verification**
```clarity
;; Verifier approves the request
(contract-call? .identity-vault complete-verification 
  u1 
  true)
;; Returns: (ok true)
;; Identity now marked as verified
```

**6. Check Credential Validity**
```clarity
(contract-call? .identity-vault is-credential-valid u1)
;; Returns: (ok true) if valid, (ok false) if revoked/expired
```

### Privacy Management

**Configure Privacy Settings**
```clarity
(contract-call? .identity-vault update-privacy-settings 
  true    ;; public profile
  false   ;; not discoverable
  (list 'SP2VERIFIER1... 'SP2VERIFIER2...))
;; Returns: (ok true)
```

### Credential Management

**Revoke Credential**
```clarity
;; Issuer revokes credential
(contract-call? .identity-vault revoke-credential u1)
;; Returns: (ok true)
```

**Get User's Credentials**
```clarity
(contract-call? .identity-vault get-user-credentials 'SP2USER...)
;; Returns: (ok (list u1 u2 u3))
```

### Identity Recovery

**Recover Lost Identity**
```clarity
;; Called from recovery address
(contract-call? .identity-vault recover-identity 'SP2OLDADDRESS...)
;; Returns: (ok true)
;; Identity transferred to new address
```

### Governance

**Approve Trusted Issuer**
```clarity
;; Contract owner approves university as degree issuer
(contract-call? .identity-vault approve-issuer 
  "university-degree" 
  'SP2UNIVERSITY...)
;; Returns: (ok true)
```

## Credential Types Examples

### Education
- `"university-degree"`
- `"high-school-diploma"`
- `"professional-certification"`
- `"training-completion"`

### Professional
- `"employment-verification"`
- `"skill-certification"`
- `"background-check"`
- `"professional-license"`

### Government
- `"proof-of-residence"`
- `"age-verification"`
- `"citizenship"`
- `"tax-compliance"`

### Financial
- `"credit-score"`
- `"income-verification"`
- `"kyc-approval"`
- `"accredited-investor"`

## Use Cases

### Educational Credentials
Universities issue degree credentials to students. Employers verify credentials through verification requests, ensuring tamper-proof academic records.

### Professional Certifications
Certification bodies issue professional credentials with expiration dates. Practitioners maintain verified credentials on-chain for easy verification.

### Employment Verification
Companies issue employment credentials to verify work history. New employers request verification without exposing sensitive details.

### KYC/AML Compliance
Financial institutions issue KYC credentials. Users prove compliance without repeatedly sharing personal data.

### Age Verification
Government or trusted verifiers issue age verification credentials. Users prove age without revealing birth date.

## Privacy & Security Features

### Privacy Controls
- **Selective Disclosure**: Choose which verifiers can access credentials
- **Public Profile Toggle**: Control overall profile visibility
- **Discoverable Setting**: Opt-in/out of search and discovery
- **Verifier Whitelist**: Explicit control over who can verify (max 20)

### Security Mechanisms
- **Recovery Address**: Backup mechanism for lost access
- **Key Rotation**: Update public key hash as needed
- **Revocation**: Issuers can invalidate compromised credentials
- **Expiration**: Time-limited credentials prevent stale data
- **Claims Hash**: Store credential proof, not raw data

### Trust Framework
- **Trusted Issuer Registry**: Platform-approved credential issuers
- **Type-specific Approval**: Granular trust per credential type
- **Verifier Reputation**: Track issuer reliability over time
- **Verification Process**: Two-party verification workflow

## Integration Guide

### Frontend Integration

**Identity Creation Flow**
```javascript
import { openContractCall, stringAsciiCV, someCV, principalCV } from '@stacks/connect';

async function createIdentity(did, pubKeyHash, recoveryAddress) {
  const functionArgs = [
    stringAsciiCV(did),
    stringAsciiCV(pubKeyHash),
    recoveryAddress ? someCV(principalCV(recoveryAddress)) : noneCV()
  ];
  
  return await openContractCall({
    contractAddress: 'SP2...',
    contractName: 'identity-vault',
    functionName: 'create-identity',
    functionArgs,
  });
}
```

**Query Identity**
```javascript
import { callReadOnlyFunction, principalCV } from '@stacks/transactions';

async function getIdentity(address) {
  return await callReadOnlyFunction({
    contractAddress: 'SP2...',
    contractName: 'identity-vault',
    functionName: 'get-identity',
    functionArgs: [principalCV(address)],
  });
}
```

**Validate Credential**
```javascript
async function checkCredentialValidity(credentialId) {
  return await callReadOnlyFunction({
    contractAddress: 'SP2...',
    contractName: 'identity-vault',
    functionName: 'is-credential-valid',
    functionArgs: [uintCV(credentialId)],
  });
}
```

### Backend Services

**Verification Service**
- Monitor verification requests
- Automate credential validation
- Notify verifiers of pending requests
- Track verification completion

**Credential Registry**
- Index issued credentials
- Monitor expiration dates
- Alert users of expiring credentials
- Track revocation events

**Trust Score Calculator**
- Analyze verifier reputation
- Track credential issuance patterns
- Identify trusted issuers
- Generate trust metrics

## Best Practices

### For Identity Holders
1. Set a secure recovery address immediately
2. Regularly review privacy settings
3. Request verification from trusted verifiers only
4. Monitor credential expiration dates
5. Revoke old or compromised credentials
6. Keep DID and key hash secure

### For Verifiers/Issuers
1. Build reputation through consistent issuance
2. Set appropriate expiration periods
3. Revoke credentials promptly when needed
4. Maintain clear verification standards
5. Document credential requirements
6. Respond to verification requests timely

### For Platform Operators
1. Carefully vet issuers before approval
2. Monitor for suspicious activity
3. Maintain issuer approval standards
4. Regular reputation audits
5. Clear policies for trust violations

## Technical Specifications

- **DID Format**: 128-character ASCII string
- **Public Key Hash**: 64-character hex string
- **Credential Limit**: 50 per identity
- **Verification Types**: 5 per request
- **Allowed Verifiers**: 20 maximum
- **Default Reputation**: 100 (new verifiers)
- **Expiration**: Block-height based
- **Status Options**: "pending", "approved", "rejected"

## Known Limitations

1. **Credential Storage**: Limited to 50 credentials per identity
2. **Off-chain Claims**: Only claims hash stored (actual data off-chain)
3. **Verifier Whitelist**: Maximum 20 allowed verifiers
4. **No Multi-sig**: Recovery requires single recovery address
5. **Verification Types**: Maximum 5 types per request
6. **Single Identity**: One identity per wallet address

## Security Considerations

### Implemented Security
- One identity per address (prevents duplication)
- Recovery mechanism for lost access
- Issuer-only credential revocation
- Expiration enforcement
- Privacy controls with whitelisting
- Contract owner governance for trust

### Recommendations
1. Store actual credential data in IPFS/Arweave
2. Implement multi-signature for recovery
3. Add reputation decay for inactive verifiers
4. Consider zero-knowledge proof integration
5. Implement dispute resolution mechanism
6. Add credential renewal workflow

## Development & Testing

### Prerequisites
- Clarinet CLI installed
- Understanding of DID standards
- IPFS for off-chain data storage

### Local Testing
```bash
# Validate contract
clarinet check

# Run tests
clarinet test

# Interactive console
clarinet console
```

### Deployment
```bash
# Testnet
clarinet deploy --testnet

# Mainnet
clarinet deploy --mainnet
```

## Roadmap

**Phase 1** (Current)
- Basic identity creation and management
- Credential issuance and verification
- Privacy controls
- Recovery mechanism

**Phase 2** (Planned)
- Zero-knowledge proof integration
- Batch credential issuance
- Enhanced reputation system
- Credential templates
- Multi-signature recovery

**Phase 3** (Future)
- Cross-chain identity bridging
- Biometric credential support
- DAO governance for trust decisions
- Automated compliance checking
- Identity federation standards
- Selective disclosure protocols

## Standards Compliance

### DID Standards
- W3C Decentralized Identifiers (DIDs)
- Verifiable Credentials Data Model
- Self-Sovereign Identity Principles

### Privacy Standards
- GDPR-compatible (user data control)
- Privacy-by-design architecture
- Minimal data disclosure

## Contributing

Contributions welcome! Priority areas:
- Zero-knowledge proof integration
- Enhanced privacy features
- Cross-chain compatibility
- Improved reputation algorithms
- Credential renewal mechanisms

## License

MIT License - Open source and free to use

## Support

- **Documentation**: This README
- **Contract**: View on Stacks Explorer
- **Issues**: GitHub Issues
- **Community**: Discord/Telegram

---

**Disclaimer**: This smart contract provides identity management infrastructure but does not guarantee the accuracy of issued credentials. Users should verify issuer reputation and credential validity independently. The platform is not responsible for fraudulent credentials or identity theft resulting from compromised recovery addresses.
