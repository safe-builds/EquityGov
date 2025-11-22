;; title: EquityGov
;; version: 1.0.0
;; summary: Blockchain governance contract for shareholder proposals and board nominations
;; description: Features token-weighted voting and multi-sig execution for corporate resolutions

;; traits
;;

;; token definitions
;;

;; constants
;;

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-PROPOSAL-EXPIRED (err u102))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-INSUFFICIENT-VOTES (err u105))
(define-constant ERR-ALREADY-EXECUTED (err u106))
(define-constant ERR-NOMINATION-NOT-FOUND (err u107))
(define-constant ERR-INVALID-SIGNATURE (err u108))
(define-constant ERR-INSUFFICIENT-SIGNERS (err u109))
(define-constant ERR-ALREADY-SIGNED (err u110))
(define-constant ERR-INVALID-VOTING-POWER (err u111))

;; Governance parameters
(define-constant PROPOSAL-DURATION u144) ;; ~1 day in blocks (10 min blocks)
(define-constant QUORUM-PERCENTAGE u20) ;; 20% quorum required
(define-constant APPROVAL-THRESHOLD u51) ;; 51% approval required
(define-constant MIN-SIGNATURES u3) ;; Minimum signatures for multi-sig execution

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; data vars
;;

(define-data-var proposal-nonce uint u0)
(define-data-var nomination-nonce uint u0)
(define-data-var total-voting-power uint u0)

;; data maps
;;

;; Shareholder voting power (token balance)
(define-map shareholder-power
    principal
    uint
)

;; Multi-sig authorized signers
(define-map authorized-signers
    principal
    bool
)

;; Proposal structure
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: (string-ascii 20), ;; "resolution" or "board-nomination"
        nominee: (optional principal), ;; For board nominations
        start-block: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        executed: bool,
        execution-approved: bool
    }
)

;; Track voter participation per proposal
(define-map proposal-votes
    {proposal-id: uint, voter: principal}
    {vote: bool, power: uint} ;; true = for, false = against
)

;; Board nominations
(define-map nominations
    uint
    {
        nominee: principal,
        nominated-by: principal,
        proposal-id: uint,
        approved: bool,
        term-start: uint,
        term-end: uint
    }
)

;; Multi-sig execution tracking
(define-map execution-signatures
    {proposal-id: uint, signer: principal}
    bool
)

(define-map execution-signature-count
    uint
    uint
)

;; Board members
(define-map board-members
    principal
    {
        active: bool,
        term-start: uint,
        term-end: uint
    }
)

;; public functions
;;

;; Initialize contract with voting power distribution
(define-public (initialize-shareholder (shareholder principal) (voting-power uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> voting-power u0) ERR-INVALID-VOTING-POWER)

        (map-set shareholder-power shareholder voting-power)
        (var-set total-voting-power (+ (var-get total-voting-power) voting-power))
        (ok true)
    )
)

;; Update shareholder voting power
(define-public (update-voting-power (shareholder principal) (new-power uint))
    (let
        (
            (current-power (default-to u0 (map-get? shareholder-power shareholder)))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

        ;; Adjust total voting power
        (var-set total-voting-power
            (+ (- (var-get total-voting-power) current-power) new-power))

        (map-set shareholder-power shareholder new-power)
        (ok true)
    )
)

;; Add authorized signer for multi-sig
(define-public (add-authorized-signer (signer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set authorized-signers signer true)
        (ok true)
    )
)

;; Remove authorized signer
(define-public (remove-authorized-signer (signer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-delete authorized-signers signer)
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type (string-ascii 20))
    (nominee (optional principal))
)
    (let
        (
            (proposal-id (var-get proposal-nonce))
            (voter-power (default-to u0 (map-get? shareholder-power tx-sender)))
        )
        ;; Only shareholders can create proposals
        (asserts! (> voter-power u0) ERR-NOT-AUTHORIZED)

        (map-set proposals proposal-id
            {
                proposer: tx-sender,
                title: title,
                description: description,
                proposal-type: proposal-type,
                nominee: nominee,
                start-block: stacks-block-height,
                end-block: (+ stacks-block-height PROPOSAL-DURATION),
                votes-for: u0,
                votes-against: u0,
                executed: false,
                execution-approved: false
            }
        )

        (var-set proposal-nonce (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (voter-power (default-to u0 (map-get? shareholder-power tx-sender)))
            (current-votes-for (get votes-for proposal))
            (current-votes-against (get votes-against proposal))
        )
        ;; Validations
        (asserts! (> voter-power u0) ERR-NOT-AUTHORIZED)
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        (asserts! (is-none (map-get? proposal-votes {proposal-id: proposal-id, voter: tx-sender}))
            ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set proposal-votes
            {proposal-id: proposal-id, voter: tx-sender}
            {vote: vote-for, power: voter-power}
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ current-votes-for voter-power)
                    current-votes-for),
                votes-against: (if vote-for
                    current-votes-against
                    (+ current-votes-against voter-power))
            })
        )

        (ok true)
    )
)

;; Check if proposal meets quorum and approval threshold
(define-public (finalize-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (total-power (var-get total-voting-power))
            (quorum-met (>= (* total-votes u100) (* total-power QUORUM-PERCENTAGE)))
            (approval-met (and
                (> total-votes u0)
                (>= (* (get votes-for proposal) u100) (* total-votes APPROVAL-THRESHOLD))
            ))
        )
        ;; Validations
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-NOT-ACTIVE)
        (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)

        ;; Update proposal status
        (map-set proposals proposal-id
            (merge proposal {
                execution-approved: (and quorum-met approval-met),
                executed: true
            })
        )

        ;; If board nomination and approved, create nomination record
        (if (and
                (and quorum-met approval-met)
                (is-eq (get proposal-type proposal) "board-nomination")
                (is-some (get nominee proposal)))
            (create-board-nomination proposal-id (unwrap-panic (get nominee proposal)))
            (ok true)
        )
    )
)

;; Multi-sig execution: sign proposal for execution
(define-public (sign-execution (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (is-authorized (default-to false (map-get? authorized-signers tx-sender)))
            (already-signed (default-to false
                (map-get? execution-signatures {proposal-id: proposal-id, signer: tx-sender})))
            (current-sig-count (default-to u0 (map-get? execution-signature-count proposal-id)))
        )
        ;; Validations
        (asserts! is-authorized ERR-NOT-AUTHORIZED)
        (asserts! (get execution-approved proposal) ERR-INSUFFICIENT-VOTES)
        (asserts! (not already-signed) ERR-ALREADY-SIGNED)

        ;; Record signature
        (map-set execution-signatures
            {proposal-id: proposal-id, signer: tx-sender}
            true
        )

        (map-set execution-signature-count proposal-id (+ current-sig-count u1))

        ;; Check if minimum signatures reached
        (if (>= (+ current-sig-count u1) MIN-SIGNATURES)
            (execute-proposal proposal-id)
            (ok true)
        )
    )
)

;; Execute proposal after multi-sig approval
(define-private (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (sig-count (default-to u0 (map-get? execution-signature-count proposal-id)))
        )
        (asserts! (>= sig-count MIN-SIGNATURES) ERR-INSUFFICIENT-SIGNERS)
        (asserts! (get execution-approved proposal) ERR-INSUFFICIENT-VOTES)

        ;; Proposal is now fully executed with multi-sig approval
        (ok true)
    )
)

;; Create board nomination record
(define-private (create-board-nomination (proposal-id uint) (nominee principal))
    (let
        (
            (nomination-id (var-get nomination-nonce))
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (term-start (+ stacks-block-height u144)) ;; Start ~1 day after approval
            (term-end (+ term-start u52560)) ;; ~1 year term (365 days)
        )
        (map-set nominations nomination-id
            {
                nominee: nominee,
                nominated-by: (get proposer proposal),
                proposal-id: proposal-id,
                approved: true,
                term-start: term-start,
                term-end: term-end
            }
        )

        (map-set board-members nominee
            {
                active: true,
                term-start: term-start,
                term-end: term-end
            }
        )

        (var-set nomination-nonce (+ nomination-id u1))
        (ok true)
    )
)

;; Remove board member
(define-public (remove-board-member (member principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-delete board-members member)
        (ok true)
    )
)

;; read only functions
;;

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get voter's voting power
(define-read-only (get-voting-power (shareholder principal))
    (default-to u0 (map-get? shareholder-power shareholder))
)

;; Get total voting power
(define-read-only (get-total-voting-power)
    (ok (var-get total-voting-power))
)

;; Check if address is authorized signer
(define-read-only (is-authorized-signer (signer principal))
    (default-to false (map-get? authorized-signers signer))
)

;; Get vote for a specific voter on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? proposal-votes {proposal-id: proposal-id, voter: voter})
)

;; Get nomination details
(define-read-only (get-nomination (nomination-id uint))
    (map-get? nominations nomination-id)
)

;; Check if principal is active board member
(define-read-only (is-board-member (member principal))
    (match (map-get? board-members member)
        board-info (and
            (get active board-info)
            (<= (get term-start board-info) stacks-block-height)
            (> (get term-end board-info) stacks-block-height)
        )
        false
    )
)

;; Get board member details
(define-read-only (get-board-member (member principal))
    (map-get? board-members member)
)

;; Get execution signature count
(define-read-only (get-signature-count (proposal-id uint))
    (default-to u0 (map-get? execution-signature-count proposal-id))
)

;; Check if signer has signed a proposal
(define-read-only (has-signed (proposal-id uint) (signer principal))
    (default-to false (map-get? execution-signatures {proposal-id: proposal-id, signer: signer}))
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
    (ok (var-get proposal-nonce))
)

;; Get current nomination nonce
(define-read-only (get-nomination-nonce)
    (ok (var-get nomination-nonce))
)

;; Calculate if proposal has reached quorum
(define-read-only (check-quorum (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (let
                (
                    (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
                    (total-power (var-get total-voting-power))
                )
                (ok (>= (* total-votes u100) (* total-power QUORUM-PERCENTAGE)))
            )
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; Calculate if proposal has met approval threshold
(define-read-only (check-approval (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (let
                (
                    (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
                )
                (ok (and
                    (> total-votes u0)
                    (>= (* (get votes-for proposal) u100) (* total-votes APPROVAL-THRESHOLD))
                ))
            )
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; private functions
;;
