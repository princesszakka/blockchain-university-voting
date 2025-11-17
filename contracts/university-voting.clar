;; title: university-voting
;; version: 1.0.0
;; summary: Decentralized university voting system for student leadership and policy decisions
;; description: Enables transparent on-chain voting for university elections and referendums

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-voted (err u103))
(define-constant err-not-registered (err u104))
(define-constant err-election-not-active (err u105))
(define-constant err-election-ended (err u106))
(define-constant err-election-not-ended (err u107))
(define-constant err-invalid-candidate (err u108))
(define-constant err-already-registered (err u109))
(define-constant err-already-finalized (err u110))
(define-constant err-invalid-election-type (err u111))
(define-constant err-election-not-started (err u112))

;; Election types
(define-constant election-type-candidate u1)
(define-constant election-type-referendum u2)

;; Data Variables
(define-data-var election-nonce uint u0)
(define-data-var admin-address principal contract-owner)

;; Data Maps

;; Election details storage
(define-map elections
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    election-type: uint,
    start-block: uint,
    end-block: uint,
    total-votes: uint,
    is-finalized: bool,
    winner: (optional uint),
    created-by: principal
  }
)

;; Candidate/Option information for each election
(define-map election-options
  { election-id: uint, option-id: uint }
  {
    name: (string-ascii 100),
    description: (string-ascii 200),
    vote-count: uint
  }
)

;; Track number of options per election
(define-map election-option-count
  uint
  uint
)

;; Voter registration per election
(define-map voter-registration
  { election-id: uint, voter: principal }
  {
    is-registered: bool,
    has-voted: bool,
    registration-block: uint
  }
)

;; Ballot records - track which option a voter chose
(define-map ballots
  { election-id: uint, voter: principal }
  uint
)

;; Election statistics
(define-map election-stats
  uint
  {
    registered-voters: uint,
    total-ballots-cast: uint
  }
)

;; Private Functions

(define-private (is-admin (caller principal))
  (is-eq caller (var-get admin-address))
)

(define-private (is-election-active (election-id uint))
  (let
    (
      (election (unwrap! (map-get? elections election-id) false))
    )
    (and
      (>= stacks-block-height (get start-block election))
      (<= stacks-block-height (get end-block election))
      (not (get is-finalized election))
    )
  )
)

(define-private (is-election-ended (election-id uint))
  (let
    (
      (election (unwrap! (map-get? elections election-id) false))
    )
    (> stacks-block-height (get end-block election))
  )
)

(define-private (is-election-started (election-id uint))
  (let
    (
      (election (unwrap! (map-get? elections election-id) false))
    )
    (>= stacks-block-height (get start-block election))
  )
)

(define-private (increment-option-votes (election-id uint) (option-id uint))
  (let
    (
      (option-data (unwrap! (map-get? election-options { election-id: election-id, option-id: option-id }) false))
      (current-votes (get vote-count option-data))
    )
    (map-set election-options
      { election-id: election-id, option-id: option-id }
      (merge option-data { vote-count: (+ current-votes u1) })
    )
    true
  )
)

(define-private (calculate-winner (election-id uint))
  (let
    (
      (option-count (default-to u0 (map-get? election-option-count election-id)))
    )
    (if (> option-count u0)
      (some (fold find-max-votes (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) { election-id: election-id, max-votes: u0, winner-id: u0 }))
      none
    )
  )
)

(define-private (find-max-votes (option-id uint) (state { election-id: uint, max-votes: uint, winner-id: uint }))
  (let
    (
      (election-id (get election-id state))
      (current-max (get max-votes state))
      (option-data (map-get? election-options { election-id: election-id, option-id: option-id }))
    )
    (match option-data
      option
      (let
        (
          (vote-count (get vote-count option))
        )
        (if (> vote-count current-max)
          { election-id: election-id, max-votes: vote-count, winner-id: option-id }
          state
        )
      )
      state
    )
  )
)

;; Public Functions

;; Helper to process and store election options
(define-private (store-option (item { name: (string-ascii 100), desc: (string-ascii 200), eid: uint, oid: uint }))
  (begin
    (map-set election-options
      { election-id: (get eid item), option-id: (get oid item) }
      {
        name: (get name item),
        description: (get desc item),
        vote-count: u0
      }
    )
    true
  )
)

;; Create a new election
(define-public (create-election
  (title (string-ascii 100))
  (description (string-ascii 500))
  (election-type uint)
  (start-block uint)
  (end-block uint)
  (option-names (list 10 (string-ascii 100)))
  (option-descriptions (list 10 (string-ascii 200)))
  )
  (let
    (
      (election-id (+ (var-get election-nonce) u1))
      (caller tx-sender)
      (num-options (len option-names))
    )
    (asserts! (is-admin caller) err-owner-only)
    (asserts! (or (is-eq election-type election-type-candidate) (is-eq election-type election-type-referendum)) err-invalid-election-type)
    (asserts! (> end-block start-block) err-invalid-election-type)
    (asserts! (> start-block stacks-block-height) err-invalid-election-type)
    (asserts! (> num-options u0) err-invalid-election-type)
    
    ;; Create election
    (map-set elections
      election-id
      {
        title: title,
        description: description,
        election-type: election-type,
        start-block: start-block,
        end-block: end-block,
        total-votes: u0,
        is-finalized: false,
        winner: none,
        created-by: caller
      }
    )
    
    ;; Initialize stats
    (map-set election-stats
      election-id
      {
        registered-voters: u0,
        total-ballots-cast: u0
      }
    )
    
    ;; Store option count
    (map-set election-option-count election-id num-options)
    
    ;; Add options manually by processing the lists
    (if (> num-options u0)
      (map-set election-options { election-id: election-id, option-id: u1 }
        { name: (unwrap-panic (element-at option-names u0)), description: (default-to "" (element-at option-descriptions u0)), vote-count: u0 }) true)
    (if (> num-options u1)
      (map-set election-options { election-id: election-id, option-id: u2 }
        { name: (unwrap-panic (element-at option-names u1)), description: (default-to "" (element-at option-descriptions u1)), vote-count: u0 }) true)
    (if (> num-options u2)
      (map-set election-options { election-id: election-id, option-id: u3 }
        { name: (unwrap-panic (element-at option-names u2)), description: (default-to "" (element-at option-descriptions u2)), vote-count: u0 }) true)
    (if (> num-options u3)
      (map-set election-options { election-id: election-id, option-id: u4 }
        { name: (unwrap-panic (element-at option-names u3)), description: (default-to "" (element-at option-descriptions u3)), vote-count: u0 }) true)
    (if (> num-options u4)
      (map-set election-options { election-id: election-id, option-id: u5 }
        { name: (unwrap-panic (element-at option-names u4)), description: (default-to "" (element-at option-descriptions u4)), vote-count: u0 }) true)
    (if (> num-options u5)
      (map-set election-options { election-id: election-id, option-id: u6 }
        { name: (unwrap-panic (element-at option-names u5)), description: (default-to "" (element-at option-descriptions u5)), vote-count: u0 }) true)
    (if (> num-options u6)
      (map-set election-options { election-id: election-id, option-id: u7 }
        { name: (unwrap-panic (element-at option-names u6)), description: (default-to "" (element-at option-descriptions u6)), vote-count: u0 }) true)
    (if (> num-options u7)
      (map-set election-options { election-id: election-id, option-id: u8 }
        { name: (unwrap-panic (element-at option-names u7)), description: (default-to "" (element-at option-descriptions u7)), vote-count: u0 }) true)
    (if (> num-options u8)
      (map-set election-options { election-id: election-id, option-id: u9 }
        { name: (unwrap-panic (element-at option-names u8)), description: (default-to "" (element-at option-descriptions u8)), vote-count: u0 }) true)
    (if (> num-options u9)
      (map-set election-options { election-id: election-id, option-id: u10 }
        { name: (unwrap-panic (element-at option-names u9)), description: (default-to "" (element-at option-descriptions u9)), vote-count: u0 }) true)
    
    (var-set election-nonce election-id)
    (ok election-id)
  )
)

;; Register a voter for an election
(define-public (register-voter (election-id uint) (voter principal))
  (let
    (
      (caller tx-sender)
      (election (unwrap! (map-get? elections election-id) err-not-found))
      (existing-registration (map-get? voter-registration { election-id: election-id, voter: voter }))
      (stats (unwrap! (map-get? election-stats election-id) err-not-found))
    )
    (asserts! (is-admin caller) err-owner-only)
    (asserts! (is-none existing-registration) err-already-registered)
    (asserts! (not (is-election-started election-id)) err-election-not-active)
    
    ;; Register voter
    (map-set voter-registration
      { election-id: election-id, voter: voter }
      {
        is-registered: true,
        has-voted: false,
        registration-block: stacks-block-height
      }
    )
    
    ;; Update stats
    (map-set election-stats
      election-id
      (merge stats { registered-voters: (+ (get registered-voters stats) u1) })
    )
    
    (ok true)
  )
)

;; Cast a vote
(define-public (cast-vote (election-id uint) (option-id uint))
  (let
    (
      (caller tx-sender)
      (election (unwrap! (map-get? elections election-id) err-not-found))
      (registration (unwrap! (map-get? voter-registration { election-id: election-id, voter: caller }) err-not-registered))
      (option (unwrap! (map-get? election-options { election-id: election-id, option-id: option-id }) err-invalid-candidate))
      (stats (unwrap! (map-get? election-stats election-id) err-not-found))
    )
    (asserts! (get is-registered registration) err-not-registered)
    (asserts! (not (get has-voted registration)) err-already-voted)
    (asserts! (is-election-active election-id) err-election-not-active)
    
    ;; Record vote
    (map-set ballots
      { election-id: election-id, voter: caller }
      option-id
    )
    
    ;; Update voter status
    (map-set voter-registration
      { election-id: election-id, voter: caller }
      (merge registration { has-voted: true })
    )
    
    ;; Increment vote count for option
    (asserts! (increment-option-votes election-id option-id) err-not-found)
    
    ;; Update election total votes
    (map-set elections
      election-id
      (merge election { total-votes: (+ (get total-votes election) u1) })
    )
    
    ;; Update stats
    (map-set election-stats
      election-id
      (merge stats { total-ballots-cast: (+ (get total-ballots-cast stats) u1) })
    )
    
    (ok true)
  )
)

;; Finalize election and determine winner
(define-public (finalize-election (election-id uint))
  (let
    (
      (caller tx-sender)
      (election (unwrap! (map-get? elections election-id) err-not-found))
      (winner-result (calculate-winner election-id))
    )
    (asserts! (is-admin caller) err-owner-only)
    (asserts! (is-election-ended election-id) err-election-not-ended)
    (asserts! (not (get is-finalized election)) err-already-finalized)
    
    ;; Finalize election with winner
    (map-set elections
      election-id
      (merge election {
        is-finalized: true,
        winner: (if (is-some winner-result)
          (some (get winner-id (unwrap-panic winner-result)))
          none
        )
      })
    )
    
    (ok true)
  )
)

;; Change admin (only current admin)
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-admin tx-sender) err-owner-only)
    (var-set admin-address new-admin)
    (ok true)
  )
)

;; Read-Only Functions

;; Get election details
(define-read-only (get-election-details (election-id uint))
  (ok (unwrap! (map-get? elections election-id) err-not-found))
)

;; Get option details
(define-read-only (get-option-details (election-id uint) (option-id uint))
  (ok (unwrap! (map-get? election-options { election-id: election-id, option-id: option-id }) err-not-found))
)

;; Get voter status
(define-read-only (get-voter-status (election-id uint) (voter principal))
  (ok (unwrap! (map-get? voter-registration { election-id: election-id, voter: voter }) err-not-registered))
)

;; Get election statistics
(define-read-only (get-election-stats (election-id uint))
  (ok (unwrap! (map-get? election-stats election-id) err-not-found))
)

;; Check if voter has voted
(define-read-only (has-voter-voted (election-id uint) (voter principal))
  (match (map-get? voter-registration { election-id: election-id, voter: voter })
    registration (ok (get has-voted registration))
    err-not-registered
  )
)

;; Get vote count for specific option
(define-read-only (get-vote-count (election-id uint) (option-id uint))
  (match (map-get? election-options { election-id: election-id, option-id: option-id })
    option (ok (get vote-count option))
    err-not-found
  )
)

;; Get current election nonce
(define-read-only (get-election-count)
  (ok (var-get election-nonce))
)

;; Get admin address
(define-read-only (get-admin)
  (ok (var-get admin-address))
)

;; Check if election is active
(define-read-only (check-election-active (election-id uint))
  (ok (is-election-active election-id))
)

;; Get ballot (what a voter voted for)
(define-read-only (get-ballot (election-id uint) (voter principal))
  (ok (map-get? ballots { election-id: election-id, voter: voter }))
)

;; Get number of options in election
(define-read-only (get-option-count (election-id uint))
  (ok (default-to u0 (map-get? election-option-count election-id)))
)

