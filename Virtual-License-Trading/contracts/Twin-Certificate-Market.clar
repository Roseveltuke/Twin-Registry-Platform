;; Digital Twin Asset Exchange Smart Contract
;; A decentralized marketplace for creating, trading, and managing digital twin assets
;; with comprehensive access control, royalty distribution, and interaction tracking

;; CONSTANTS AND ERROR DEFINITIONS

(define-constant contract-administrator tx-sender)

;; Error constants
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-ASSET-NOT-FOUND (err u101))
(define-constant ERR-ASSET-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-PRICE-VALUE (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-ASSET-NOT-FOR-SALE (err u105))
(define-constant ERR-CANNOT-PURCHASE-OWN-ASSET (err u106))
(define-constant ERR-INVALID-ROYALTY-PERCENTAGE (err u107))
(define-constant ERR-MARKETPLACE-LISTING-EXPIRED (err u108))
(define-constant ERR-INVALID-ACCESS-PERMISSION-LEVEL (err u109))
(define-constant ERR-ACCESS-PERMISSION-DENIED (err u110))
(define-constant ERR-INVALID-METADATA-FORMAT (err u111))
(define-constant ERR-ASSET-CURRENTLY-LOCKED (err u112))
(define-constant ERR-INVALID-FEE-PERCENTAGE (err u113))
(define-constant ERR-INVALID-FIELD-IDENTIFIER (err u114))
(define-constant ERR-INVALID-ASSET-IDENTIFIER (err u115))
(define-constant ERR-INVALID-TIME-DURATION (err u116))
(define-constant ERR-INVALID-PRINCIPAL-ADDRESS (err u117))
(define-constant ERR-INVALID-INTERACTION-TYPE (err u118))
(define-constant ERR-INVALID-DATA-HASH-FORMAT (err u119))

;; Business logic constants
(define-constant maximum-royalty-basis-points u1000) ;; 10% maximum royalty
(define-constant maximum-fee-basis-points u1000) ;; 10% maximum fee
(define-constant maximum-asset-price-stx u1000000000000) ;; 1 million STX limit
(define-constant maximum-string-character-limit u256)
(define-constant maximum-metadata-size-bytes u1024)
(define-constant maximum-listing-duration-blocks u525600) ;; approximately 1 year
(define-constant maximum-asset-identifier u4294967295) ;; 32-bit unsigned integer limit

;; CORE DATA STRUCTURES

;; Primary digital twin asset registry
(define-map digital-twin-assets
  { asset-identifier: uint }
  {
    current-owner: principal,
    original-creator: principal,
    asset-name: (string-ascii 64),
    asset-description: (string-ascii 256),
    metadata-resource-uri: (string-ascii 256),
    asset-category: (string-ascii 32),
    creation-block-height: uint,
    last-modified-block-height: uint,
    is-currently-active: bool,
    is-transfer-locked: bool,
    access-permission-level: uint, ;; 0=public, 1=restricted, 2=private
    creator-royalty-basis-points: uint,
    total-interaction-count: uint,
    asset-reputation-score: uint
  }
)

;; Marketplace trading listings
(define-map active-marketplace-listings
  { asset-identifier: uint }
  {
    listing-owner: principal,
    asking-price-ustx: uint,
    listing-creation-block: uint,
    listing-expiration-block: uint,
    is-listing-active: bool,
    accepted-payment-token: (optional principal) ;; future multi-token support
  }
)

;; Access control permissions for restricted assets
(define-map asset-access-permissions
  { asset-identifier: uint, authorized-user: principal }
  {
    granted-access-level: uint, ;; 0=view-only, 1=interact, 2=modify
    permission-grantor: principal,
    permission-granted-block: uint,
    permission-expiration-block: (optional uint)
  }
)

;; Historical interaction tracking
(define-map asset-interaction-history
  { asset-identifier: uint, interaction-sequence-id: uint }
  {
    interacting-user: principal,
    interaction-type-identifier: (string-ascii 32),
    interaction-block-height: uint,
    interaction-data-hash: (optional (buff 32))
  }
)

;; User account profiles and statistics
(define-map registered-user-profiles
  { user-address: principal }
  {
    display-username: (string-ascii 32),
    user-reputation-score: uint,
    total-assets-created: uint,
    total-assets-owned: uint,
    lifetime-sales-volume: uint,
    lifetime-purchase-volume: uint,
    account-creation-block: uint,
    is-verified-account: bool
  }
)

;; Asset categorization system
(define-map asset-category-registry
  { category-identifier: (string-ascii 32) }
  {
    category-description: (string-ascii 128),
    assets-in-category-count: uint,
    is-category-active: bool
  }
)

;; CONTRACT STATE VARIABLES

(define-data-var next-available-asset-id uint u1)
(define-data-var next-interaction-sequence-id uint u1)
(define-data-var marketplace-fee-basis-points uint u250) ;; 2.5% marketplace fee
(define-data-var contract-accumulated-fees uint u0)
(define-data-var platform-total-assets-created uint u0)
(define-data-var platform-total-sales-volume uint u0)
(define-data-var is-marketplace-operational bool true)

;; UTILITY AND VALIDATION FUNCTIONS

(define-private (is-authorized-administrator)
  (is-eq tx-sender contract-administrator)
)

(define-private (validate-string-character-count (input-string (string-ascii 256)) (character-limit uint))
  (<= (len input-string) character-limit)
)

(define-private (validate-price-parameters (price-amount uint))
  (and (> price-amount u0) (<= price-amount maximum-asset-price-stx))
)

(define-private (validate-royalty-parameters (royalty-percentage uint))
  (<= royalty-percentage maximum-royalty-basis-points)
)

(define-private (validate-fee-parameters (fee-percentage uint))
  (<= fee-percentage maximum-fee-basis-points)
)

(define-private (validate-asset-identifier (asset-id uint))
  (and (> asset-id u0) (<= asset-id maximum-asset-identifier))
)

(define-private (validate-time-duration (duration-blocks uint))
  (and (> duration-blocks u0) (<= duration-blocks maximum-listing-duration-blocks))
)

(define-private (validate-principal-address (user-principal principal))
  (not (is-eq user-principal 'SP000000000000000000002Q6VF78))
)

(define-private (validate-interaction-type-format (interaction-type (string-ascii 32)))
  (and (> (len interaction-type) u0) (<= (len interaction-type) u32))
)

(define-private (validate-data-hash-format (data-hash (buff 32)))
  (is-eq (len data-hash) u32)
)

(define-private (validate-optional-duration (optional-duration (optional uint)))
  (match optional-duration
    some-duration (validate-time-duration some-duration)
    true)
)

(define-private (validate-optional-data-hash (optional-hash (optional (buff 32))))
  (match optional-hash
    some-hash (validate-data-hash-format some-hash)
    true)
)

(define-private (calculate-marketplace-fee-amount (sale-price uint))
  (/ (* sale-price (var-get marketplace-fee-basis-points)) u10000)
)

(define-private (calculate-creator-royalty-amount (sale-price uint) (royalty-basis-points uint))
  (/ (* sale-price royalty-basis-points) u10000)
)

(define-private (update-user-profile-statistics 
  (user-principal principal) 
  (statistic-field (string-ascii 16)) 
  (increment-amount uint))
  
  (let ((existing-profile (default-to 
                            { display-username: "", user-reputation-score: u0, 
                              total-assets-created: u0, total-assets-owned: u0, 
                              lifetime-sales-volume: u0, lifetime-purchase-volume: u0, 
                              account-creation-block: block-height, is-verified-account: false }
                            (map-get? registered-user-profiles { user-address: user-principal }))))
    (let ((updated-profile 
            (if (is-eq statistic-field "assets-created")
              (merge existing-profile { total-assets-created: (+ (get total-assets-created existing-profile) increment-amount) })
              (if (is-eq statistic-field "assets-owned")
                (merge existing-profile { total-assets-owned: (+ (get total-assets-owned existing-profile) increment-amount) })
                (if (is-eq statistic-field "sales-volume")
                  (merge existing-profile { lifetime-sales-volume: (+ (get lifetime-sales-volume existing-profile) increment-amount) })
                  (if (is-eq statistic-field "purchase-volume")
                    (merge existing-profile { lifetime-purchase-volume: (+ (get lifetime-purchase-volume existing-profile) increment-amount) })
                    existing-profile))))))
      (if (or (is-eq statistic-field "assets-created")
              (is-eq statistic-field "assets-owned")
              (is-eq statistic-field "sales-volume")
              (is-eq statistic-field "purchase-volume"))
        (begin
          (map-set registered-user-profiles { user-address: user-principal } updated-profile)
          (ok true))
        ERR-INVALID-FIELD-IDENTIFIER))))

;; DIGITAL TWIN ASSET MANAGEMENT

(define-public (create-new-digital-twin-asset 
  (asset-name (string-ascii 64))
  (asset-description (string-ascii 256))
  (metadata-uri (string-ascii 256))
  (category-identifier (string-ascii 32))
  (access-level uint)
  (royalty-percentage uint))
  
  (let ((new-asset-id (var-get next-available-asset-id)))
    (asserts! (validate-string-character-count asset-name u64) ERR-INVALID-METADATA-FORMAT)
    (asserts! (validate-string-character-count asset-description u256) ERR-INVALID-METADATA-FORMAT)
    (asserts! (validate-string-character-count metadata-uri u256) ERR-INVALID-METADATA-FORMAT)
    (asserts! (validate-string-character-count category-identifier u32) ERR-INVALID-METADATA-FORMAT)
    (asserts! (<= access-level u2) ERR-INVALID-ACCESS-PERMISSION-LEVEL)
    (asserts! (validate-royalty-parameters royalty-percentage) ERR-INVALID-ROYALTY-PERCENTAGE)
    
    ;; Register new digital twin asset
    (map-set digital-twin-assets { asset-identifier: new-asset-id }
      {
        current-owner: tx-sender,
        original-creator: tx-sender,
        asset-name: asset-name,
        asset-description: asset-description,
        metadata-resource-uri: metadata-uri,
        asset-category: category-identifier,
        creation-block-height: block-height,
        last-modified-block-height: block-height,
        is-currently-active: true,
        is-transfer-locked: false,
        access-permission-level: access-level,
        creator-royalty-basis-points: royalty-percentage,
        total-interaction-count: u0,
        asset-reputation-score: u0
      })
    
    ;; Update category statistics
    (map-set asset-category-registry { category-identifier: category-identifier }
      (merge (default-to { category-description: "", assets-in-category-count: u0, is-category-active: true }
                         (map-get? asset-category-registry { category-identifier: category-identifier }))
             { assets-in-category-count: (+ (default-to u0 
                                                       (get assets-in-category-count 
                                                            (map-get? asset-category-registry { category-identifier: category-identifier }))) u1) }))
    
    ;; Update platform statistics and user profile
    (var-set next-available-asset-id (+ new-asset-id u1))
    (var-set platform-total-assets-created (+ (var-get platform-total-assets-created) u1))
    (try! (update-user-profile-statistics tx-sender "assets-created" u1))
    (try! (update-user-profile-statistics tx-sender "assets-owned" u1))
    
    (ok new-asset-id)))

(define-public (modify-digital-twin-asset-metadata
  (asset-id uint)
  (updated-name (string-ascii 64))
  (updated-description (string-ascii 256))
  (updated-metadata-uri (string-ascii 256)))
  
  (let ((validated-asset-id (begin
                            (asserts! (validate-asset-identifier asset-id) ERR-INVALID-ASSET-IDENTIFIER)
                            asset-id))
        (existing-asset (unwrap! (map-get? digital-twin-assets { asset-identifier: validated-asset-id }) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get current-owner existing-asset)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (get is-transfer-locked existing-asset)) ERR-ASSET-CURRENTLY-LOCKED)
    (asserts! (validate-string-character-count updated-name u64) ERR-INVALID-METADATA-FORMAT)
    (asserts! (validate-string-character-count updated-description u256) ERR-INVALID-METADATA-FORMAT)
    (asserts! (validate-string-character-count updated-metadata-uri u256) ERR-INVALID-METADATA-FORMAT)
    
    (map-set digital-twin-assets { asset-identifier: validated-asset-id }
      (merge existing-asset {
        asset-name: updated-name,
        asset-description: updated-description,
        metadata-resource-uri: updated-metadata-uri,
        last-modified-block-height: block-height
      }))
    
    (ok true)))

(define-public (transfer-asset-ownership (asset-id uint) (recipient-address principal))
  (let ((validated-asset-id (begin
                            (asserts! (validate-asset-identifier asset-id) ERR-INVALID-ASSET-IDENTIFIER)
                            asset-id))
        (validated-recipient (begin
                             (asserts! (validate-principal-address recipient-address) ERR-INVALID-PRINCIPAL-ADDRESS)
                             recipient-address))
        (existing-asset (unwrap! (map-get? digital-twin-assets { asset-identifier: validated-asset-id }) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get current-owner existing-asset)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (get is-transfer-locked existing-asset)) ERR-ASSET-CURRENTLY-LOCKED)
    
    ;; Transfer ownership
    (map-set digital-twin-assets { asset-identifier: validated-asset-id }
      (merge existing-asset { current-owner: validated-recipient, last-modified-block-height: block-height }))
    
    ;; Update recipient's profile statistics
    (try! (update-user-profile-statistics validated-recipient "assets-owned" u1))
    
    (ok true)))

(define-public (lock-asset-transfers (asset-id uint))
  (let ((validated-asset-id (begin
                            (asserts! (validate-asset-identifier asset-id) ERR-INVALID-ASSET-IDENTIFIER)
                            asset-id))
        (existing-asset (unwrap! (map-get? digital-twin-assets { asset-identifier: validated-asset-id }) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get current-owner existing-asset)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set digital-twin-assets { asset-identifier: validated-asset-id }
      (merge existing-asset { is-transfer-locked: true, last-modified-block-height: block-height }))
    
    (ok true)))

(define-public (unlock-asset-transfers (asset-id uint))
  (let ((validated-asset-id (begin
                            (asserts! (validate-asset-identifier asset-id) ERR-INVALID-ASSET-IDENTIFIER)
                            asset-id))
        (existing-asset (unwrap! (map-get? digital-twin-assets { asset-identifier: validated-asset-id }) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get current-owner existing-asset)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set digital-twin-assets { asset-identifier: validated-asset-id }
      (merge existing-asset { is-transfer-locked: false, last-modified-block-height: block-height }))
    
    (ok true)))

;; MARKETPLACE TRADING FUNCTIONS

(define-public (create-marketplace-listing
  (asset-id uint)
  (asking-price uint)
  (listing-duration uint))
  
  (let ((validated-asset-id (begin
                            (asserts! (validate-asset-identifier asset-id) ERR-INVALID-ASSET-IDENTIFIER)
                            asset-id))
        (validated-duration (begin
                            (asserts! (validate-time-duration listing-duration) ERR-INVALID-TIME-DURATION)
                            listing-duration))
        (existing-asset (unwrap! (map-get? digital-twin-assets { asset-identifier: validated-asset-id }) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get current-owner existing-asset)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (not (get is-transfer-locked existing-asset)) ERR-ASSET-CURRENTLY-LOCKED)
    (asserts! (validate-price-parameters asking-price) ERR-INVALID-PRICE-VALUE)
    (asserts! (var-get is-marketplace-operational) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set active-marketplace-listings { asset-identifier: validated-asset-id }
      {
        listing-owner: tx-sender,
        asking-price-ustx: asking-price,
        listing-creation-block: block-height,
        listing-expiration-block: (+ block-height validated-duration),
        is-listing-active: true,
        accepted-payment-token: none
      })
    
    (ok true)))

(define-public (cancel-marketplace-listing (asset-id uint))
  (let ((validated-asset-id (begin
                            (asserts! (validate-asset-identifier asset-id) ERR-INVALID-ASSET-IDENTIFIER)
                            asset-id))
        (existing-listing (unwrap! (map-get? active-marketplace-listings { asset-identifier: validated-asset-id }) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get listing-owner existing-listing)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set active-marketplace-listings { asset-identifier: validated-asset-id }
      (merge existing-listing { is-listing-active: false }))
    
    (ok true)))

(define-public (execute-asset-purchase (asset-id uint))
  (let ((validated-asset-id (begin
                            (asserts! (validate-asset-identifier asset-id) ERR-INVALID-ASSET-IDENTIFIER)
                            asset-id))
        (target-asset (unwrap! (map-get? digital-twin-assets { asset-identifier: validated-asset-id }) ERR-ASSET-NOT-FOUND))
        (active-listing (unwrap! (map-get? active-marketplace-listings { asset-identifier: validated-asset-id }) ERR-ASSET-NOT-FOUND)))
    
    (asserts! (get is-listing-active active-listing) ERR-ASSET-NOT-FOR-SALE)
    (asserts! (< block-height (get listing-expiration-block active-listing)) ERR-MARKETPLACE-LISTING-EXPIRED)
    (asserts! (not (is-eq tx-sender (get listing-owner active-listing))) ERR-CANNOT-PURCHASE-OWN-ASSET)
    (asserts! (not (get is-transfer-locked target-asset)) ERR-ASSET-CURRENTLY-LOCKED)
    
    (let ((sale-price (get asking-price-ustx active-listing))
          (marketplace-fee (calculate-marketplace-fee-amount sale-price))
          (creator-royalty (calculate-creator-royalty-amount sale-price (get creator-royalty-basis-points target-asset)))
          (seller-proceeds (- (- sale-price marketplace-fee) creator-royalty)))
      
      ;; Execute payment transfers
      (try! (stx-transfer? seller-proceeds tx-sender (get listing-owner active-listing)))
      
      ;; Pay royalty to original creator if different from seller
      (if (not (is-eq (get original-creator target-asset) (get listing-owner active-listing)))
        (try! (stx-transfer? creator-royalty tx-sender (get original-creator target-asset)))
        true)
      
      ;; Pay marketplace fee to contract administrator
      (try! (stx-transfer? marketplace-fee tx-sender contract-administrator))
      
      ;; Transfer asset ownership to purchaser
      (map-set digital-twin-assets { asset-identifier: validated-asset-id }
        (merge target-asset { current-owner: tx-sender, last-modified-block-height: block-height }))
      
      ;; Deactivate marketplace listing
      (map-set active-marketplace-listings { asset-identifier: validated-asset-id }
        (merge active-listing { is-listing-active: false }))
      
      ;; Update platform and user statistics
      (var-set platform-total-sales-volume (+ (var-get platform-total-sales-volume) sale-price))
      (try! (update-user-profile-statistics (get listing-owner active-listing) "sales-volume" sale-price))
      (try! (update-user-profile-statistics tx-sender "purchase-volume" sale-price))
      (try! (update-user-profile-statistics tx-sender "assets-owned" u1))
      
      (ok true))))

;; ACCESS CONTROL AND PERMISSIONS

(define-public (grant-user-access-permission
  (asset-id uint)
  (authorized-user principal)
  (permission-level uint)
  (access-duration (optional uint)))
  
  (let ((validated-asset-id (begin
                            (asserts! (validate-asset-identifier asset-id) ERR-INVALID-ASSET-IDENTIFIER)
                            asset-id))
        (validated-user (begin
                        (asserts! (validate-principal-address authorized-user) ERR-INVALID-PRINCIPAL-ADDRESS)
                        authorized-user))
        (validated-duration (begin
                            (asserts! (validate-optional-duration access-duration) ERR-INVALID-TIME-DURATION)
                            (match access-duration
                              some-duration (some (+ block-height some-duration))
                              none)))
        (target-asset (unwrap! (map-get? digital-twin-assets { asset-identifier: validated-asset-id }) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get current-owner target-asset)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= permission-level u2) ERR-INVALID-ACCESS-PERMISSION-LEVEL)
    
    (map-set asset-access-permissions { asset-identifier: validated-asset-id, authorized-user: validated-user }
      {
        granted-access-level: permission-level,
        permission-grantor: tx-sender,
        permission-granted-block: block-height,
        permission-expiration-block: validated-duration
      })
    
    (ok true)))

(define-public (revoke-user-access-permission (asset-id uint) (target-user principal))
  (let ((validated-asset-id (begin
                            (asserts! (validate-asset-identifier asset-id) ERR-INVALID-ASSET-IDENTIFIER)
                            asset-id))
        (validated-user (begin
                        (asserts! (validate-principal-address target-user) ERR-INVALID-PRINCIPAL-ADDRESS)
                        target-user))
        (target-asset (unwrap! (map-get? digital-twin-assets { asset-identifier: validated-asset-id }) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get current-owner target-asset)) ERR-UNAUTHORIZED-ACCESS)
    
    (map-delete asset-access-permissions { asset-identifier: validated-asset-id, authorized-user: validated-user })
    
    (ok true)))

(define-public (record-asset-interaction
  (asset-id uint)
  (interaction-type (string-ascii 32))
  (interaction-data (optional (buff 32))))
  
  (let ((validated-asset-id (begin
                            (asserts! (validate-asset-identifier asset-id) ERR-INVALID-ASSET-IDENTIFIER)
                            asset-id))
        (validated-interaction (begin
                               (asserts! (validate-interaction-type-format interaction-type) ERR-INVALID-INTERACTION-TYPE)
                               interaction-type))
        (validated-data (begin
                        (asserts! (validate-optional-data-hash interaction-data) ERR-INVALID-DATA-HASH-FORMAT)
                        interaction-data))
        (target-asset (unwrap! (map-get? digital-twin-assets { asset-identifier: validated-asset-id }) ERR-ASSET-NOT-FOUND))
        (new-interaction-id (var-get next-interaction-sequence-id)))
    
    ;; Verify access permissions
    (asserts! (or 
                (is-eq tx-sender (get current-owner target-asset))
                (is-eq (get access-permission-level target-asset) u0) ;; Public access
                (is-some (map-get? asset-access-permissions { asset-identifier: validated-asset-id, authorized-user: tx-sender })))
              ERR-ACCESS-PERMISSION-DENIED)
    
    ;; Record interaction in history
    (map-set asset-interaction-history { asset-identifier: validated-asset-id, interaction-sequence-id: new-interaction-id }
      {
        interacting-user: tx-sender,
        interaction-type-identifier: validated-interaction,
        interaction-block-height: block-height,
        interaction-data-hash: validated-data
      })
    
    ;; Update asset interaction statistics
    (map-set digital-twin-assets { asset-identifier: validated-asset-id }
      (merge target-asset { 
        total-interaction-count: (+ (get total-interaction-count target-asset) u1),
        last-modified-block-height: block-height
      }))
    
    (var-set next-interaction-sequence-id (+ new-interaction-id u1))
    
    (ok new-interaction-id)))

;; USER PROFILE MANAGEMENT

(define-public (register-user-profile (preferred-username (string-ascii 32)))
  (begin
    (asserts! (validate-string-character-count preferred-username u32) ERR-INVALID-METADATA-FORMAT)
    (asserts! (is-none (map-get? registered-user-profiles { user-address: tx-sender })) ERR-ASSET-ALREADY-EXISTS)
    
    (map-set registered-user-profiles { user-address: tx-sender }
      {
        display-username: preferred-username,
        user-reputation-score: u0,
        total-assets-created: u0,
        total-assets-owned: u0,
        lifetime-sales-volume: u0,
        lifetime-purchase-volume: u0,
        account-creation-block: block-height,
        is-verified-account: false
      })
    
    (ok true)))

(define-public (update-user-display-name (new-username (string-ascii 32)))
  (let ((existing-profile (unwrap! (map-get? registered-user-profiles { user-address: tx-sender }) ERR-ASSET-NOT-FOUND)))
    (asserts! (validate-string-character-count new-username u32) ERR-INVALID-METADATA-FORMAT)
    
    (map-set registered-user-profiles { user-address: tx-sender }
      (merge existing-profile { display-username: new-username }))
    
    (ok true)))

;; ADMINISTRATIVE FUNCTIONS

(define-public (update-marketplace-fee-percentage (new-fee-basis-points uint))
  (begin
    (asserts! (is-authorized-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-fee-parameters new-fee-basis-points) ERR-INVALID-FEE-PERCENTAGE)
    
    (var-set marketplace-fee-basis-points new-fee-basis-points)
    (ok true)))

(define-public (toggle-marketplace-operational-status)
  (begin
    (asserts! (is-authorized-administrator) ERR-UNAUTHORIZED-ACCESS)
    
    (var-set is-marketplace-operational (not (var-get is-marketplace-operational)))
    (ok (var-get is-marketplace-operational))))

(define-public (verify-user-account (target-user principal))
  (let ((validated-user (begin
                        (asserts! (validate-principal-address target-user) ERR-INVALID-PRINCIPAL-ADDRESS)
                        target-user))
        (existing-profile (unwrap! (map-get? registered-user-profiles { user-address: validated-user }) ERR-ASSET-NOT-FOUND)))
    (asserts! (is-authorized-administrator) ERR-UNAUTHORIZED-ACCESS)
    
    (map-set registered-user-profiles { user-address: validated-user }
      (merge existing-profile { is-verified-account: true }))
    
    (ok true)))

(define-public (register-new-asset-category 
  (category-name (string-ascii 32))
  (category-description (string-ascii 128)))
  
  (begin
    (asserts! (is-authorized-administrator) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-string-character-count category-name u32) ERR-INVALID-METADATA-FORMAT)
    (asserts! (validate-string-character-count category-description u128) ERR-INVALID-METADATA-FORMAT)
    
    (map-set asset-category-registry { category-identifier: category-name }
      {
        category-description: category-description,
        assets-in-category-count: u0,
        is-category-active: true
      })
    
    (ok true)))

;; READ-ONLY QUERY FUNCTIONS

(define-read-only (get-digital-twin-asset-details (asset-id uint))
  (map-get? digital-twin-assets { asset-identifier: asset-id }))

(define-read-only (get-marketplace-listing-details (asset-id uint))
  (map-get? active-marketplace-listings { asset-identifier: asset-id }))

(define-read-only (get-user-profile-information (user-address principal))
  (map-get? registered-user-profiles { user-address: user-address }))

(define-read-only (get-user-access-permission (asset-id uint) (user-address principal))
  (map-get? asset-access-permissions { asset-identifier: asset-id, authorized-user: user-address }))

(define-read-only (get-asset-interaction-record (asset-id uint) (interaction-id uint))
  (map-get? asset-interaction-history { asset-identifier: asset-id, interaction-sequence-id: interaction-id }))

(define-read-only (get-category-information (category-name (string-ascii 32)))
  (map-get? asset-category-registry { category-identifier: category-name }))

(define-read-only (get-platform-marketplace-statistics)
  {
    total-digital-twin-assets: (var-get platform-total-assets-created),
    total-marketplace-sales-volume: (var-get platform-total-sales-volume),
    current-marketplace-fee-basis-points: (var-get marketplace-fee-basis-points),
    is-marketplace-currently-operational: (var-get is-marketplace-operational),
    next-available-asset-identifier: (var-get next-available-asset-id)
  })

(define-read-only (check-user-asset-interaction-permissions (asset-id uint) (user-address principal))
  (match (map-get? digital-twin-assets { asset-identifier: asset-id })
    existing-asset (or 
                     (is-eq user-address (get current-owner existing-asset))
                     (is-eq (get access-permission-level existing-asset) u0)
                     (is-some (map-get? asset-access-permissions { asset-identifier: asset-id, authorized-user: user-address })))
    false))

(define-read-only (calculate-asset-purchase-cost-breakdown (asset-id uint))
  (match (map-get? active-marketplace-listings { asset-identifier: asset-id })
    active-listing (match (map-get? digital-twin-assets { asset-identifier: asset-id })
                    target-asset (let ((total-price (get asking-price-ustx active-listing))
                                       (marketplace-fee (calculate-marketplace-fee-amount total-price))
                                       (creator-royalty (calculate-creator-royalty-amount total-price (get creator-royalty-basis-points target-asset))))
                                   (some {
                                     total-purchase-price: total-price,
                                     marketplace-fee-amount: marketplace-fee,
                                     creator-royalty-amount: creator-royalty,
                                     seller-net-proceeds: (- (- total-price marketplace-fee) creator-royalty)
                                   }))
                    none)
    none))

;; CONTRACT INITIALIZATION

(begin
  ;; Initialize predefined asset categories
  (map-set asset-category-registry { category-identifier: "iot-devices" }
    { category-description: "Internet of Things devices, sensors, and smart hardware", assets-in-category-count: u0, is-category-active: true })
  
  (map-set asset-category-registry { category-identifier: "smart-buildings" }
    { category-description: "Buildings, infrastructure, and architectural digital twins", assets-in-category-count: u0, is-category-active: true })
  
  (map-set asset-category-registry { category-identifier: "transportation" }
    { category-description: "Vehicles, logistics, and transportation systems", assets-in-category-count: u0, is-category-active: true })
  
  (map-set asset-category-registry { category-identifier: "manufacturing" }
    { category-description: "Industrial equipment, production lines, and manufacturing processes", assets-in-category-count: u0, is-category-active: true })
  
  (map-set asset-category-registry { category-identifier: "energy-systems" }
    { category-description: "Power generation, distribution, and energy management systems", assets-in-category-count: u0, is-category-active: true })
  
  (map-set asset-category-registry { category-identifier: "healthcare" }
    { category-description: "Medical devices, healthcare facilities, and patient monitoring systems", assets-in-category-count: u0, is-category-active: true })
)