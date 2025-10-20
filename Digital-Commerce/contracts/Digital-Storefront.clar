;; title: digital-content-marketplace
;; version: 1.0.1
;; summary: A decentralized marketplace for digital content with subscription-based access and license management
;; description: This smart contract enables creators to monetize digital content through direct purchases and subscription models. 
;; It supports premium content gating, NFT-based license ownership, automated revenue distribution between platform and creators,
;; and flexible subscription management. Content licenses are issued as non-fungible tokens providing proof of ownership.

(define-constant contract-owner tx-sender)

(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-CONTENT-NOT-FOUND (err u101))
(define-constant ERR-SUBSCRIPTION-REQUIRED (err u102))
(define-constant ERR-OWNER-ONLY (err u103))
(define-constant ERR-INVALID-SHARE-PERCENTAGE (err u104))
(define-constant ERR-INVALID-PRICE (err u105))
(define-constant ERR-INVALID-DURATION (err u106))
(define-constant ERR-OVERFLOW-ERROR (err u107))
(define-constant ERR-INVALID-CONTENT-ID (err u108))
(define-constant ERR-INVALID-ADDRESS (err u109))

(define-constant platform-fee-percentage u20)
(define-constant creator-fee-percentage u80)
(define-constant subscription-cost-per-unit u10)
(define-constant blocks-per-time-unit u144)
(define-constant max-content-price u1000000000)
(define-constant max-subscription-duration u365)

(define-fungible-token content-token)

(define-non-fungible-token content-license {content-id: uint, user: principal})

(define-data-var next-content-id uint u0)

(define-map content-registry
  { content-id: uint }
  { creator: principal, price: uint, total-revenue: uint, requires-subscription: bool })

(define-map user-subscriptions
  { user: principal }
  { expiration-block: uint })

(define-map creator-revenue-shares
  { creator: principal }
  { share-percentage: uint })

(define-read-only (get-content-details (content-id uint))
  (map-get? content-registry { content-id: content-id })
)

(define-read-only (get-user-subscription-status (user-address principal))
  (let
    (
      (subscription-data (map-get? user-subscriptions { user: user-address }))
      (current-block stacks-block-height)
    )
    (match subscription-data
      subscription-record
        (if (> (get expiration-block subscription-record) current-block)
          (some (get expiration-block subscription-record))
          none
        )
      none
    )
  )
)

(define-read-only (verify-content-license (user-address principal) (content-id uint))
  (is-some (nft-get-owner? content-license {content-id: content-id, user: user-address}))
)

(define-read-only (get-creator-share-percentage (creator-address principal))
  (default-to
    { share-percentage: creator-fee-percentage }
    (map-get? creator-revenue-shares { creator: creator-address })
  )
)

(define-public (register-content (content-price uint) (requires-subscription bool))
  (let
    (
      (new-id (+ (var-get next-content-id) u1))
    )
    (begin
      (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
      (asserts! (and (> content-price u0) (<= content-price max-content-price)) ERR-INVALID-PRICE)
      (map-set content-registry
        { content-id: new-id }
        { creator: tx-sender, price: content-price, total-revenue: u0, requires-subscription: requires-subscription }
      )
      (var-set next-content-id new-id)
      (ok new-id)
    )
  )
)

(define-public (activate-subscription (duration-units uint))
  (let
    (
      (subscriber tx-sender)
      (current-block stacks-block-height)
      (total-subscription-cost (* duration-units subscription-cost-per-unit))
      (block-duration (* duration-units blocks-per-time-unit))
      (subscription-expiration (+ current-block block-duration))
    )
    (begin
      (asserts! (and (> duration-units u0) (<= duration-units max-subscription-duration)) ERR-INVALID-DURATION)
      (asserts! (> subscription-expiration current-block) ERR-OVERFLOW-ERROR)
      (try! (ft-transfer? content-token total-subscription-cost subscriber (as-contract tx-sender)))
      (map-set user-subscriptions
        { user: subscriber }
        { expiration-block: subscription-expiration }
      )
      (ok subscription-expiration)
    )
  )
)

(define-public (purchase-content-license (content-id uint))
  (let
    (
      (purchaser tx-sender)
      (content-data (unwrap! (map-get? content-registry { content-id: content-id }) ERR-CONTENT-NOT-FOUND))
      (content-price (get price content-data))
      (content-creator (get creator content-data))
      (is-premium-content (get requires-subscription content-data))
      (updated-revenue (+ (get total-revenue content-data) content-price))
    )
    (begin
      (asserts! (> content-id u0) ERR-INVALID-CONTENT-ID)
      (asserts! 
        (or (not is-premium-content) (is-some (get-user-subscription-status purchaser))) 
        ERR-SUBSCRIPTION-REQUIRED
      )
      (try! (ft-transfer? content-token content-price purchaser (as-contract tx-sender)))
      (map-set content-registry
        { content-id: content-id }
        (merge content-data { total-revenue: updated-revenue })
      )
      (let
        (
          (platform-revenue-amount (/ (* content-price platform-fee-percentage) u100))
          (creator-revenue-amount (/ (* content-price creator-fee-percentage) u100))
        )
        (begin
          (try! (as-contract (ft-transfer? content-token platform-revenue-amount tx-sender contract-owner)))
          (try! (as-contract (ft-transfer? content-token creator-revenue-amount tx-sender content-creator)))
          (try! (nft-mint? content-license {content-id: content-id, user: purchaser} purchaser))
          (ok true)
        )
      )
    )
  )
)

(define-public (configure-creator-share (creator-address principal) (share-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) ERR-OWNER-ONLY)
    (asserts! (<= share-percentage u100) ERR-INVALID-SHARE-PERCENTAGE)
    (asserts! (not (is-eq creator-address contract-owner)) ERR-INVALID-ADDRESS)
    (map-set creator-revenue-shares
      { creator: creator-address }
      { share-percentage: share-percentage }
    )
    (ok true)
  )
)

(begin
  (try! (ft-mint? content-token u1000000000 contract-owner))
)