# Badge Expiration & Renewal System - Feature Implementation

## Feature Overview

**Badge Expiration & Renewal System** enables learning badges to expire after a configurable period and allows users to renew them by completing updated milestones. This creates ongoing engagement incentives and prevents credentials from becoming stale.

### Value Proposition
- **Continuous Engagement**: Encourages users to maintain active participation in learning
- **Credential Freshness**: Ensures badges represent current knowledge and skills
- **Gamification Enhancement**: Adds renewal mechanics that increase platform stickiness
- **Flexible Configuration**: Admins can set different expiration periods per badge type
- **Renewal Tracking**: Maintains history of badge renewals for analytics

---

## Implementation Details

### Data Structures Added

#### 1. Badge Expiration Configuration Map
```clarity
(define-map badge-expiration-config
    uint
    {
        expiration-blocks: uint,
        renewal-required: bool,
        renewal-milestone-count: uint
    }
)
```
Stores expiration settings per badge type. `expiration-blocks` defines how many blocks until expiration. `renewal-milestone-count` specifies milestones needed to renew.

#### 2. Badge Renewal Status Map
```clarity
(define-map badge-renewal-status
    uint
    {
        badge-id: uint,
        expired: bool,
        expiration-block: uint,
        renewal-count: uint,
        last-renewal-block: uint
    }
)
```
Tracks expiration state for each badge NFT. Stores expiration block height, renewal count, and last renewal timestamp.

### Error Constants Added
- `ERR-BADGE-NOT-EXPIRED (u110)`: Renewal attempted on non-expired badge
- `ERR-BADGE-EXPIRED (u111)`: Operation on expired badge
- `ERR-EXPIRATION-CONFIG-NOT-FOUND (u112)`: Missing expiration config

---

## Public Functions

### set-badge-expiration-config
Configures expiration settings for a badge type (owner-only).

**Parameters:**
- `badge-type`: Badge type ID
- `expiration-blocks`: Blocks until expiration
- `renewal-required`: Whether renewal is mandatory
- `renewal-milestone-count`: Milestones needed to renew

**Returns:** `(ok true)` on success

### renew-badge
Renews an expired badge by completing renewal milestones.

**Parameters:**
- `badge-id`: NFT ID to renew
- `renewal-milestone-indices`: List of completed milestone indices (max 10)

**Returns:** `(ok true)` on success

**Validations:**
- Caller must be badge owner
- Badge must be expired
- Must complete required renewal milestones

### check-and-expire-badge
Checks if badge has reached expiration block and marks as expired.

**Parameters:**
- `badge-id`: NFT ID to check

**Returns:** `(ok true)` if expired, `(ok false)` if still valid

---

## Read-Only Functions

### get-badge-expiration-config
Returns expiration configuration for a badge type.

### get-badge-renewal-status
Returns renewal status for a specific badge NFT.

### is-badge-expired
Returns boolean indicating if badge is expired.

### get-blocks-until-expiration
Returns blocks remaining until expiration (0 if already expired).

---

## Modified Functions

### mint-badge (Private)
Enhanced to initialize renewal status when badge is minted:
- Creates renewal status entry with expiration block
- Sets initial renewal count to 0
- Uses configured expiration blocks or defaults to 1 year (52560 blocks)

---

## Compilation Status

✅ **Contract compiles successfully** with `clarinet check`
- 0 errors
- 15 pre-existing warnings (unrelated to new feature)

---

## Integration Notes

- Feature is self-contained and doesn't break existing functionality
- All variables are clearly defined before use
- Code follows existing contract patterns and style
- No external dependencies required
- Ready for production deployment

