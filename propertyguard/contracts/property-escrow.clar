;; PropertyGuard Escrow - Real Estate Escrow Contract
;; Secure escrow system for property transactions with milestone-based payments

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STATE (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-INVALID-INPUT (err u104))
(define-constant ERR-ALREADY-APPROVED (err u105))
(define-constant ERR-NOT-APPROVED (err u106))
(define-constant ERR-DEADLINE-PASSED (err u107))

;; Contract owner (title company/agent)
(define-data-var contract-owner principal tx-sender)

;; Transaction counter
(define-data-var transaction-counter uint u0)

;; Platform fee (in basis points, 100 = 1%)
(define-data-var platform-fee uint u100)

;; Constants
(define-constant MIN-DEPOSIT u100000) ;; Minimum deposit (100,000 microSTX)
(define-constant BASIS-POINTS u10000)
(define-constant INSPECTION-PERIOD u2016) ;; ~14 days in blocks
(define-constant CLOSING-PERIOD u4320) ;; ~30 days in blocks

;; Transaction states
(define-constant STATE-CREATED u1)
(define-constant STATE-DEPOSIT-MADE u2)
(define-constant STATE-INSPECTION-APPROVED u3)
(define-constant STATE-APPRAISAL-APPROVED u4)
(define-constant STATE-LOAN-APPROVED u5)
(define-constant STATE-READY-TO-CLOSE u6)
(define-constant STATE-CLOSED u7)
(define-constant STATE-CANCELLED u8)

;; Property transaction structure
(define-map property-transactions
  uint
  {
    buyer: principal,
    seller: principal,
    agent: principal,
    property-id: (string-ascii 50),
    purchase-price: uint,
    earnest-deposit: uint,
    closing-date: uint,
    state: uint,
    created-at: uint,
    inspection-approved: bool,
    appraisal-approved: bool,
    loan-approved: bool,
    buyer-signed: bool,
    seller-signed: bool
  }
)

;; User balances for escrow funds
(define-map escrow-balances principal uint)

;; Property details registry
(define-map properties
  (string-ascii 50)
  {
    address: (string-ascii 200),
    square-feet: uint,
    bedrooms: uint,
    bathrooms: uint,
    year-built: uint,
    listed-price: uint
  }
)

;; Input validation helpers
(define-private (is-valid-principal (account principal))
  (not (is-eq account 'SP000000000000000000002Q6VF78))
)

(define-private (is-valid-property-id (prop-id (string-ascii 50)))
  (and (> (len prop-id) u0) (<= (len prop-id) u50))
)

(define-private (is-valid-address (addr (string-ascii 200)))
  (and (> (len addr) u10) (<= (len addr) u200))
)

;; Get escrow balance
(define-read-only (get-escrow-balance (user principal))
  (default-to u0 (map-get? escrow-balances user))
)

;; Deposit funds for escrow
(define-public (deposit-funds (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-INPUT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set escrow-balances tx-sender (+ (get-escrow-balance tx-sender) amount))
    (ok true)
  )
)

;; Withdraw unused escrow funds
(define-public (withdraw-funds (amount uint))
  (let (
    (user-balance (get-escrow-balance tx-sender))
  )
    (asserts! (> amount u0) ERR-INVALID-INPUT)
    (asserts! (>= user-balance amount) ERR-INSUFFICIENT-FUNDS)
    (map-set escrow-balances tx-sender (- user-balance amount))
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    (ok true)
  )
)

;; Register property details
(define-public (register-property 
    (property-id (string-ascii 50))
    (address (string-ascii 200))
    (square-feet uint)
    (bedrooms uint)
    (bathrooms uint)
    (year-built uint)
    (listed-price uint))
  (begin
    (asserts! (is-valid-property-id property-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-address address) ERR-INVALID-INPUT)
    (asserts! (> square-feet u0) ERR-INVALID-INPUT)
    (asserts! (> listed-price u0) ERR-INVALID-INPUT)
    (asserts! (> year-built u1800) ERR-INVALID-INPUT)
    
    (map-set properties property-id {
      address: address,
      square-feet: square-feet,
      bedrooms: bedrooms,
      bathrooms: bathrooms,
      year-built: year-built,
      listed-price: listed-price
    })
    (ok true)
  )
)

;; Create property transaction
(define-public (create-transaction
    (seller principal)
    (agent principal)
    (property-id (string-ascii 50))
    (purchase-price uint)
    (earnest-deposit uint)
    (closing-days uint))
  (let (
    (transaction-id (+ (var-get transaction-counter) u1))
    (current-block block-height)
    (closing-date (+ current-block (* closing-days u144))) ;; Convert days to blocks
    (buyer-balance (get-escrow-balance tx-sender))
  )
    ;; Input validation
    (asserts! (is-valid-principal seller) ERR-INVALID-INPUT)
    (asserts! (is-valid-principal agent) ERR-INVALID-INPUT)
    (asserts! (is-valid-property-id property-id) ERR-INVALID-INPUT)
    (asserts! (>= purchase-price MIN-DEPOSIT) ERR-INVALID-INPUT)
    (asserts! (>= earnest-deposit MIN-DEPOSIT) ERR-INVALID-INPUT)
    (asserts! (and (> closing-days u0) (<= closing-days u90)) ERR-INVALID-INPUT)
    (asserts! (not (is-eq tx-sender seller)) ERR-INVALID-INPUT)
    (asserts! (>= buyer-balance earnest-deposit) ERR-INSUFFICIENT-FUNDS)
    
    ;; Deduct earnest money from buyer
    (map-set escrow-balances tx-sender (- buyer-balance earnest-deposit))
    
    (map-set property-transactions transaction-id {
      buyer: tx-sender,
      seller: seller,
      agent: agent,
      property-id: property-id,
      purchase-price: purchase-price,
      earnest-deposit: earnest-deposit,
      closing-date: closing-date,
      state: STATE-DEPOSIT-MADE,
      created-at: current-block,
      inspection-approved: false,
      appraisal-approved: false,
      loan-approved: false,
      buyer-signed: false,
      seller-signed: false
    })
    (var-set transaction-counter transaction-id)
    (ok transaction-id)
  )
)

;; Approve inspection (agent or buyer)
(define-public (approve-inspection (transaction-id uint))
  (let (
    (transaction (unwrap! (map-get? property-transactions transaction-id) ERR-NOT-FOUND))
  )
    (asserts! (or (is-eq tx-sender (get buyer transaction))
                  (is-eq tx-sender (get agent transaction))) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get state transaction) STATE-DEPOSIT-MADE) ERR-INVALID-STATE)
    (asserts! (not (get inspection-approved transaction)) ERR-ALREADY-APPROVED)
    (asserts! (<= block-height (+ (get created-at transaction) INSPECTION-PERIOD)) ERR-DEADLINE-PASSED)
    
    (map-set property-transactions transaction-id 
             (merge transaction { 
               inspection-approved: true,
               state: STATE-INSPECTION-APPROVED 
             }))
    (ok true)
  )
)

;; Approve appraisal (agent only)
(define-public (approve-appraisal (transaction-id uint) (appraised-value uint))
  (let (
    (transaction (unwrap! (map-get? property-transactions transaction-id) ERR-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get agent transaction)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get state transaction) STATE-INSPECTION-APPROVED) ERR-INVALID-STATE)
    (asserts! (>= appraised-value (get purchase-price transaction)) ERR-INVALID-INPUT)
    
    (map-set property-transactions transaction-id 
             (merge transaction { 
               appraisal-approved: true,
               state: STATE-APPRAISAL-APPROVED 
             }))
    (ok true)
  )
)

;; Approve loan (buyer confirms financing)
(define-public (approve-loan (transaction-id uint))
  (let (
    (transaction (unwrap! (map-get? property-transactions transaction-id) ERR-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get buyer transaction)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get state transaction) STATE-APPRAISAL-APPROVED) ERR-INVALID-STATE)
    
    (map-set property-transactions transaction-id 
             (merge transaction { 
               loan-approved: true,
               state: STATE-LOAN-APPROVED 
             }))
    (ok true)
  )
)

;; Sign closing documents
(define-public (sign-closing (transaction-id uint))
  (let (
    (transaction (unwrap! (map-get? property-transactions transaction-id) ERR-NOT-FOUND))
    (is-buyer (is-eq tx-sender (get buyer transaction)))
    (is-seller (is-eq tx-sender (get seller transaction)))
  )
    (asserts! (or is-buyer is-seller) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get state transaction) STATE-LOAN-APPROVED) ERR-INVALID-STATE)
    
    (let (
      (updated-transaction (if is-buyer
        (merge transaction { buyer-signed: true })
        (merge transaction { seller-signed: true })))
    )
      (map-set property-transactions transaction-id updated-transaction)
      
      ;; Check if both parties signed
      (if (and (get buyer-signed updated-transaction) (get seller-signed updated-transaction))
        (map-set property-transactions transaction-id 
                 (merge updated-transaction { state: STATE-READY-TO-CLOSE }))
        true)
      (ok true)
    )
  )
)

;; Close transaction (agent executes)
(define-public (close-transaction (transaction-id uint))
  (let (
    (transaction (unwrap! (map-get? property-transactions transaction-id) ERR-NOT-FOUND))
    (platform-fee-amount (/ (* (get purchase-price transaction) (var-get platform-fee)) BASIS-POINTS))
    (agent-commission (/ (* (get purchase-price transaction) u600) BASIS-POINTS)) ;; 6% commission
    (seller-proceeds (- (- (get purchase-price transaction) platform-fee-amount) agent-commission))
  )
    (asserts! (is-eq tx-sender (get agent transaction)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get state transaction) STATE-READY-TO-CLOSE) ERR-INVALID-STATE)
    (asserts! (<= block-height (get closing-date transaction)) ERR-DEADLINE-PASSED)
    
    ;; Distribute funds
    (map-set escrow-balances (get seller transaction)
             (+ (get-escrow-balance (get seller transaction)) seller-proceeds))
    (map-set escrow-balances (get agent transaction)
             (+ (get-escrow-balance (get agent transaction)) agent-commission))
    (map-set escrow-balances (var-get contract-owner)
             (+ (get-escrow-balance (var-get contract-owner)) platform-fee-amount))
    
    ;; Update transaction state
    (map-set property-transactions transaction-id (merge transaction { state: STATE-CLOSED }))
    (ok true)
  )
)

;; Cancel transaction (buyer can cancel before closing)
(define-public (cancel-transaction (transaction-id uint))
  (let (
    (transaction (unwrap! (map-get? property-transactions transaction-id) ERR-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get buyer transaction)) ERR-UNAUTHORIZED)
    (asserts! (< (get state transaction) STATE-READY-TO-CLOSE) ERR-INVALID-STATE)
    
    ;; Refund earnest money to buyer
    (map-set escrow-balances tx-sender 
             (+ (get-escrow-balance tx-sender) (get earnest-deposit transaction)))
    
    (map-set property-transactions transaction-id (merge transaction { state: STATE-CANCELLED }))
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-transaction (transaction-id uint))
  (map-get? property-transactions transaction-id)
)

(define-read-only (get-property (property-id (string-ascii 50)))
  (map-get? properties property-id)
)

(define-read-only (get-transaction-count)
  (var-get transaction-counter)
)

;; Admin functions
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-UNAUTHORIZED)
    (asserts! (<= new-fee u500) ERR-INVALID-INPUT) ;; Max 5%
    (var-set platform-fee new-fee)
    (ok true)
  )
)
