;; title: LongVault
;; version: 1.0.0
;; summary: Longevity science protocol providing synthetic exposure to anti-aging biotech
;; description: A vault protocol for funding life extension research and healthspan innovation
;;              Users can deposit STX to mint vault shares (LONG tokens) and participate in
;;              governance to allocate funds to vetted longevity research projects.

;; traits
;;

;; token definitions
;; LONG token represents vault shares and governance rights
(define-fungible-token long-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-project-not-found (err u104))
(define-constant err-project-already-exists (err u105))
(define-constant err-project-not-active (err u106))
(define-constant err-insufficient-vault-balance (err u107))
(define-constant err-invalid-allocation (err u108))
(define-constant err-already-voted (err u109))

;; Share price precision (1 LONG = 1 STX initially, scales with vault performance)
(define-constant share-precision u1000000)

;; data vars
;;
(define-data-var total-stx-deposited uint u0)
(define-data-var total-stx-allocated uint u0)
(define-data-var next-project-id uint u1)
(define-data-var protocol-active bool true)
(define-data-var minimum-deposit uint u1000000) ;; 1 STX minimum

;; data maps
;;

;; Research projects tracked by the protocol
(define-map research-projects
    uint
    {
        name: (string-ascii 64),
        description: (string-ascii 256),
        principal-investigator: principal,
        funding-goal: uint,
        current-funding: uint,
        active: bool,
        verified: bool
    }
)

;; Vote tracking for research project funding
(define-map project-votes
    { project-id: uint, voter: principal }
    { vote-weight: uint, timestamp: uint }
)

;; Total votes per project
(define-map project-vote-totals
    uint
    uint
)

;; User deposits and positions
(define-map user-deposits
    principal
    { total-deposited: uint, shares-owned: uint, last-deposit-block: uint }
)

;; Authorized research verifiers (can verify legitimate projects)
(define-map research-verifiers
    principal
    bool
)

;; public functions
;;

;; Initialize protocol - set contract owner as initial verifier
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set research-verifiers contract-owner true))
    )
)

;; Deposit STX to mint vault shares (LONG tokens)
(define-public (deposit (amount uint))
    (let
        (
            (sender tx-sender)
            (current-shares (get-user-shares sender))
            (shares-to-mint (calculate-shares-to-mint amount))
        )
        (asserts! (var-get protocol-active) err-not-authorized)
        (asserts! (>= amount (var-get minimum-deposit)) err-invalid-amount)

        ;; Transfer STX to contract
        (try! (stx-transfer? amount sender (as-contract tx-sender)))

        ;; Mint LONG tokens
        (try! (ft-mint? long-token shares-to-mint sender))

        ;; Update state
        (var-set total-stx-deposited (+ (var-get total-stx-deposited) amount))
        (map-set user-deposits sender {
            total-deposited: (+ (default-to u0 (get total-deposited (map-get? user-deposits sender))) amount),
            shares-owned: (+ current-shares shares-to-mint),
            last-deposit-block: stacks-block-height
        })

        (ok shares-to-mint)
    )
)

;; Withdraw STX by burning vault shares
(define-public (withdraw (shares uint))
    (let
        (
            (sender tx-sender)
            (current-shares (get-user-shares sender))
            (stx-to-withdraw (calculate-stx-to-withdraw shares))
            (available-stx (- (var-get total-stx-deposited) (var-get total-stx-allocated)))
        )
        (asserts! (> shares u0) err-invalid-amount)
        (asserts! (>= current-shares shares) err-insufficient-balance)
        (asserts! (>= available-stx stx-to-withdraw) err-insufficient-vault-balance)

        ;; Burn LONG tokens
        (try! (ft-burn? long-token shares sender))

        ;; Transfer STX back to user
        (try! (as-contract (stx-transfer? stx-to-withdraw tx-sender sender)))

        ;; Update state
        (var-set total-stx-deposited (- (var-get total-stx-deposited) stx-to-withdraw))
        (map-set user-deposits sender {
            total-deposited: (- (default-to u0 (get total-deposited (map-get? user-deposits sender))) stx-to-withdraw),
            shares-owned: (- current-shares shares),
            last-deposit-block: (default-to u0 (get last-deposit-block (map-get? user-deposits sender)))
        })

        (ok stx-to-withdraw)
    )
)

;; Submit a new research project proposal
(define-public (submit-research-project
    (name (string-ascii 64))
    (description (string-ascii 256))
    (funding-goal uint))
    (let
        (
            (project-id (var-get next-project-id))
        )
        (asserts! (var-get protocol-active) err-not-authorized)
        (asserts! (> funding-goal u0) err-invalid-amount)

        (map-set research-projects project-id {
            name: name,
            description: description,
            principal-investigator: tx-sender,
            funding-goal: funding-goal,
            current-funding: u0,
            active: true,
            verified: false
        })

        (var-set next-project-id (+ project-id u1))
        (ok project-id)
    )
)

;; Verify a research project (only authorized verifiers)
(define-public (verify-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? research-projects project-id) err-project-not-found))
        )
        (asserts! (default-to false (map-get? research-verifiers tx-sender)) err-not-authorized)
        (asserts! (get active project) err-project-not-active)

        (ok (map-set research-projects project-id
            (merge project { verified: true })
        ))
    )
)

;; Vote to allocate funds to a research project (weighted by LONG token holdings)
(define-public (vote-for-project (project-id uint))
    (let
        (
            (voter tx-sender)
            (vote-weight (ft-get-balance long-token voter))
            (project (unwrap! (map-get? research-projects project-id) err-project-not-found))
            (existing-vote (map-get? project-votes { project-id: project-id, voter: voter }))
        )
        (asserts! (get verified project) err-not-authorized)
        (asserts! (get active project) err-project-not-active)
        (asserts! (is-none existing-vote) err-already-voted)
        (asserts! (> vote-weight u0) err-insufficient-balance)

        ;; Record vote
        (map-set project-votes
            { project-id: project-id, voter: voter }
            { vote-weight: vote-weight, timestamp: stacks-block-height }
        )

        ;; Update total votes
        (map-set project-vote-totals project-id
            (+ (default-to u0 (map-get? project-vote-totals project-id)) vote-weight)
        )

        (ok vote-weight)
    )
)

;; Allocate funds to a verified research project (owner only)
(define-public (allocate-funds (project-id uint) (amount uint))
    (let
        (
            (project (unwrap! (map-get? research-projects project-id) err-project-not-found))
            (available-stx (- (var-get total-stx-deposited) (var-get total-stx-allocated)))
            (new-funding (+ (get current-funding project) amount))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (get verified project) err-not-authorized)
        (asserts! (get active project) err-project-not-active)
        (asserts! (>= available-stx amount) err-insufficient-vault-balance)
        (asserts! (<= new-funding (get funding-goal project)) err-invalid-allocation)

        ;; Transfer STX to principal investigator
        (try! (as-contract (stx-transfer? amount tx-sender (get principal-investigator project))))

        ;; Update project funding
        (map-set research-projects project-id
            (merge project { current-funding: new-funding })
        )

        ;; Update total allocated
        (var-set total-stx-allocated (+ (var-get total-stx-allocated) amount))

        (ok amount)
    )
)

;; Add a research verifier (owner only)
(define-public (add-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set research-verifiers verifier true))
    )
)

;; Remove a research verifier (owner only)
(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set research-verifiers verifier false))
    )
)

;; Emergency pause protocol (owner only)
(define-public (pause-protocol)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-active false)
        (ok true)
    )
)

;; Resume protocol (owner only)
(define-public (resume-protocol)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-active true)
        (ok true)
    )
)

;; Update minimum deposit (owner only)
(define-public (set-minimum-deposit (new-minimum uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set minimum-deposit new-minimum)
        (ok new-minimum)
    )
)

;; read only functions
;;

;; Get total LONG token supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply long-token))
)

;; Get user's LONG token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance long-token account))
)

;; Get user's shares
(define-read-only (get-user-shares (account principal))
    (default-to u0 (get shares-owned (map-get? user-deposits account)))
)

;; Get user's deposit info
(define-read-only (get-user-deposit-info (account principal))
    (ok (map-get? user-deposits account))
)

;; Get research project details
(define-read-only (get-project-details (project-id uint))
    (ok (map-get? research-projects project-id))
)

;; Get project vote total
(define-read-only (get-project-votes (project-id uint))
    (ok (default-to u0 (map-get? project-vote-totals project-id)))
)

;; Get user's vote for a project
(define-read-only (get-user-vote (project-id uint) (voter principal))
    (ok (map-get? project-votes { project-id: project-id, voter: voter }))
)

;; Check if principal is a verifier
(define-read-only (is-verifier (account principal))
    (ok (default-to false (map-get? research-verifiers account)))
)

;; Get vault statistics
(define-read-only (get-vault-stats)
    (ok {
        total-stx-deposited: (var-get total-stx-deposited),
        total-stx-allocated: (var-get total-stx-allocated),
        available-stx: (- (var-get total-stx-deposited) (var-get total-stx-allocated)),
        total-shares: (ft-get-supply long-token),
        next-project-id: (var-get next-project-id),
        protocol-active: (var-get protocol-active)
    })
)

;; Get current share price (STX per LONG token)
(define-read-only (get-share-price)
    (let
        (
            (total-supply (ft-get-supply long-token))
            (total-value (var-get total-stx-deposited))
        )
        (if (is-eq total-supply u0)
            (ok share-precision)
            (ok (/ (* total-value share-precision) total-supply))
        )
    )
)

;; Check protocol status
(define-read-only (is-protocol-active)
    (ok (var-get protocol-active))
)

;; Get minimum deposit amount
(define-read-only (get-minimum-deposit)
    (ok (var-get minimum-deposit))
)

;; private functions
;;

;; Calculate shares to mint based on deposit amount
(define-private (calculate-shares-to-mint (stx-amount uint))
    (let
        (
            (total-supply (ft-get-supply long-token))
            (total-value (var-get total-stx-deposited))
        )
        (if (is-eq total-supply u0)
            ;; Initial deposit: 1:1 ratio
            stx-amount
            ;; Subsequent deposits: proportional to current share price
            (/ (* stx-amount total-supply) total-value)
        )
    )
)

;; Calculate STX to withdraw based on shares burned
(define-private (calculate-stx-to-withdraw (shares uint))
    (let
        (
            (total-supply (ft-get-supply long-token))
            (total-value (var-get total-stx-deposited))
        )
        (if (is-eq total-supply u0)
            u0
            (/ (* shares total-value) total-supply)
        )
    )
)
