# Badge Expiration & Renewal System - Complete Code Reference

## Data Maps

### badge-expiration-config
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

### badge-renewal-status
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

## Error Constants

```clarity
(define-constant ERR-BADGE-NOT-EXPIRED (err u110))
(define-constant ERR-BADGE-EXPIRED (err u111))
(define-constant ERR-EXPIRATION-CONFIG-NOT-FOUND (err u112))
```

## Public Functions

### set-badge-expiration-config
```clarity
(define-public (set-badge-expiration-config 
    (badge-type uint) 
    (expiration-blocks uint) 
    (renewal-required bool) 
    (renewal-milestone-count uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (asserts! (is-some (map-get? badge-types badge-type)) ERR-NOT-FOUND)
        (asserts! (> expiration-blocks u0) ERR-INVALID-PARAMS)
        (asserts! (> renewal-milestone-count u0) ERR-INVALID-PARAMS)
        (map-set badge-expiration-config badge-type
            {
                expiration-blocks: expiration-blocks,
                renewal-required: renewal-required,
                renewal-milestone-count: renewal-milestone-count
            }
        )
        (ok true)
    )
)
```

### renew-badge
```clarity
(define-public (renew-badge 
    (badge-id uint) 
    (renewal-milestone-indices (list 10 uint)))
    (let ((badge-info (unwrap! (map-get? badge-metadata badge-id) ERR-NOT-FOUND))
          (renewal-status (unwrap! (map-get? badge-renewal-status badge-id) ERR-NOT-FOUND))
          (badge-type (get badge-type badge-info))
          (expiration-config (unwrap! (map-get? badge-expiration-config badge-type) ERR-EXPIRATION-CONFIG-NOT-FOUND))
          (current-block (+ stacks-block-height u0))
          (new-expiration-block (+ current-block (get expiration-blocks expiration-config)))
          (renewal-count (get renewal-count renewal-status)))
        (asserts! (is-eq tx-sender (get owner badge-info)) ERR-UNAUTHORIZED)
        (asserts! (get expired renewal-status) ERR-BADGE-NOT-EXPIRED)
        (asserts! (>= (len renewal-milestone-indices) (get renewal-milestone-count expiration-config)) ERR-INVALID-PARAMS)
        (map-set badge-renewal-status badge-id
            {
                badge-id: badge-id,
                expired: false,
                expiration-block: new-expiration-block,
                renewal-count: (+ renewal-count u1),
                last-renewal-block: current-block
            }
        )
        (ok true)
    )
)
```

### check-and-expire-badge
```clarity
(define-public (check-and-expire-badge (badge-id uint))
    (let ((renewal-status (unwrap! (map-get? badge-renewal-status badge-id) ERR-NOT-FOUND))
          (current-block (+ stacks-block-height u0))
          (expiration-block (get expiration-block renewal-status)))
        (if (>= current-block expiration-block)
            (begin
                (map-set badge-renewal-status badge-id
                    (merge renewal-status { expired: true })
                )
                (ok true)
            )
            (ok false)
        )
    )
)
```

## Read-Only Functions

### get-badge-expiration-config
```clarity
(define-read-only (get-badge-expiration-config (badge-type uint))
    (map-get? badge-expiration-config badge-type)
)
```

### get-badge-renewal-status
```clarity
(define-read-only (get-badge-renewal-status (badge-id uint))
    (map-get? badge-renewal-status badge-id)
)
```

### is-badge-expired
```clarity
(define-read-only (is-badge-expired (badge-id uint))
    (let ((renewal-status (map-get? badge-renewal-status badge-id)))
        (match renewal-status
            some-status (get expired some-status)
            false
        )
    )
)
```

### get-blocks-until-expiration
```clarity
(define-read-only (get-blocks-until-expiration (badge-id uint))
    (let ((renewal-status (map-get? badge-renewal-status badge-id))
          (current-block (+ stacks-block-height u0)))
        (match renewal-status
            some-status
            (let ((expiration-block (get expiration-block some-status)))
                (if (>= current-block expiration-block)
                    u0
                    (- expiration-block current-block)
                )
            )
            u0
        )
    )
)
```

## Modified Function: mint-badge

Enhanced initialization with renewal status:

```clarity
(define-private (mint-badge 
    (recipient principal) 
    (badge-type uint) 
    (final-score uint) 
    (milestone-count uint))
    (let ((new-badge-id (+ (var-get last-badge-id) u1))
          (expiration-config (map-get? badge-expiration-config badge-type))
          (current-block (+ stacks-block-height u0))
          (expiration-block (match expiration-config
                                some-config (+ current-block (get expiration-blocks some-config))
                                (+ current-block u52560))))
        (unwrap! (nft-mint? learning-badge new-badge-id recipient) ERR-UNAUTHORIZED)
        (map-set badge-metadata new-badge-id
            {
                badge-type: badge-type,
                owner: recipient,
                earned-timestamp: current-block,
                milestone-count: milestone-count,
                final-score: final-score
            }
        )
        (map-set badge-renewal-status new-badge-id
            {
                badge-id: new-badge-id,
                expired: false,
                expiration-block: expiration-block,
                renewal-count: u0,
                last-renewal-block: u0
            }
        )
        (var-set last-badge-id new-badge-id)
        (update-user-badge-count recipient)
        (ok new-badge-id)
    )
)
```

