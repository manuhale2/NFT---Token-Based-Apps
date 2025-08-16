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

(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-UNAUTHORIZED (err u103))
(define-constant ERR-INVALID-PARAMS (err u104))
(define-constant ERR-MILESTONE-NOT-COMPLETED (err u105))
(define-constant ERR-BADGE-INACTIVE (err u106))
(define-constant ERR-ALREADY-COMPLETED (err u107))

(define-read-only (get-owner)
    (var-get contract-owner)
)

(define-read-only (get-last-badge-id)
    (var-get last-badge-id)
)

(define-read-only (get-token-uri (badge-id uint))
    (ok (some "https://learning-hub.io/badge/metadata.json"))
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
    (let ((new-badge-id (+ (var-get last-badge-id) u1)))
        (unwrap! (nft-mint? learning-badge new-badge-id recipient) ERR-UNAUTHORIZED)
        (map-set badge-metadata new-badge-id
            {
                badge-type: badge-type,
                owner: recipient,
                earned-timestamp: (+ stacks-block-height u0),
                milestone-count: milestone-count,
                final-score: final-score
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
        (unwrap! (nft-transfer? learning-badge badge-id sender recipient) ERR-UNAUTHORIZED)
        (map-set badge-metadata badge-id
            (merge (unwrap! (map-get? badge-metadata badge-id) ERR-NOT-FOUND)
                   { owner: recipient })
        )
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
