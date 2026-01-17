;; title: GreenDAO
;; version: 1.0.0
;; summary: Sustainability governance protocol for community voting on green programs
;; description: A DAO enabling community voting on eco-friendly policies with tokenized
;;              incentives and impact verification oracles

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; TOKEN DEFINITIONS
;; ============================================

;; GREEN Token - Governance and incentive token
(define-fungible-token green-token)

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INSUFFICIENT-BALANCE (err u105))
(define-constant ERR-INVALID-PROPOSAL (err u106))
(define-constant ERR-VOTING-ENDED (err u107))
(define-constant ERR-VOTING-NOT-ENDED (err u108))
(define-constant ERR-ORACLE-NOT-AUTHORIZED (err u109))
(define-constant ERR-ALREADY-VERIFIED (err u110))
(define-constant ERR-PROGRAM-NOT-FOUND (err u111))
(define-constant ERR-INVALID-AMOUNT (err u112))
(define-constant ERR-TRANSFER-FAILED (err u113))

;; Proposal status codes
(define-constant STATUS-PENDING u0)
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)

;; Impact verification status
(define-constant IMPACT-UNVERIFIED u0)
(define-constant IMPACT-PENDING u1)
(define-constant IMPACT-VERIFIED u2)
(define-constant IMPACT-REJECTED u3)

;; Configuration constants
(define-constant VOTING-PERIOD u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant MIN-PROPOSAL-THRESHOLD u1000000) ;; Minimum tokens to create proposal (1M micro-tokens)
(define-constant QUORUM-PERCENTAGE u20) ;; 20% of total supply needed for quorum
(define-constant VOTE-REWARD u1000) ;; Reward for voting (1000 micro-tokens)
(define-constant INITIAL-MINT u1000000000000) ;; Initial token supply (1M tokens)

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Contract owner/admin
(define-data-var contract-owner principal tx-sender)

;; Proposal counter
(define-data-var proposal-counter uint u0)

;; Green program counter
(define-data-var program-counter uint u0)

;; Total tokens staked for governance
(define-data-var total-staked uint u0)

;; Treasury balance tracking
(define-data-var treasury-balance uint u0)

;; ============================================
;; DATA MAPS
;; ============================================

;; Proposals for green programs and policies
(define-map proposals
    { proposal-id: uint }
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        requested-funding: uint,
        start-block: uint,
        end-block: uint,
        yes-votes: uint,
        no-votes: uint,
        status: uint,
        executed: bool
    }
)

;; Track individual votes
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, amount: uint, claimed-reward: bool }
)

;; Staked tokens for governance participation
(define-map staked-balances
    { staker: principal }
    { amount: uint, staked-at-block: uint }
)

;; Authorized oracles for impact verification
(define-map authorized-oracles
    { oracle: principal }
    { authorized: bool, name: (string-ascii 50) }
)

;; Green programs approved by DAO
(define-map green-programs
    { program-id: uint }
    {
        proposal-id: uint,
        name: (string-ascii 100),
        funding-allocated: uint,
        funding-spent: uint,
        impact-score: uint,
        verification-status: uint,
        verified-by: (optional principal),
        carbon-offset: uint,
        active: bool
    }
)

;; Impact reports from oracles
(define-map impact-reports
    { program-id: uint, report-id: uint }
    {
        oracle: principal,
        carbon-reduced: uint,
        trees-planted: uint,
        energy-saved: uint,
        timestamp: uint,
        verified: bool
    }
)

;; Report counter per program
(define-map program-report-counter
    { program-id: uint }
    { count: uint }
)

;; Member participation tracking
(define-map member-stats
    { member: principal }
    {
        proposals-created: uint,
        votes-cast: uint,
        total-rewards-earned: uint,
        impact-contributed: uint
    }
)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Check if caller is authorized oracle
(define-private (is-authorized-oracle (oracle principal))
    (default-to false (get authorized (map-get? authorized-oracles { oracle: oracle })))
)

;; Get voting power (staked tokens)
(define-private (get-voting-power (voter principal))
    (default-to u0 (get amount (map-get? staked-balances { staker: voter })))
)

;; Update member stats
(define-private (update-member-proposals (member principal))
    (let (
        (current-stats (default-to
            { proposals-created: u0, votes-cast: u0, total-rewards-earned: u0, impact-contributed: u0 }
            (map-get? member-stats { member: member })))
    )
    (map-set member-stats
        { member: member }
        (merge current-stats { proposals-created: (+ (get proposals-created current-stats) u1) })
    ))
)

(define-private (update-member-votes (member principal) (reward uint))
    (let (
        (current-stats (default-to
            { proposals-created: u0, votes-cast: u0, total-rewards-earned: u0, impact-contributed: u0 }
            (map-get? member-stats { member: member })))
    )
    (map-set member-stats
        { member: member }
        (merge current-stats {
            votes-cast: (+ (get votes-cast current-stats) u1),
            total-rewards-earned: (+ (get total-rewards-earned current-stats) reward)
        })
    ))
)

;; ============================================
;; PUBLIC FUNCTIONS
;; ============================================

;; Initialize contract with initial token supply
(define-public (initialize)
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (try! (ft-mint? green-token INITIAL-MINT tx-sender))
        (ok true)
    )
)

;; Transfer ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; ============================================
;; TOKEN FUNCTIONS
;; ============================================

;; Transfer GREEN tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? green-token amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

;; Stake tokens for governance participation
(define-public (stake-tokens (amount uint))
    (let (
        (current-stake (get-voting-power tx-sender))
    )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (ft-transfer? green-token amount tx-sender (as-contract tx-sender)))
    (map-set staked-balances
        { staker: tx-sender }
        { amount: (+ current-stake amount), staked-at-block: stacks-block-height }
    )
    (var-set total-staked (+ (var-get total-staked) amount))
    (ok true))
)

;; Unstake tokens
(define-public (unstake-tokens (amount uint))
    (let (
        (current-stake (get-voting-power tx-sender))
    )
    (asserts! (>= current-stake amount) ERR-INSUFFICIENT-BALANCE)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (as-contract (ft-transfer? green-token amount tx-sender tx-sender)))
    (map-set staked-balances
        { staker: tx-sender }
        { amount: (- current-stake amount), staked-at-block: stacks-block-height }
    )
    (var-set total-staked (- (var-get total-staked) amount))
    (ok true))
)

;; Mint reward tokens (only for authorized use)
(define-public (mint-rewards (recipient principal) (amount uint))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (ft-mint? green-token amount recipient)
    )
)

;; ============================================
;; PROPOSAL FUNCTIONS
;; ============================================

;; Create a new proposal for a green program or policy
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (requested-funding uint))
    (let (
        (proposer-stake (get-voting-power tx-sender))
        (proposal-id (+ (var-get proposal-counter) u1))
    )
    (asserts! (>= proposer-stake MIN-PROPOSAL-THRESHOLD) ERR-INSUFFICIENT-BALANCE)
    (map-set proposals
        { proposal-id: proposal-id }
        {
            proposer: tx-sender,
            title: title,
            description: description,
            category: category,
            requested-funding: requested-funding,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height VOTING-PERIOD),
            yes-votes: u0,
            no-votes: u0,
            status: STATUS-ACTIVE,
            executed: false
        }
    )
    (var-set proposal-counter proposal-id)
    (update-member-proposals tx-sender)
    (ok proposal-id))
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let (
        (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
        (voter-power (get-voting-power tx-sender))
        (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (<= stacks-block-height (get end-block proposal)) ERR-VOTING-ENDED)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
    (asserts! (> voter-power u0) ERR-INSUFFICIENT-BALANCE)

    ;; Record vote
    (map-set votes
        { proposal-id: proposal-id, voter: tx-sender }
        { vote: vote-for, amount: voter-power, claimed-reward: false }
    )

    ;; Update proposal vote counts
    (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal {
            yes-votes: (if vote-for (+ (get yes-votes proposal) voter-power) (get yes-votes proposal)),
            no-votes: (if vote-for (get no-votes proposal) (+ (get no-votes proposal) voter-power))
        })
    )

    ;; Update member stats
    (update-member-votes tx-sender VOTE-REWARD)

    ;; Mint voting reward
    (try! (as-contract (ft-mint? green-token VOTE-REWARD tx-sender)))

    (ok true))
)

;; Finalize proposal after voting period
(define-public (finalize-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
        (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
        (quorum-needed (/ (* (ft-get-supply green-token) QUORUM-PERCENTAGE) u100))
        (passed (and
            (>= total-votes quorum-needed)
            (> (get yes-votes proposal) (get no-votes proposal))
        ))
    )
    (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
    (asserts! (> stacks-block-height (get end-block proposal)) ERR-VOTING-NOT-ENDED)

    (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal {
            status: (if passed STATUS-PASSED STATUS-REJECTED)
        })
    )

    ;; If passed, create the green program
    (if passed
        (create-green-program proposal-id (get title proposal) (get requested-funding proposal))
        (ok true)
    ))
)

;; Create green program from passed proposal (private helper made public for internal call)
(define-private (create-green-program (proposal-id uint) (name (string-ascii 100)) (funding uint))
    (let (
        (program-id (+ (var-get program-counter) u1))
    )
    (map-set green-programs
        { program-id: program-id }
        {
            proposal-id: proposal-id,
            name: name,
            funding-allocated: funding,
            funding-spent: u0,
            impact-score: u0,
            verification-status: IMPACT-UNVERIFIED,
            verified-by: none,
            carbon-offset: u0,
            active: true
        }
    )
    (map-set program-report-counter { program-id: program-id } { count: u0 })
    (var-set program-counter program-id)
    (ok true))
)

;; ============================================
;; ORACLE FUNCTIONS
;; ============================================

;; Add authorized oracle
(define-public (add-oracle (oracle principal) (name (string-ascii 50)))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-set authorized-oracles
            { oracle: oracle }
            { authorized: true, name: name }
        )
        (ok true)
    )
)

;; Remove authorized oracle
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (map-delete authorized-oracles { oracle: oracle })
        (ok true)
    )
)

;; Submit impact report (oracle only)
(define-public (submit-impact-report
    (program-id uint)
    (carbon-reduced uint)
    (trees-planted uint)
    (energy-saved uint))
    (let (
        (program (unwrap! (map-get? green-programs { program-id: program-id }) ERR-PROGRAM-NOT-FOUND))
        (report-count (default-to { count: u0 } (map-get? program-report-counter { program-id: program-id })))
        (new-report-id (+ (get count report-count) u1))
    )
    (asserts! (is-authorized-oracle tx-sender) ERR-ORACLE-NOT-AUTHORIZED)
    (asserts! (get active program) ERR-PROGRAM-NOT-FOUND)

    ;; Store impact report
    (map-set impact-reports
        { program-id: program-id, report-id: new-report-id }
        {
            oracle: tx-sender,
            carbon-reduced: carbon-reduced,
            trees-planted: trees-planted,
            energy-saved: energy-saved,
            timestamp: stacks-block-height,
            verified: true
        }
    )

    ;; Update report counter
    (map-set program-report-counter { program-id: program-id } { count: new-report-id })

    ;; Update program impact score
    (map-set green-programs
        { program-id: program-id }
        (merge program {
            impact-score: (+ (get impact-score program) carbon-reduced trees-planted energy-saved),
            carbon-offset: (+ (get carbon-offset program) carbon-reduced),
            verification-status: IMPACT-VERIFIED,
            verified-by: (some tx-sender)
        })
    )

    (ok new-report-id))
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

;; Get total proposal count
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get staked balance
(define-read-only (get-staked-balance (staker principal))
    (get-voting-power staker)
)

;; Get total staked
(define-read-only (get-total-staked)
    (var-get total-staked)
)

;; Get GREEN token balance
(define-read-only (get-balance (account principal))
    (ft-get-balance green-token account)
)

;; Get total GREEN token supply
(define-read-only (get-total-supply)
    (ft-get-supply green-token)
)

;; Get green program details
(define-read-only (get-green-program (program-id uint))
    (map-get? green-programs { program-id: program-id })
)

;; Get program count
(define-read-only (get-program-count)
    (var-get program-counter)
)

;; Get impact report
(define-read-only (get-impact-report (program-id uint) (report-id uint))
    (map-get? impact-reports { program-id: program-id, report-id: report-id })
)

;; Check if oracle is authorized
(define-read-only (is-oracle-authorized (oracle principal))
    (is-authorized-oracle oracle)
)

;; Get member statistics
(define-read-only (get-member-stats (member principal))
    (map-get? member-stats { member: member })
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Check if voting is active for a proposal
(define-read-only (is-voting-active (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (and
            (is-eq (get status proposal) STATUS-ACTIVE)
            (<= stacks-block-height (get end-block proposal))
        )
        false
    )
)

;; Calculate quorum status
(define-read-only (get-quorum-status (proposal-id uint))
    (match (map-get? proposals { proposal-id: proposal-id })
        proposal (let (
            (total-votes (+ (get yes-votes proposal) (get no-votes proposal)))
            (quorum-needed (/ (* (ft-get-supply green-token) QUORUM-PERCENTAGE) u100))
        )
        {
            total-votes: total-votes,
            quorum-needed: quorum-needed,
            quorum-reached: (>= total-votes quorum-needed)
        })
        { total-votes: u0, quorum-needed: u0, quorum-reached: false }
    )
)

;; Get voting period configuration
(define-read-only (get-voting-period)
    VOTING-PERIOD
)

;; Get minimum proposal threshold
(define-read-only (get-min-proposal-threshold)
    MIN-PROPOSAL-THRESHOLD
)
