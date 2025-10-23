;; ------------------------------------------------------------
;; community-fund.clar
;; Purpose: Decentralized community treasury for collecting STX
;;          and funding approved community proposals.
;; Language: Clarity
;; Network: Stacks Blockchain
;; ------------------------------------------------------------

;; ------------------------------------------------------------
;; SECTION 1: DATA DEFINITIONS
;; ------------------------------------------------------------

(define-data-var admin principal tx-sender)
(define-data-var proposal-count uint u0)
(define-data-var total-funds uint u0)

;; Map of proposals: each has an id, title, description, amount requested, and vote stats
(define-map proposals
  { id: uint }
  {
   creator: principal,
   title: (string-ascii 128),
   description: (string-ascii 512),
   amount-requested: uint,
   votes-for: uint,
   votes-against: uint,
   active: bool
  }
)

;; Track voters per proposal
(define-map votes
  { proposal-id: uint, voter: principal }
  { voted: bool }
)

;; ------------------------------------------------------------
;; SECTION 2: ERROR CODES
;; ------------------------------------------------------------

(define-constant ERR-NOT-ADMIN (err u401))
(define-constant ERR-NO-PROPOSAL (err u404))
(define-constant ERR-ALREADY-VOTED (err u405))
(define-constant ERR-PROPOSAL-INACTIVE (err u406))
(define-constant ERR-INSUFFICIENT-FUNDS (err u407))
(define-constant ERR-INVALID-AMOUNT (err u400))

;; ------------------------------------------------------------
;; SECTION 3: PUBLIC FUNCTIONS
;; ------------------------------------------------------------

;; 3.1 Deposit STX into the community fund
;; Fixed to accept amount parameter and use stx-transfer? properly
(define-public (deposit-funds (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-funds (+ (var-get total-funds) amount))
    (print { event: "funds-deposited", sender: tx-sender, amount: amount })
    (ok { from: tx-sender, amount: amount, total-funds: (var-get total-funds) })
  )
)

;; 3.2 Create a funding proposal
;; Replaced emit-event with print
(define-public (create-proposal (title (string-ascii 128)) (description (string-ascii 512)) (amount-requested uint))
  (let ((next-id (+ (var-get proposal-count) u1)))
    (begin
      (map-set proposals { id: next-id }
        {
         creator: tx-sender,
         title: title,
         description: description,
         amount-requested: amount-requested,
         votes-for: u0,
         votes-against: u0,
         active: true
        })
      (var-set proposal-count next-id)
      (print { event: "proposal-created", id: next-id, creator: tx-sender })
      (ok { proposal-id: next-id, title: title, amount-requested: amount-requested })
    )
  )
)

;; 3.3 Cast a vote on a proposal
;; Replaced emit-event with print and fixed map syntax
(define-public (cast-vote (proposal-id uint) (vote-for bool))
  (match (map-get? proposals { id: proposal-id })
    proposal
      (if (get active proposal)
          (let ((existing (map-get? votes { proposal-id: proposal-id, voter: tx-sender })))
            (if (is-some existing)
                ERR-ALREADY-VOTED
                (begin
                  (map-set votes { proposal-id: proposal-id, voter: tx-sender } { voted: true })
                  (if vote-for
                      (map-set proposals { id: proposal-id }
                        (merge proposal { votes-for: (+ (get votes-for proposal) u1) }))
                      (map-set proposals { id: proposal-id }
                        (merge proposal { votes-against: (+ (get votes-against proposal) u1) })))
                  (print { event: "vote-cast", proposal-id: proposal-id, voter: tx-sender, vote-for: vote-for })
                  (ok { proposal-id: proposal-id, vote-for: vote-for })
                )
            )
          )
          ERR-PROPOSAL-INACTIVE)
    ERR-NO-PROPOSAL)
)

;; 3.4 Disburse funds to proposal creator (Admin only)
;; Replaced emit-event with print and fixed stx-transfer? syntax
(define-public (disburse-funds (proposal-id uint))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-ADMIN)
    (match (map-get? proposals { id: proposal-id })
      proposal
        (let ((amount (get amount-requested proposal)))
          (asserts! (>= (var-get total-funds) amount) ERR-INSUFFICIENT-FUNDS)
          (try! (as-contract (stx-transfer? amount tx-sender (get creator proposal))))
          (var-set total-funds (- (var-get total-funds) amount))
          (print { event: "funds-disbursed", proposal-id: proposal-id, recipient: (get creator proposal), amount: amount })
          (ok { proposal-id: proposal-id, amount: amount, recipient: (get creator proposal) })
        )
      ERR-NO-PROPOSAL)
  )
)

;; ------------------------------------------------------------
;; SECTION 4: READ-ONLY FUNCTIONS
;; ------------------------------------------------------------

;; 4.1 Get total balance of community fund
(define-read-only (get-total-funds)
  (ok (var-get total-funds))
)

;; 4.2 Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (match (map-get? proposals { id: proposal-id })
    proposal
      (ok {
        id: proposal-id,
        creator: (get creator proposal),
        title: (get title proposal),
        description: (get description proposal),
        amount-requested: (get amount-requested proposal),
        votes-for: (get votes-for proposal),
        votes-against: (get votes-against proposal),
        active: (get active proposal)
      })
    ERR-NO-PROPOSAL)
)

;; 4.3 Get number of proposals created
(define-read-only (get-total-proposals)
  (ok (var-get proposal-count))
)
