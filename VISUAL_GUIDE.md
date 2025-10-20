# Badge Expiration & Renewal System - Visual Guide

## 🎯 Feature Flow Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                    BADGE LIFECYCLE                              │
└─────────────────────────────────────────────────────────────────┘

    ┌──────────────┐
    │ Badge Earned │
    └──────┬───────┘
           │
           ▼
    ┌──────────────────────────────────┐
    │ mint-badge() called              │
    │ - Creates NFT                    │
    │ - Initializes renewal status     │
    │ - Sets expiration block          │
    └──────┬───────────────────────────┘
           │
           ▼
    ┌──────────────────────────────────┐
    │ Badge Active                     │
    │ - Expiration block set           │
    │ - Renewal count: 0               │
    │ - Status: NOT EXPIRED            │
    └──────┬───────────────────────────┘
           │
           │ (Time passes...)
           │
           ▼
    ┌──────────────────────────────────┐
    │ check-and-expire-badge()         │
    │ - Checks current block height    │
    │ - Compares with expiration block │
    └──────┬───────────────────────────┘
           │
           ├─ If current < expiration
           │  └─ Badge remains active
           │
           └─ If current >= expiration
              └─ Badge marked as EXPIRED
                 │
                 ▼
              ┌──────────────────────────────────┐
              │ Badge Expired                    │
              │ - Status: EXPIRED                │
              │ - User can renew                 │
              └──────┬───────────────────────────┘
                     │
                     ▼
              ┌──────────────────────────────────┐
              │ renew-badge() called             │
              │ - User completes milestones      │
              │ - Renewal count incremented      │
              │ - New expiration block set       │
              └──────┬───────────────────────────┘
                     │
                     ▼
              ┌──────────────────────────────────┐
              │ Badge Renewed                    │
              │ - Status: NOT EXPIRED            │
              │ - Renewal count: 1               │
              │ - New expiration block set       │
              └──────┬───────────────────────────┘
                     │
                     └─ Cycle repeats...
```

---

## 🔄 Data Structure Relationships

```
┌─────────────────────────────────────────────────────────────────┐
│                    DATA RELATIONSHIPS                            │
└─────────────────────────────────────────────────────────────────┘

badge-types (existing)
    │
    ├─ badge-type-id (uint)
    │
    └─ {name, description, required-milestones, category, active}
           │
           │ references
           ▼
badge-expiration-config (NEW)
    │
    ├─ badge-type-id (uint) [KEY]
    │
    └─ {expiration-blocks, renewal-required, renewal-milestone-count}


badge-metadata (existing)
    │
    ├─ badge-id (uint)
    │
    └─ {badge-type, owner, earned-timestamp, milestone-count, final-score}
           │
           │ references
           ▼
badge-renewal-status (NEW)
    │
    ├─ badge-id (uint) [KEY]
    │
    └─ {badge-id, expired, expiration-block, renewal-count, last-renewal-block}
```

---

## 📊 Function Call Hierarchy

```
┌─────────────────────────────────────────────────────────────────┐
│                    FUNCTION HIERARCHY                            │
└─────────────────────────────────────────────────────────────────┘

ADMIN FUNCTIONS
├─ set-badge-expiration-config(badge-type, blocks, required, milestones)
│  └─ Validates: owner, badge-type exists, blocks > 0, milestones > 0
│  └─ Updates: badge-expiration-config map
│
└─ check-and-expire-badge(badge-id)
   └─ Validates: badge exists
   └─ Checks: current-block >= expiration-block
   └─ Updates: badge-renewal-status.expired

USER FUNCTIONS
├─ renew-badge(badge-id, renewal-milestone-indices)
│  └─ Validates: caller is owner, badge is expired, milestones provided
│  └─ Updates: badge-renewal-status (expired=false, renewal-count++, expiration-block)
│
└─ QUERY FUNCTIONS
   ├─ get-badge-expiration-config(badge-type)
   │  └─ Returns: expiration settings
   │
   ├─ get-badge-renewal-status(badge-id)
   │  └─ Returns: renewal status
   │
   ├─ is-badge-expired(badge-id)
   │  └─ Returns: boolean
   │
   └─ get-blocks-until-expiration(badge-id)
      └─ Returns: blocks remaining (0 if expired)
```

---

## 🔐 Authorization Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                    AUTHORIZATION CHECKS                          │
└─────────────────────────────────────────────────────────────────┘

set-badge-expiration-config()
    │
    ├─ Check: tx-sender == contract-owner
    │  └─ Error: ERR-OWNER-ONLY
    │
    ├─ Check: badge-type exists
    │  └─ Error: ERR-NOT-FOUND
    │
    ├─ Check: expiration-blocks > 0
    │  └─ Error: ERR-INVALID-PARAMS
    │
    └─ Check: renewal-milestone-count > 0
       └─ Error: ERR-INVALID-PARAMS


renew-badge()
    │
    ├─ Check: badge exists
    │  └─ Error: ERR-NOT-FOUND
    │
    ├─ Check: tx-sender == badge-owner
    │  └─ Error: ERR-UNAUTHORIZED
    │
    ├─ Check: badge is expired
    │  └─ Error: ERR-BADGE-NOT-EXPIRED
    │
    └─ Check: renewal-milestone-count met
       └─ Error: ERR-INVALID-PARAMS
```

---

## 📈 State Transitions

```
┌─────────────────────────────────────────────────────────────────┐
│                    STATE TRANSITIONS                             │
└─────────────────────────────────────────────────────────────────┘

BADGE RENEWAL STATUS STATES:

    ┌─────────────────────────────────────────┐
    │ INITIAL STATE (After mint)              │
    │ expired: false                          │
    │ expiration-block: current + config      │
    │ renewal-count: 0                        │
    │ last-renewal-block: 0                   │
    └──────────────┬──────────────────────────┘
                   │
                   │ Time passes
                   │ current-block >= expiration-block
                   │
                   ▼
    ┌─────────────────────────────────────────┐
    │ EXPIRED STATE                           │
    │ expired: true                           │
    │ expiration-block: (unchanged)           │
    │ renewal-count: (unchanged)              │
    │ last-renewal-block: (unchanged)         │
    └──────────────┬──────────────────────────┘
                   │
                   │ User calls renew-badge()
                   │
                   ▼
    ┌─────────────────────────────────────────┐
    │ RENEWED STATE                           │
    │ expired: false                          │
    │ expiration-block: current + config      │
    │ renewal-count: renewal-count + 1        │
    │ last-renewal-block: current-block       │
    └──────────────┬──────────────────────────┘
                   │
                   └─ Cycle repeats...
```

---

## 🎯 Configuration Example

```
┌─────────────────────────────────────────────────────────────────┐
│                    CONFIGURATION EXAMPLE                         │
└─────────────────────────────────────────────────────────────────┘

Badge Type: Web3 Fundamentals (ID: 1)

CONFIGURATION:
    set-badge-expiration-config(
        badge-type: u1,
        expiration-blocks: u52560,      (1 year)
        renewal-required: true,
        renewal-milestone-count: u3
    )

RESULT:
    badge-expiration-config[1] = {
        expiration-blocks: 52560,
        renewal-required: true,
        renewal-milestone-count: 3
    }

WHEN BADGE IS MINTED:
    Badge ID: 42
    Earned at block: 1000
    Expiration block: 1000 + 52560 = 53560
    
    badge-renewal-status[42] = {
        badge-id: 42,
        expired: false,
        expiration-block: 53560,
        renewal-count: 0,
        last-renewal-block: 0
    }

WHEN BADGE EXPIRES:
    Current block: 53560 or higher
    check-and-expire-badge(42)
    
    badge-renewal-status[42] = {
        badge-id: 42,
        expired: true,              ← Changed
        expiration-block: 53560,
        renewal-count: 0,
        last-renewal-block: 0
    }

WHEN USER RENEWS:
    Current block: 54000
    renew-badge(42, [0, 1, 2])
    
    badge-renewal-status[42] = {
        badge-id: 42,
        expired: false,             ← Changed
        expiration-block: 106560,   ← Changed (54000 + 52560)
        renewal-count: 1,           ← Changed
        last-renewal-block: 54000   ← Changed
    }
```

---

## 🔍 Query Examples

```
┌─────────────────────────────────────────────────────────────────┐
│                    QUERY EXAMPLES                                │
└─────────────────────────────────────────────────────────────────┘

1. Get expiration config for badge type 1:
   (get-badge-expiration-config u1)
   
   Returns:
   {
       expiration-blocks: 52560,
       renewal-required: true,
       renewal-milestone-count: 3
   }

2. Get renewal status for badge 42:
   (get-badge-renewal-status u42)
   
   Returns:
   {
       badge-id: 42,
       expired: false,
       expiration-block: 106560,
       renewal-count: 1,
       last-renewal-block: 54000
   }

3. Check if badge 42 is expired:
   (is-badge-expired u42)
   
   Returns: false (or true)

4. Get blocks until expiration for badge 42:
   (get-blocks-until-expiration u42)
   
   Returns: 52560 (blocks remaining)
```

---

## 📋 Error Handling

```
┌─────────────────────────────────────────────────────────────────┐
│                    ERROR HANDLING                                │
└─────────────────────────────────────────────────────────────────┘

ERR-BADGE-NOT-EXPIRED (u110)
    └─ Triggered when: Renewal attempted on non-expired badge
    └─ Function: renew-badge()
    └─ Fix: Wait for badge to expire

ERR-BADGE-EXPIRED (u111)
    └─ Triggered when: Operation on expired badge
    └─ Function: (reserved for future use)
    └─ Fix: Renew the badge first

ERR-EXPIRATION-CONFIG-NOT-FOUND (u112)
    └─ Triggered when: No expiration config for badge type
    └─ Function: renew-badge()
    └─ Fix: Admin must set expiration config first

ERR-OWNER-ONLY (u100)
    └─ Triggered when: Non-owner calls admin function
    └─ Function: set-badge-expiration-config()
    └─ Fix: Use contract owner account

ERR-NOT-FOUND (u101)
    └─ Triggered when: Badge or badge-type doesn't exist
    └─ Function: set-badge-expiration-config(), renew-badge()
    └─ Fix: Verify badge/badge-type ID

ERR-UNAUTHORIZED (u103)
    └─ Triggered when: Non-owner calls renew-badge()
    └─ Function: renew-badge()
    └─ Fix: Use badge owner account

ERR-INVALID-PARAMS (u104)
    └─ Triggered when: Invalid parameters provided
    └─ Function: set-badge-expiration-config(), renew-badge()
    └─ Fix: Verify parameter values
```

---

**Visual Guide Complete** ✅

