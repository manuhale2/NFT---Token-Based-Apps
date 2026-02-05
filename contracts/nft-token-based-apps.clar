(define-non-fungible-token learning-badge uint)

(define-data-var last-badge-id uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map badge-types
    uint
    {
        name: (string-ascii 64),
        description: (string-ascii 256),
        required-milestones: uint,
        category: (string-ascii 32),
        active: bool
    }
)

(define-map user-milestones
    { user: principal, badge-type: uint }
    {
        completed-milestones: uint,
        milestone-timestamps: (list 20 uint),
        total-score: uint,
        completed: bool
    }
)

(define-map badge-metadata
    uint
    {
        badge-type: uint,
        owner: principal,
        earned-timestamp: uint,
        milestone-count: uint,
        final-score: uint
    }
)

(define-map badge-uris
    uint
    {
        uri: (string-ascii 256)
    }
)

(define-map milestone-definitions
    { badge-type: uint, milestone-index: uint }
    {
        name: (string-ascii 64),
        description: (string-ascii 256),
        points: uint,
        required: bool
    }
)

(define-map user-global-stats
    principal
    {
        total-badges: uint,
        total-milestones: uint,
        total-score: uint,
        learning-streak: uint,
        last-activity: uint
    }
)

(define-map referral-network
    principal
    {
        referrer: (optional principal),
        total-referrals: uint,
        successful-referrals: uint,
        referral-rewards: uint,
        referrer-level: uint
    }
)

(define-map referral-rewards-earned
    { user: principal, level: uint }
    {
        timestamp: uint,
        bonus-points: uint,
        reward-type: (string-ascii 32)
    }
)

(define-map badge-expiration-config
    uint
    {
        expiration-blocks: uint,
        renewal-required: bool,
        renewal-milestone-count: uint
    }
)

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

(define-map soulbound-config uint bool)

(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-UNAUTHORIZED (err u103))
(define-constant ERR-INVALID-PARAMS (err u104))
(define-constant ERR-MILESTONE-NOT-COMPLETED (err u105))
(define-constant ERR-BADGE-INACTIVE (err u106))
(define-constant ERR-ALREADY-COMPLETED (err u107))
(define-constant ERR-ALREADY-HAS-REFERRER (err u108))
(define-constant ERR-SELF-REFERRAL (err u109))
(define-constant ERR-BADGE-NOT-EXPIRED (err u110))
(define-constant ERR-BADGE-EXPIRED (err u111))
(define-constant ERR-EXPIRATION-CONFIG-NOT-FOUND (err u112))
(define-constant ERR-BADGE-SOULBOUND (err u115))

(define-read-only (get-owner)
    (var-get contract-owner)
)

(define-read-only (get-last-badge-id)
    (var-get last-badge-id)
)

(define-read-only (get-token-uri (badge-id uint))
    (match (map-get? badge-uris badge-id)
        some-entry (ok (some (get uri some-entry)))
        (ok none)
    )
)

(define-read-only (get-badge-type (badge-type-id uint))
    (map-get? badge-types badge-type-id)
)

(define-read-only (get-user-progress (user principal) (badge-type uint))
    (map-get? user-milestones { user: user, badge-type: badge-type })
)

(define-read-only (get-badge-metadata (badge-id uint))
    (map-get? badge-metadata badge-id)
)

(define-read-only (get-milestone-definition (badge-type uint) (milestone-index uint))
    (map-get? milestone-definitions { badge-type: badge-type, milestone-index: milestone-index })
)

(define-read-only (get-user-stats (user principal))
    (map-get? user-global-stats user)
)

(define-read-only (get-referral-info (user principal))
    (map-get? referral-network user)
)

(define-read-only (get-referral-reward (user principal) (level uint))
    (map-get? referral-rewards-earned { user: user, level: level })
)

(define-read-only (get-owner-of-badge (badge-id uint))
    (nft-get-owner? learning-badge badge-id)
)

(define-read-only (calculate-streak (user principal))
    (let ((stats (default-to { total-badges: u0, total-milestones: u0, total-score: u0, learning-streak: u0, last-activity: u0 }
                            (map-get? user-global-stats user)))
          (current-time (+ stacks-block-height u0))
          (last-activity (get last-activity stats)))
        (if (< (- current-time last-activity) u144)
            (+ (get learning-streak stats) u1)
            u1
        )
    )
)

(define-public (set-contract-owner (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

(define-data-var last-badge-type-id uint u0)

(define-public (create-badge-type 
    (name (string-ascii 64))
    (description (string-ascii 256))
    (required-milestones uint)
    (category (string-ascii 32)))
    (let ((badge-type-id (+ (var-get last-badge-type-id) u1)))
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (asserts! (> required-milestones u0) ERR-INVALID-PARAMS)
        (asserts! (< required-milestones u21) ERR-INVALID-PARAMS)
        (map-set badge-types badge-type-id
            {
                name: name,
                description: description,
                required-milestones: required-milestones,
                category: category,
                active: true
            }
        )
        (var-set last-badge-type-id badge-type-id)
        (ok badge-type-id)
    )
)

(define-public (add-milestone-definition
    (badge-type uint)
    (milestone-index uint)
    (name (string-ascii 64))
    (description (string-ascii 256))
    (points uint)
    (required bool))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (asserts! (is-some (map-get? badge-types badge-type)) ERR-NOT-FOUND)
        (asserts! (> points u0) ERR-INVALID-PARAMS)
        (map-set milestone-definitions 
            { badge-type: badge-type, milestone-index: milestone-index }
            {
                name: name,
                description: description,
                points: points,
                required: required
            }
        )
        (ok true)
    )
)

(define-public (complete-milestone (badge-type uint) (milestone-index uint))
    (let ((badge-info (unwrap! (map-get? badge-types badge-type) ERR-NOT-FOUND))
          (milestone-info (unwrap! (map-get? milestone-definitions { badge-type: badge-type, milestone-index: milestone-index }) ERR-NOT-FOUND))
          (current-progress (default-to 
                                { completed-milestones: u0, milestone-timestamps: (list), total-score: u0, completed: false }
                                (map-get? user-milestones { user: tx-sender, badge-type: badge-type })))
          (current-time (+ stacks-block-height u0))
          (new-milestones (+ (get completed-milestones current-progress) u1))
          (new-score (+ (get total-score current-progress) (get points milestone-info)))
          (new-timestamps (unwrap! (as-max-len? (append (get milestone-timestamps current-progress) current-time) u20) ERR-INVALID-PARAMS)))
        
        (asserts! (get active badge-info) ERR-BADGE-INACTIVE)
        (asserts! (not (get completed current-progress)) ERR-ALREADY-COMPLETED)
        (asserts! (< milestone-index (get required-milestones badge-info)) ERR-INVALID-PARAMS)
        
        (map-set user-milestones 
            { user: tx-sender, badge-type: badge-type }
            {
                completed-milestones: new-milestones,
                milestone-timestamps: new-timestamps,
                total-score: new-score,
                completed: (is-eq new-milestones (get required-milestones badge-info))
            }
        )
        
        (update-user-stats tx-sender new-score)
        
        (if (is-eq new-milestones (get required-milestones badge-info))
            (begin
                (unwrap! (mint-badge tx-sender badge-type new-score (len new-timestamps)) ERR-UNAUTHORIZED)
                (process-referral-reward tx-sender badge-type)
                (ok true)
            )
            (ok true)
        )
    )
)

(define-private (update-user-stats (user principal) (score-increase uint))
    (let ((current-stats (default-to 
                            { total-badges: u0, total-milestones: u0, total-score: u0, learning-streak: u0, last-activity: u0 }
                            (map-get? user-global-stats user)))
          (new-streak (calculate-streak user)))
        (map-set user-global-stats user
            {
                total-badges: (get total-badges current-stats),
                total-milestones: (+ (get total-milestones current-stats) u1),
                total-score: (+ (get total-score current-stats) score-increase),
                learning-streak: new-streak,
                last-activity: (+ stacks-block-height u0)
            }
        )
        true
    )
)

(define-private (mint-badge (recipient principal) (badge-type uint) (final-score uint) (milestone-count uint))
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

(define-private (update-user-badge-count (user principal))
    (let ((current-stats (default-to 
                            { total-badges: u0, total-milestones: u0, total-score: u0, learning-streak: u0, last-activity: u0 }
                            (map-get? user-global-stats user))))
        (map-set user-global-stats user
            (merge current-stats { total-badges: (+ (get total-badges current-stats) u1) })
        )
        true
    )
)

(define-public (transfer (badge-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-UNAUTHORIZED)
        (asserts! (not (is-badge-soulbound badge-id)) ERR-BADGE-SOULBOUND)
        (unwrap! (nft-transfer? learning-badge badge-id sender recipient) ERR-UNAUTHORIZED)
        (map-set badge-metadata badge-id
            (merge (unwrap! (map-get? badge-metadata badge-id) ERR-NOT-FOUND)
                   { owner: recipient })
        )
        (ok true)
    )
)

(define-public (set-badge-uri (badge-id uint) (uri (string-ascii 256)))
    (let ((info (unwrap! (map-get? badge-metadata badge-id) ERR-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get owner info)) ERR-UNAUTHORIZED)
        (map-set badge-uris badge-id { uri: uri })
        (ok true)
    )
)

(define-public (toggle-badge-type (badge-type uint))
    (let ((badge-info (unwrap! (map-get? badge-types badge-type) ERR-NOT-FOUND)))
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (map-set badge-types badge-type
            (merge badge-info { active: (not (get active badge-info)) })
        )
        (ok (not (get active badge-info)))
    )
)

(define-public (reset-user-progress (user principal) (badge-type uint))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (map-delete user-milestones { user: user, badge-type: badge-type })
        (ok true)
    )
)

(define-read-only (get-user-badges (user principal))
    (let ((stats (default-to { total-badges: u0, total-milestones: u0, total-score: u0, learning-streak: u0, last-activity: u0 }
                            (map-get? user-global-stats user))))
        (get total-badges stats)
    )
)

(define-read-only (check-milestone-completion (user principal) (badge-type uint) (milestone-index uint))
    (let ((progress (map-get? user-milestones { user: user, badge-type: badge-type })))
        (match progress
            some-progress (> (get completed-milestones some-progress) milestone-index)
            false
        )
    )
)

(define-read-only (get-leaderboard-score (user principal))
    (let ((stats (map-get? user-global-stats user)))
        (match stats
            some-stats (get total-score some-stats)
            u0
        )
    )
)

(define-read-only (is-badge-earned (user principal) (badge-type uint))
    (let ((progress (map-get? user-milestones { user: user, badge-type: badge-type })))
        (match progress
            some-progress (get completed some-progress)
            false
        )
    )
)

(define-public (batch-complete-milestones (badge-type uint) (milestone-indices (list 10 uint)))
    (let ((badge-info (unwrap! (map-get? badge-types badge-type) ERR-NOT-FOUND)))
        (asserts! (get active badge-info) ERR-BADGE-INACTIVE)
        (ok u0)
    )
)



(define-public (emergency-pause)
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (var-set contract-owner 'SP000000000000000000002Q6VF78)
        (ok true)
    )
)

(define-read-only (get-badge-progress (user principal) (badge-type uint))
    (let ((badge-info (unwrap! (map-get? badge-types badge-type) ERR-NOT-FOUND))
          (progress (default-to 
                        { completed-milestones: u0, milestone-timestamps: (list), total-score: u0, completed: false }
                        (map-get? user-milestones { user: user, badge-type: badge-type }))))
        (ok {
            badge-type: badge-type,
            badge-name: (get name badge-info),
            completed-milestones: (get completed-milestones progress),
            required-milestones: (get required-milestones badge-info),
            total-score: (get total-score progress),
            completed: (get completed progress),
            progress-percentage: (/ (* (get completed-milestones progress) u100) (get required-milestones badge-info))
        })
    )
)

(define-public (register-referral (referrer principal))
    (let ((current-referral (map-get? referral-network tx-sender)))
        (asserts! (not (is-eq tx-sender referrer)) ERR-SELF-REFERRAL)
        (asserts! (is-none current-referral) ERR-ALREADY-HAS-REFERRER)
        (map-set referral-network tx-sender
            {
                referrer: (some referrer),
                total-referrals: u0,
                successful-referrals: u0,
                referral-rewards: u0,
                referrer-level: u1
            }
        )
        (update-referrer-stats referrer)
        (ok true)
    )
)

(define-private (update-referrer-stats (referrer principal))
    (let ((referrer-info (default-to 
                            { referrer: none, total-referrals: u0, successful-referrals: u0, referral-rewards: u0, referrer-level: u1 }
                            (map-get? referral-network referrer))))
        (map-set referral-network referrer
            (merge referrer-info { total-referrals: (+ (get total-referrals referrer-info) u1) })
        )
        true
    )
)

(define-private (process-referral-reward (user principal) (badge-type uint))
    (let ((referral-info (map-get? referral-network user)))
        (match referral-info
            some-info
            (match (get referrer some-info)
                some-referrer
                (begin
                    (award-referral-bonus some-referrer badge-type)
                    (update-successful-referral some-referrer)
                    true
                )
                false
            )
            false
        )
    )
)

(define-private (award-referral-bonus (referrer principal) (badge-type uint))
    (let ((bonus-points (* badge-type u5))
          (referrer-info (default-to 
                            { referrer: none, total-referrals: u0, successful-referrals: u0, referral-rewards: u0, referrer-level: u1 }
                            (map-get? referral-network referrer)))
          (new-rewards (+ (get referral-rewards referrer-info) bonus-points))
          (new-level (+ (/ new-rewards u50) u1)))
        (map-set referral-network referrer
            (merge referrer-info { 
                referral-rewards: new-rewards,
                referrer-level: new-level
            })
        )
        (map-set referral-rewards-earned 
            { user: referrer, level: new-level }
            {
                timestamp: (+ stacks-block-height u0),
                bonus-points: bonus-points,
                reward-type: "badge-completion"
            }
        )
        (update-referrer-global-stats referrer bonus-points)
    )
)

(define-private (update-successful-referral (referrer principal))
    (let ((referrer-info (unwrap-panic (map-get? referral-network referrer))))
        (map-set referral-network referrer
            (merge referrer-info { successful-referrals: (+ (get successful-referrals referrer-info) u1) })
        )
        true
    )
)

(define-private (update-referrer-global-stats (referrer principal) (bonus-points uint))
    (let ((current-stats (default-to 
                            { total-badges: u0, total-milestones: u0, total-score: u0, learning-streak: u0, last-activity: u0 }
                            (map-get? user-global-stats referrer))))
        (map-set user-global-stats referrer
            (merge current-stats { 
                total-score: (+ (get total-score current-stats) bonus-points),
                last-activity: (+ stacks-block-height u0)
            })
        )
        true
    )
)

(define-read-only (get-referral-leaderboard (user principal))
    (let ((referral-info (map-get? referral-network user)))
        (match referral-info
            some-info (ok {
                total-referrals: (get total-referrals some-info),
                successful-referrals: (get successful-referrals some-info),
                referral-rewards: (get referral-rewards some-info),
                referrer-level: (get referrer-level some-info),
                has-referrer: (is-some (get referrer some-info))
            })
            (ok {
                total-referrals: u0,
                successful-referrals: u0,
                referral-rewards: u0,
                referrer-level: u0,
                has-referrer: false
            })
        )
    )
)

(define-read-only (get-badge-expiration-config (badge-type uint))
    (map-get? badge-expiration-config badge-type)
)

(define-read-only (get-badge-renewal-status (badge-id uint))
    (map-get? badge-renewal-status badge-id)
)

(define-read-only (is-badge-expired (badge-id uint))
    (let ((renewal-status (map-get? badge-renewal-status badge-id)))
        (match renewal-status
            some-status (get expired some-status)
            false
        )
    )
)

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

(define-read-only (is-badge-soulbound (badge-id uint))
    (match (map-get? badge-metadata badge-id)
        metadata (default-to false (map-get? soulbound-config (get badge-type metadata)))
        false
    )
)

(define-public (set-soulbound-status (badge-type uint) (soulbound bool))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-OWNER-ONLY)
        (asserts! (is-some (map-get? badge-types badge-type)) ERR-NOT-FOUND)
        (map-set soulbound-config badge-type soulbound)
        (ok true)
    )
)

(define-public (set-badge-expiration-config (badge-type uint) (expiration-blocks uint) (renewal-required bool) (renewal-milestone-count uint))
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

(define-public (renew-badge (badge-id uint) (renewal-milestone-indices (list 10 uint)))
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

(define-map endorsements
    { endorser: principal, endorsee: principal, badge-type: uint }
    bool
)

(define-map endorsement-counts
    { user: principal, badge-type: uint }
    uint
)

(define-constant ERR-ALREADY-ENDORSED (err u113))
(define-constant ERR-NOT-BADGE-HOLDER (err u114))

(define-read-only (get-endorsement-status (endorser principal) (endorsee principal) (badge-type uint))
    (default-to false (map-get? endorsements { endorser: endorser, endorsee: endorsee, badge-type: badge-type }))
)

(define-read-only (get-badge-endorsements (user principal) (badge-type uint))
    (default-to u0 (map-get? endorsement-counts { user: user, badge-type: badge-type }))
)

(define-public (endorse-peer (endorsee principal) (badge-type uint))
    (let ((current-count (get-badge-endorsements endorsee badge-type)))
        (asserts! (not (is-eq tx-sender endorsee)) ERR-SELF-REFERRAL)
        (asserts! (is-badge-earned tx-sender badge-type) ERR-NOT-BADGE-HOLDER)
        (asserts! (is-badge-earned endorsee badge-type) ERR-NOT-BADGE-HOLDER)
        (asserts! (not (get-endorsement-status tx-sender endorsee badge-type)) ERR-ALREADY-ENDORSED)
        (map-set endorsements 
            { endorser: tx-sender, endorsee: endorsee, badge-type: badge-type }
            true
        )
        (map-set endorsement-counts 
            { user: endorsee, badge-type: badge-type }
            (+ current-count u1)
        )
        (ok true)
    )
)

(begin
    (unwrap! (create-badge-type "Web3 Fundamentals" "Learn the basics of blockchain and Web3 technology" u5 "Beginner") ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u1 u0 "Blockchain Basics" "Understand what blockchain is and how it works" u10 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u1 u1 "Cryptocurrency 101" "Learn about digital currencies and tokens" u15 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u1 u2 "Smart Contracts" "Understand smart contract functionality" u20 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u1 u3 "DeFi Concepts" "Learn decentralized finance principles" u25 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u1 u4 "Web3 Security" "Understand security best practices" u30 true) ERR-INVALID-PARAMS)
    
    (unwrap! (create-badge-type "NFT Creator" "Master NFT creation and marketplace dynamics" u7 "Intermediate") ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u2 u0 "NFT Standards" "Learn ERC-721 and other NFT standards" u15 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u2 u1 "Metadata Design" "Create compelling NFT metadata" u20 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u2 u2 "Smart Contract Development" "Build your first NFT contract" u30 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u2 u3 "Marketplace Integration" "List NFTs on marketplaces" u25 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u2 u4 "Royalty Systems" "Implement creator royalties" u35 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u2 u5 "Collection Management" "Manage large NFT collections" u40 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u2 u6 "Advanced Features" "Implement utility and gamification" u50 true) ERR-INVALID-PARAMS)
    
    (unwrap! (create-badge-type "DApp Developer" "Build decentralized applications from scratch" u8 "Advanced") ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u3 u0 "Frontend Integration" "Connect web apps to blockchain" u25 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u3 u1 "Wallet Connection" "Implement wallet connectivity" u30 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u3 u2 "Transaction Handling" "Manage blockchain transactions" u35 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u3 u3 "State Management" "Handle decentralized state" u40 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u3 u4 "Testing Framework" "Implement comprehensive testing" u45 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u3 u5 "Gas Optimization" "Optimize contract gas usage" u50 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u3 u6 "Security Auditing" "Perform security analysis" u55 true) ERR-INVALID-PARAMS)
    (unwrap! (add-milestone-definition u3 u7 "Production Deployment" "Deploy to mainnet safely" u60 true) ERR-INVALID-PARAMS)
)