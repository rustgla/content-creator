
;; title: content-creator
;; version: 1.0.0
;; summary: IP registry smart contract for social media content ownership and monetization rights
;; description: This contract allows content creators to register their intellectual property,
;;              establish ownership rights, and manage monetization permissions for their content.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-PARAMS (err u103))
(define-constant ERR-EXPIRED (err u104))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u105))

;; data vars
;;
(define-data-var next-content-id uint u1)
(define-data-var contract-uri (string-ascii 256) "")

;; data maps
;;
;; Content registry - maps content ID to content details
(define-map content-registry
    uint  ;; content-id
    {
        creator: principal,
        content-hash: (string-ascii 64),      ;; IPFS hash or similar content identifier
        title: (string-ascii 256),
        description: (string-ascii 1024),
        content-type: (string-ascii 32),      ;; "image", "video", "audio", "text", etc.
        created-at: uint,                     ;; block height
        license-type: (string-ascii 32),      ;; "exclusive", "non-exclusive", "cc", etc.
        monetization-enabled: bool,
        base-price: uint                      ;; in micro-STX
    }
)

;; Ownership tracking
(define-map content-ownership
    uint     ;; content-id
    principal ;; owner
)

;; License grants - tracks who has been granted rights to use content
(define-map license-grants
    { content-id: uint, licensee: principal }
    {
        granted-at: uint,      ;; block height when granted
        expires-at: (optional uint),  ;; expiration block height (none = permanent)
        license-type: (string-ascii 32),
        payment-amount: uint,
        terms: (string-ascii 512)
    }
)

;; Revenue tracking for creators
(define-map creator-revenue
    principal  ;; creator
    uint      ;; total revenue earned in micro-STX
)

;; Monetization settings per content
(define-map monetization-settings
    uint  ;; content-id
    {
        royalty-percentage: uint,  ;; percentage (0-100)
        resale-allowed: bool,
        commercial-use-price: uint,
        personal-use-price: uint
    }
)

;; public functions
;;

;; Register new content with IP rights
(define-public (register-content
    (content-hash (string-ascii 64))
    (title (string-ascii 256))
    (description (string-ascii 1024))
    (content-type (string-ascii 32))
    (license-type (string-ascii 32))
    (base-price uint))
    (let
        ((content-id (var-get next-content-id)))
        (begin
            ;; Validate inputs
            (asserts! (> (len content-hash) u0) ERR-INVALID-PARAMS)
            (asserts! (> (len title) u0) ERR-INVALID-PARAMS)

            ;; Register the content
            (map-set content-registry content-id {
                creator: tx-sender,
                content-hash: content-hash,
                title: title,
                description: description,
                content-type: content-type,
                created-at: block-height,
                license-type: license-type,
                monetization-enabled: (> base-price u0),
                base-price: base-price
            })

            ;; Set initial ownership
            (map-set content-ownership content-id tx-sender)

            ;; Set default monetization settings if price > 0
            (if (> base-price u0)
                (map-set monetization-settings content-id {
                    royalty-percentage: u10,  ;; 10% default royalty
                    resale-allowed: true,
                    commercial-use-price: base-price,
                    personal-use-price: (/ base-price u2)  ;; 50% of base price
                })
                true
            )

            ;; Increment content ID for next registration
            (var-set next-content-id (+ content-id u1))

            (ok content-id)
        )
    )
)

;; Purchase license to use content
(define-public (purchase-license
    (content-id uint)
    (license-type (string-ascii 32))
    (duration-blocks (optional uint)))
    (let
        ((content (unwrap! (map-get? content-registry content-id) ERR-NOT-FOUND))
         (monetization (map-get? monetization-settings content-id))
         (price (if (is-eq license-type "commercial")
                   (default-to u0 (get commercial-use-price monetization))
                   (default-to u0 (get personal-use-price monetization))))
         (creator (get creator content))
         (expires-at (match duration-blocks
                        some-blocks (some (+ block-height some-blocks))
                        none)))
        (begin
            ;; Validate content exists and is monetizable
            (asserts! (get monetization-enabled content) ERR-INVALID-PARAMS)
            (asserts! (> price u0) ERR-INVALID-PARAMS)

            ;; Transfer payment to creator
            (try! (stx-transfer? price tx-sender creator))

            ;; Grant license
            (map-set license-grants
                { content-id: content-id, licensee: tx-sender }
                {
                    granted-at: block-height,
                    expires-at: expires-at,
                    license-type: license-type,
                    payment-amount: price,
                    terms: ""
                })

            ;; Update creator revenue
            (map-set creator-revenue creator
                (+ (default-to u0 (map-get? creator-revenue creator)) price))

            (ok true)
        )
    )
)

;; Transfer ownership of content (for exclusive licenses)
(define-public (transfer-ownership (content-id uint) (new-owner principal))
    (let
        ((content (unwrap! (map-get? content-registry content-id) ERR-NOT-FOUND))
         (current-owner (unwrap! (map-get? content-ownership content-id) ERR-NOT-FOUND)))
        (begin
            ;; Only current owner or creator can transfer
            (asserts! (or (is-eq tx-sender current-owner)
                         (is-eq tx-sender (get creator content))) ERR-UNAUTHORIZED)

            ;; Update ownership
            (map-set content-ownership content-id new-owner)

            (ok true)
        )
    )
)

;; Update monetization settings (creator only)
(define-public (update-monetization-settings
    (content-id uint)
    (royalty-percentage uint)
    (resale-allowed bool)
    (commercial-price uint)
    (personal-price uint))
    (let
        ((content (unwrap! (map-get? content-registry content-id) ERR-NOT-FOUND)))
        (begin
            ;; Only creator can update settings
            (asserts! (is-eq tx-sender (get creator content)) ERR-UNAUTHORIZED)
            (asserts! (<= royalty-percentage u100) ERR-INVALID-PARAMS)

            (map-set monetization-settings content-id {
                royalty-percentage: royalty-percentage,
                resale-allowed: resale-allowed,
                commercial-use-price: commercial-price,
                personal-use-price: personal-price
            })

            (ok true)
        )
    )
)

;; Enable/disable monetization
(define-public (toggle-monetization (content-id uint) (enabled bool))
    (let
        ((content (unwrap! (map-get? content-registry content-id) ERR-NOT-FOUND)))
        (begin
            ;; Only creator can toggle monetization
            (asserts! (is-eq tx-sender (get creator content)) ERR-UNAUTHORIZED)

            (map-set content-registry content-id
                (merge content { monetization-enabled: enabled }))

            (ok true)
        )
    )
)

;; read only functions
;;

;; Get content details
(define-read-only (get-content-details (content-id uint))
    (map-get? content-registry content-id)
)

;; Get content owner
(define-read-only (get-content-owner (content-id uint))
    (map-get? content-ownership content-id)
)

;; Get license information
(define-read-only (get-license-info (content-id uint) (licensee principal))
    (map-get? license-grants { content-id: content-id, licensee: licensee })
)

;; Check if user has valid license
(define-read-only (has-valid-license (content-id uint) (user principal))
    (match (map-get? license-grants { content-id: content-id, licensee: user })
        license (let ((expires-at-val (get expires-at license)))
                    (match expires-at-val
                        expiry (>= expiry block-height)
                        true))
        false
    )
)

;; Get creator's total revenue
(define-read-only (get-creator-revenue (creator principal))
    (default-to u0 (map-get? creator-revenue creator))
)

;; Get monetization settings
(define-read-only (get-monetization-settings (content-id uint))
    (map-get? monetization-settings content-id)
)

;; Get next available content ID
(define-read-only (get-next-content-id)
    (var-get next-content-id)
)

;; Get contents by creator (helper function - in practice you'd want pagination)
(define-read-only (get-content-by-creator (creator principal))
    ;; This is a simplified version - in production you'd want to implement
    ;; proper indexing and pagination for scalability
    (ok "Use off-chain indexing for efficient creator content queries")
)

;; private functions
;;

;; Helper function to validate license type
(define-private (is-valid-license-type (license-type (string-ascii 32)))
    (or (is-eq license-type "personal")
        (is-eq license-type "commercial")
        (is-eq license-type "exclusive")
        (is-eq license-type "cc"))
)
