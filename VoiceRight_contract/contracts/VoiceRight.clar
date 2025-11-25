;; title: VoiceRight
;; version: 1.0.0
;; summary: Protocol for minting and managing voice actor performance rights and audio content ownership
;; description: This contract enables voice actors to mint NFTs representing their performance rights,
;; manage audio content ownership, set royalties, and transfer or license their work.

;; traits
;;

;; token definitions
;; NFT for voice actor performance rights
(define-non-fungible-token voice-performance-right uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-not-authorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-royalty (err u104))
(define-constant err-transfer-failed (err u105))
(define-constant err-invalid-price (err u106))
(define-constant err-insufficient-payment (err u107))

;; Maximum royalty percentage (50%)
(define-constant max-royalty-percentage u5000)

;; data vars
(define-data-var last-token-id uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% platform fee

;; data maps
;; Performance right metadata
(define-map performance-rights
  { token-id: uint }
  {
    creator: principal,
    title: (string-ascii 256),
    audio-hash: (string-ascii 64),
    created-at: uint,
    royalty-percentage: uint
  }
)

;; Licensing information
(define-map licenses
  { token-id: uint, licensee: principal }
  {
    licensed-at: uint,
    expires-at: (optional uint),
    license-type: (string-ascii 32),
    payment: uint
  }
)

;; Marketplace listings
(define-map listings
  { token-id: uint }
  {
    seller: principal,
    price: uint,
    listed-at: uint
  }
)

;; Royalty earnings tracking
(define-map royalty-earnings
  { creator: principal }
  { total-earned: uint }
)

;; public functions

;; Mint a new voice performance right NFT
(define-public (mint-performance-right
  (title (string-ascii 256))
  (audio-hash (string-ascii 64))
  (royalty-percentage uint))
  (let
    (
      (token-id (+ (var-get last-token-id) u1))
    )
    ;; Validate royalty percentage
    (asserts! (<= royalty-percentage max-royalty-percentage) err-invalid-royalty)

    ;; Mint the NFT
    (try! (nft-mint? voice-performance-right token-id tx-sender))

    ;; Store metadata
    (map-set performance-rights
      { token-id: token-id }
      {
        creator: tx-sender,
        title: title,
        audio-hash: audio-hash,
        created-at: stacks-block-height,
        royalty-percentage: royalty-percentage
      }
    )

    ;; Update last token ID
    (var-set last-token-id token-id)

    (ok token-id)
  )
)

;; Transfer performance right to another principal
(define-public (transfer-performance-right (token-id uint) (recipient principal))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? voice-performance-right token-id) err-not-found))
    )
    ;; Check authorization
    (asserts! (is-eq tx-sender token-owner) err-not-authorized)

    ;; Transfer the NFT
    (try! (nft-transfer? voice-performance-right token-id tx-sender recipient))

    (ok true)
  )
)

;; List performance right for sale
(define-public (list-for-sale (token-id uint) (price uint))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? voice-performance-right token-id) err-not-found))
    )
    ;; Validate inputs
    (asserts! (is-eq tx-sender token-owner) err-not-authorized)
    (asserts! (> price u0) err-invalid-price)

    ;; Create listing
    (map-set listings
      { token-id: token-id }
      {
        seller: tx-sender,
        price: price,
        listed-at: stacks-block-height
      }
    )

    (ok true)
  )
)

;; Remove listing
(define-public (unlist (token-id uint))
  (let
    (
      (listing (unwrap! (map-get? listings { token-id: token-id }) err-not-found))
    )
    ;; Check authorization
    (asserts! (is-eq tx-sender (get seller listing)) err-not-authorized)

    ;; Remove listing
    (map-delete listings { token-id: token-id })

    (ok true)
  )
)

;; Purchase listed performance right
(define-public (purchase (token-id uint))
  (let
    (
      (listing (unwrap! (map-get? listings { token-id: token-id }) err-not-found))
      (price (get price listing))
      (seller (get seller listing))
      (metadata (unwrap! (map-get? performance-rights { token-id: token-id }) err-not-found))
      (creator (get creator metadata))
      (royalty-percentage (get royalty-percentage metadata))
      (platform-fee (/ (* price (var-get platform-fee-percentage)) u10000))
      (royalty-amount (if (is-eq seller creator)
                        u0
                        (/ (* price royalty-percentage) u10000)))
      (seller-amount (- (- price platform-fee) royalty-amount))
    )
    ;; Transfer payment to seller
    (try! (stx-transfer? seller-amount tx-sender seller))

    ;; Transfer platform fee to contract owner
    (try! (stx-transfer? platform-fee tx-sender contract-owner))

    ;; Transfer royalty to creator (if applicable)
    (if (> royalty-amount u0)
      (begin
        (try! (stx-transfer? royalty-amount tx-sender creator))
        ;; Track royalty earnings
        (map-set royalty-earnings
          { creator: creator }
          {
            total-earned: (+ royalty-amount
                           (default-to u0
                             (get total-earned
                               (map-get? royalty-earnings { creator: creator }))))
          }
        )
      )
      true
    )

    ;; Transfer NFT to buyer
    (try! (nft-transfer? voice-performance-right token-id seller tx-sender))

    ;; Remove listing
    (map-delete listings { token-id: token-id })

    (ok true)
  )
)

;; Grant a license for a performance right
(define-public (grant-license
  (token-id uint)
  (licensee principal)
  (license-type (string-ascii 32))
  (expires-at (optional uint))
  (payment uint))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? voice-performance-right token-id) err-not-found))
      (metadata (unwrap! (map-get? performance-rights { token-id: token-id }) err-not-found))
      (creator (get creator metadata))
    )
    ;; Check authorization
    (asserts! (is-eq tx-sender token-owner) err-not-authorized)

    ;; Create license
    (map-set licenses
      { token-id: token-id, licensee: licensee }
      {
        licensed-at: stacks-block-height,
        expires-at: expires-at,
        license-type: license-type,
        payment: payment
      }
    )

    (ok true)
  )
)

;; Revoke a license
(define-public (revoke-license (token-id uint) (licensee principal))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? voice-performance-right token-id) err-not-found))
    )
    ;; Check authorization
    (asserts! (is-eq tx-sender token-owner) err-not-authorized)

    ;; Delete license
    (map-delete licenses { token-id: token-id, licensee: licensee })

    (ok true)
  )
)

;; Update platform fee (contract owner only)
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-royalty) ;; Max 10%
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; read only functions

;; Get performance right metadata
(define-read-only (get-performance-right (token-id uint))
  (map-get? performance-rights { token-id: token-id })
)

;; Get token owner
(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? voice-performance-right token-id))
)

;; Get license information
(define-read-only (get-license (token-id uint) (licensee principal))
  (map-get? licenses { token-id: token-id, licensee: licensee })
)

;; Check if license is active
(define-read-only (is-license-active (token-id uint) (licensee principal))
  (match (map-get? licenses { token-id: token-id, licensee: licensee })
    license (match (get expires-at license)
              expiry (ok (<= stacks-block-height expiry))
              (ok true)) ;; No expiry means perpetual license
    (ok false)
  )
)

;; Get listing information
(define-read-only (get-listing (token-id uint))
  (map-get? listings { token-id: token-id })
)

;; Get royalty earnings for a creator
(define-read-only (get-royalty-earnings (creator principal))
  (default-to { total-earned: u0 }
    (map-get? royalty-earnings { creator: creator }))
)

;; Get last token ID
(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; private functions
;;
