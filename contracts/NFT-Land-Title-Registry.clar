(define-non-fungible-token land-title uint)

(define-data-var contract-owner principal tx-sender)
(define-data-var next-title-id uint u1)

(define-map title-registry uint {
  owner: principal,
  property-address: (string-ascii 256),
  property-size: uint,
  registered-at: uint
})


(define-map disputes uint {
  title-id: uint,
  plaintiff: principal,
  defendant: principal,
  arbitrator: principal,
  escrow-amount: uint,
  status: (string-ascii 20),
  created-at: uint,
  timeout-at: uint
})

(define-data-var next-dispute-id uint u1)

(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-TITLE-NOT-FOUND (err u101))
(define-constant ERR-DISPUTE-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-DISPUTE-EXISTS (err u104))
(define-constant ERR-INVALID-STATUS (err u105))
(define-constant ERR-TIMEOUT-NOT-REACHED (err u106))
(define-constant ERR-ALREADY-RESOLVED (err u107))

(define-read-only (get-contract-owner)
  (var-get contract-owner))

(define-read-only (get-title-info (title-id uint))
  (map-get? title-registry title-id))

(define-read-only (get-title-owner (title-id uint))
  (match (nft-get-owner? land-title title-id)
    owner (some owner)
    none))

(define-read-only (get-dispute-info (dispute-id uint))
  (map-get? disputes dispute-id))

(define-public (register-title (property-address (string-ascii 256)) (property-size uint))
  (let ((title-id (var-get next-title-id))
        (current-height stacks-block-height))
    (try! (nft-mint? land-title title-id tx-sender))
    (map-set title-registry title-id {
      owner: tx-sender,
      property-address: property-address,
      property-size: property-size,
      registered-at: current-height
    })
    (var-set next-title-id (+ title-id u1))
    (ok title-id)))

(define-public (transfer-title (title-id uint) (new-owner principal))
  (let ((current-owner (unwrap! (nft-get-owner? land-title title-id) ERR-TITLE-NOT-FOUND)))
    (asserts! (is-eq current-owner tx-sender) ERR-NOT-AUTHORIZED)
    (try! (nft-transfer? land-title title-id tx-sender new-owner))
    (match (map-get? title-registry title-id)
      title-data (map-set title-registry title-id (merge title-data {owner: new-owner}))
      true)
    (ok true)))

(define-public (create-dispute (title-id uint) (arbitrator principal))
  (let ((dispute-id (var-get next-dispute-id))
        (current-height stacks-block-height)
        (timeout-height (+ current-height u144)))
    (asserts! (is-some (map-get? title-registry title-id)) ERR-TITLE-NOT-FOUND)
    (asserts! (>= (stx-get-balance tx-sender) u1000000) ERR-INSUFFICIENT-FUNDS)
    (try! (stx-transfer? u1000000 tx-sender (as-contract tx-sender)))
    (map-set disputes dispute-id {
      title-id: title-id,
      plaintiff: tx-sender,
      defendant: (unwrap! (nft-get-owner? land-title title-id) ERR-TITLE-NOT-FOUND),
      arbitrator: arbitrator,
      escrow-amount: u1000000,
      status: "pending",
      created-at: current-height,
      timeout-at: timeout-height
    })
    (var-set next-dispute-id (+ dispute-id u1))
    (ok dispute-id)))

(define-public (resolve-dispute (dispute-id uint) (winner principal))
  (let ((dispute (unwrap! (map-get? disputes dispute-id) ERR-DISPUTE-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get arbitrator dispute)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status dispute) "pending") ERR-ALREADY-RESOLVED)
    (let ((title-id (get title-id dispute))
          (escrow-amount (get escrow-amount dispute))
          (plaintiff (get plaintiff dispute))
          (defendant (get defendant dispute)))
      (if (is-eq winner plaintiff)
        (begin
          (try! (nft-transfer? land-title title-id defendant plaintiff))
          (match (map-get? title-registry title-id)
            title-data (map-set title-registry title-id (merge title-data {owner: plaintiff}))
            true)
          (try! (as-contract (stx-transfer? escrow-amount tx-sender plaintiff))))
        (try! (as-contract (stx-transfer? escrow-amount tx-sender defendant))))
      (map-set disputes dispute-id (merge dispute {status: "resolved"}))
      (ok true))))

(define-public (claim-timeout (dispute-id uint))
  (let ((dispute (unwrap! (map-get? disputes dispute-id) ERR-DISPUTE-NOT-FOUND))
        (current-height stacks-block-height))
    (asserts! (is-eq tx-sender (get defendant dispute)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status dispute) "pending") ERR-ALREADY-RESOLVED)
    (asserts! (>= current-height (get timeout-at dispute)) ERR-TIMEOUT-NOT-REACHED)
    (let ((escrow-amount (get escrow-amount dispute))
          (defendant (get defendant dispute)))
      (try! (as-contract (stx-transfer? escrow-amount tx-sender defendant)))
      (map-set disputes dispute-id (merge dispute {status: "timeout"}))
      (ok true))))

(define-public (update-arbitrator (dispute-id uint) (new-arbitrator principal))
  (let ((dispute (unwrap! (map-get? disputes dispute-id) ERR-DISPUTE-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get arbitrator dispute)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status dispute) "pending") ERR-ALREADY-RESOLVED)
    (map-set disputes dispute-id (merge dispute {arbitrator: new-arbitrator}))
    (ok true)))

(define-read-only (get-next-title-id)
  (var-get next-title-id))

(define-read-only (get-next-dispute-id)
  (var-get next-dispute-id))

(define-read-only (is-dispute-expired (dispute-id uint))
  (match (map-get? disputes dispute-id)
    dispute (>= stacks-block-height (get timeout-at dispute))
    false))


(define-map transfer-history
  {title-id: uint, transfer-index: uint}
  {
    from-owner: principal,
    to-owner: principal,
    transferred-at: uint,
    transfer-number: uint
  })

(define-map title-transfer-count uint uint)

(define-constant ERR-NO-TRANSFER-HISTORY (err u108))

(define-read-only (get-transfer-history (title-id uint) (transfer-index uint))
  (map-get? transfer-history {title-id: title-id, transfer-index: transfer-index}))

(define-read-only (get-total-transfers (title-id uint))
  (default-to u0 (map-get? title-transfer-count title-id)))

(define-read-only (get-latest-transfer (title-id uint))
  (let ((transfer-count (default-to u0 (map-get? title-transfer-count title-id))))
    (if (> transfer-count u0)
      (map-get? transfer-history {title-id: title-id, transfer-index: (- transfer-count u1)})
      none)))

(define-read-only (get-full-title-history (title-id uint))
  (ok {
    total-transfers: (default-to u0 (map-get? title-transfer-count title-id)),
    title-id: title-id
  }))

(define-read-only (verify-ownership-chain (title-id uint) (expected-owner principal))
  (match (get-latest-transfer title-id)
    latest-transfer (is-eq (get to-owner latest-transfer) expected-owner)
    false))


(define-map title-valuations
  {title-id: uint, valuation-index: uint}
  {
    appraised-value: uint,
    appraiser: principal,
    recorded-at: uint,
    notes: (string-ascii 100)
  })

(define-map title-valuation-count uint uint)

(define-constant ERR-INVALID-VALUATION (err u109))
(define-constant ERR-NOT-TITLE-OWNER (err u110))

(define-public (record-valuation (title-id uint) (appraised-value uint) (notes (string-ascii 100)))
  (let ((current-owner (unwrap! (nft-get-owner? land-title title-id) ERR-TITLE-NOT-FOUND))
        (valuation-count (default-to u0 (map-get? title-valuation-count title-id)))
        (current-height stacks-block-height))
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-TITLE-OWNER)
    (asserts! (> appraised-value u0) ERR-INVALID-VALUATION)
    (map-set title-valuations
      {title-id: title-id, valuation-index: valuation-count}
      {
        appraised-value: appraised-value,
        appraiser: tx-sender,
        recorded-at: current-height,
        notes: notes
      })
    (map-set title-valuation-count title-id (+ valuation-count u1))
    (ok valuation-count)))

(define-read-only (get-valuation (title-id uint) (valuation-index uint))
  (map-get? title-valuations {title-id: title-id, valuation-index: valuation-index}))

(define-read-only (get-total-valuations (title-id uint))
  (default-to u0 (map-get? title-valuation-count title-id)))

(define-read-only (get-latest-valuation (title-id uint))
  (let ((valuation-count (default-to u0 (map-get? title-valuation-count title-id))))
    (if (> valuation-count u0)
      (map-get? title-valuations {title-id: title-id, valuation-index: (- valuation-count u1)})
      none)))

(define-read-only (get-valuation-change (title-id uint))
  (let ((valuation-count (default-to u0 (map-get? title-valuation-count title-id))))
    (if (>= valuation-count u2)
      (let ((latest (unwrap-panic (map-get? title-valuations {title-id: title-id, valuation-index: (- valuation-count u1)})))
            (previous (unwrap-panic (map-get? title-valuations {title-id: title-id, valuation-index: (- valuation-count u2)}))))
        (ok {
          current-value: (get appraised-value latest),
          previous-value: (get appraised-value previous),
          absolute-change: (if (>= (get appraised-value latest) (get appraised-value previous))
                             (- (get appraised-value latest) (get appraised-value previous))
                             (- (get appraised-value previous) (get appraised-value latest)))
        }))
      ERR-INVALID-VALUATION)))

(define-read-only (get-valuation-summary (title-id uint))
  (ok {
    total-valuations: (default-to u0 (map-get? title-valuation-count title-id)),
    latest-valuation: (get-latest-valuation title-id),
    title-exists: (is-some (map-get? title-registry title-id))
  }))