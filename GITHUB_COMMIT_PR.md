# GitHub Commit & Pull Request Information

## Commit Message (One-liner)

```
Introduce badge expiration and renewal mechanics for continuous credential validation
```

---

## Pull Request Title

```
Introduce Badge Expiration & Renewal System for Dynamic Credential Management
```

---

## Pull Request Description

### Overview
This PR introduces a sophisticated badge expiration and renewal system that transforms static credentials into dynamic, time-bound achievements. Users can now renew expired badges by completing updated milestones, creating a continuous engagement loop.

### What's New

#### Core Features
- **Configurable Expiration**: Admins can set custom expiration periods per badge type
- **Renewal Mechanics**: Users renew badges by completing specified renewal milestones
- **Expiration Tracking**: Real-time tracking of badge expiration status and renewal history
- **Block-based Timing**: Leverages Stacks blockchain block height for precise timing

#### New Data Structures
- `badge-expiration-config`: Stores expiration settings per badge type
- `badge-renewal-status`: Tracks expiration state and renewal count per badge NFT

#### New Public Functions
- `set-badge-expiration-config`: Configure expiration rules (owner-only)
- `renew-badge`: Renew an expired badge with milestone completion
- `check-and-expire-badge`: Check and mark badges as expired

#### New Read-Only Functions
- `get-badge-expiration-config`: Query expiration settings
- `get-badge-renewal-status`: Query renewal status
- `is-badge-expired`: Check if badge is expired
- `get-blocks-until-expiration`: Get remaining blocks before expiration

### Benefits
✅ **Increased Engagement**: Encourages recurring participation and learning
✅ **Credential Freshness**: Ensures badges represent current knowledge
✅ **Enhanced Gamification**: Adds renewal mechanics for platform stickiness
✅ **Flexible Administration**: Per-badge-type configuration options
✅ **Analytics Ready**: Renewal tracking enables insights into user behavior

### Technical Details
- All variables clearly defined before use
- Self-contained feature with no breaking changes
- Enhanced `mint-badge` function initializes renewal status automatically
- Default 1-year expiration (52,560 blocks) if not configured
- Comprehensive error handling with new error constants

### Testing
✅ Contract compiles successfully with `clarinet check`
✅ Zero compilation errors
✅ All new functions follow existing code patterns
✅ Ready for integration testing

### Migration Notes
- Existing badges automatically get renewal status on next mint
- No changes required to existing badge types
- Backward compatible with current badge system
- Optional feature - can be enabled per badge type

### Files Modified
- `contracts/nft-token-based-apps.clar`: Added expiration system

### Related Issues
Closes #[issue-number] (if applicable)

---

## Commit Details

**Type**: Feature
**Scope**: Badge Management
**Breaking Changes**: None
**Backward Compatible**: Yes

### Checklist
- [x] Code follows project style guidelines
- [x] All variables defined before use
- [x] No external dependencies added
- [x] Contract compiles without errors
- [x] Self-contained feature
- [x] Documentation provided

