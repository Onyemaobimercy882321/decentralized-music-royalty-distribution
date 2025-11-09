;; Play Tracking and Attribution Contract
;; Monitors music plays across platforms and distributes royalties instantly

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-percentage (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-duplicate-play (err u107))

;; Data Variables
(define-data-var platform-fee-percentage uint u15) ;; 15% platform fee, artists get 85%
(define-data-var next-song-id uint u1)
(define-data-var next-play-id uint u1)
(define-data-var total-platform-revenue uint u0)

;; Data Maps

;; Song registry with metadata and rights holder info
(define-map songs
  { song-id: uint }
  {
    title: (string-ascii 100),
    artist: principal,
    rights-holder: principal,
    royalty-rate-per-play: uint,
    total-plays: uint,
    total-revenue: uint,
    is-active: bool,
    registration-block: uint
  }
)

;; Play records for analytics and fraud prevention
(define-map plays
  { play-id: uint }
  {
    song-id: uint,
    listener-id: (string-ascii 100),
    platform: (string-ascii 50),
    timestamp: uint,
    location: (string-ascii 50),
    royalty-paid: uint,
    block-height: uint
  }
)

;; Track artist earnings
(define-map artist-balances
  { artist: principal }
  { total-earned: uint, withdrawn: uint, pending: uint }
)

;; Authorized platforms that can record plays
(define-map authorized-platforms
  { platform-address: principal }
  { platform-name: (string-ascii 50), is-authorized: bool }
)

;; Prevent duplicate play recording (listener-song-timestamp combo)
(define-map play-deduplication
  { song-id: uint, listener-id: (string-ascii 100), timestamp-hour: uint }
  { recorded: bool }
)

;; Geographic play statistics
(define-map location-stats
  { song-id: uint, location: (string-ascii 50) }
  { play-count: uint }
)

;; Read-only functions

(define-read-only (get-song (song-id uint))
  (map-get? songs { song-id: song-id })
)

(define-read-only (get-play (play-id uint))
  (map-get? plays { play-id: play-id })
)

(define-read-only (get-artist-earnings (artist principal))
  (default-to 
    { total-earned: u0, withdrawn: u0, pending: u0 }
    (map-get? artist-balances { artist: artist })
  )
)

(define-read-only (get-song-analytics (song-id uint))
  (let
    (
      (song-data (unwrap! (get-song song-id) err-not-found))
    )
    (ok {
      total-plays: (get total-plays song-data),
      total-revenue: (get total-revenue song-data),
      average-revenue-per-play: (if (> (get total-plays song-data) u0)
        (/ (get total-revenue song-data) (get total-plays song-data))
        u0
      ),
      artist: (get artist song-data),
      is-active: (get is-active song-data)
    })
  )
)

(define-read-only (get-location-plays (song-id uint) (location (string-ascii 50)))
  (default-to
    { play-count: u0 }
    (map-get? location-stats { song-id: song-id, location: location })
  )
)

(define-read-only (is-platform-authorized (platform-address principal))
  (match (map-get? authorized-platforms { platform-address: platform-address })
    auth-data (get is-authorized auth-data)
    false
  )
)

(define-read-only (get-platform-fee)
  (var-get platform-fee-percentage)
)

(define-read-only (calculate-artist-share (total-amount uint))
  (let
    (
      (platform-fee (/ (* total-amount (var-get platform-fee-percentage)) u100))
      (artist-share (- total-amount platform-fee))
    )
    { artist-share: artist-share, platform-fee: platform-fee }
  )
)

;; Public functions

;; Register a new song
(define-public (register-song 
    (title (string-ascii 100)) 
    (rights-holder principal) 
    (royalty-rate-per-play uint)
  )
  (let
    (
      (song-id (var-get next-song-id))
    )
    (asserts! (> royalty-rate-per-play u0) err-invalid-amount)
    (asserts! (is-none (map-get? songs { song-id: song-id })) err-already-exists)
    
    (map-set songs
      { song-id: song-id }
      {
        title: title,
        artist: tx-sender,
        rights-holder: rights-holder,
        royalty-rate-per-play: royalty-rate-per-play,
        total-plays: u0,
        total-revenue: u0,
        is-active: true,
        registration-block: stacks-block-height
      }
    )
    
    (var-set next-song-id (+ song-id u1))
    (ok song-id)
  )
)

;; Record a play and distribute royalty
(define-public (record-play 
    (song-id uint) 
    (listener-id (string-ascii 100)) 
    (platform (string-ascii 50))
    (location (string-ascii 50))
  )
  (let
    (
      (song (unwrap! (get-song song-id) err-not-found))
      (play-id (var-get next-play-id))
      (royalty-amount (get royalty-rate-per-play song))
      (timestamp-hour (/ stacks-block-height u144)) ;; Approximate hourly blocks
      (shares (calculate-artist-share royalty-amount))
      (artist-payment (get artist-share shares))
      (platform-payment (get platform-fee shares))
      (rights-holder (get rights-holder song))
    )
    ;; Verify authorization
    (asserts! (is-platform-authorized tx-sender) err-unauthorized)
    
    ;; Verify song is active
    (asserts! (get is-active song) err-not-found)
    
    ;; Prevent duplicate plays within same hour
    (asserts! (is-none (map-get? play-deduplication 
      { song-id: song-id, listener-id: listener-id, timestamp-hour: timestamp-hour }))
      err-duplicate-play
    )
    
    ;; Record play deduplication
    (map-set play-deduplication
      { song-id: song-id, listener-id: listener-id, timestamp-hour: timestamp-hour }
      { recorded: true }
    )
    
    ;; Record the play
    (map-set plays
      { play-id: play-id }
      {
        song-id: song-id,
        listener-id: listener-id,
        platform: platform,
        timestamp: stacks-block-height,
        location: location,
        royalty-paid: royalty-amount,
        block-height: stacks-block-height
      }
    )
    
    ;; Update song statistics
    (map-set songs
      { song-id: song-id }
      (merge song {
        total-plays: (+ (get total-plays song) u1),
        total-revenue: (+ (get total-revenue song) royalty-amount)
      })
    )
    
    ;; Update location statistics
    (match (map-get? location-stats { song-id: song-id, location: location })
      existing-stats
        (map-set location-stats
          { song-id: song-id, location: location }
          { play-count: (+ (get play-count existing-stats) u1) }
        )
      (map-set location-stats
        { song-id: song-id, location: location }
        { play-count: u1 }
      )
    )
    
    ;; Update artist balance
    (match (map-get? artist-balances { artist: rights-holder })
      existing-balance
        (map-set artist-balances
          { artist: rights-holder }
          {
            total-earned: (+ (get total-earned existing-balance) artist-payment),
            withdrawn: (get withdrawn existing-balance),
            pending: (+ (get pending existing-balance) artist-payment)
          }
        )
      (map-set artist-balances
        { artist: rights-holder }
        { total-earned: artist-payment, withdrawn: u0, pending: artist-payment }
      )
    )
    
    ;; Update platform revenue
    (var-set total-platform-revenue (+ (var-get total-platform-revenue) platform-payment))
    
    (var-set next-play-id (+ play-id u1))
    (ok play-id)
  )
)

;; Withdraw accumulated royalties
(define-public (withdraw-royalties)
  (let
    (
      (balance-data (unwrap! (map-get? artist-balances { artist: tx-sender }) err-not-found))
      (pending-amount (get pending balance-data))
    )
    (asserts! (> pending-amount u0) err-insufficient-balance)
    
    ;; Update balance
    (map-set artist-balances
      { artist: tx-sender }
      {
        total-earned: (get total-earned balance-data),
        withdrawn: (+ (get withdrawn balance-data) pending-amount),
        pending: u0
      }
    )
    
    ;; Transfer would happen here in production (stx-transfer?)
    (ok pending-amount)
  )
)

;; Admin: Authorize a platform to record plays
(define-public (authorize-platform (platform-address principal) (platform-name (string-ascii 50)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-platforms
      { platform-address: platform-address }
      { platform-name: platform-name, is-authorized: true }
    ))
  )
)

;; Admin: Revoke platform authorization
(define-public (revoke-platform (platform-address principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-platforms
      { platform-address: platform-address }
      { platform-name: "", is-authorized: false }
    ))
  )
)

;; Admin: Deactivate a song
(define-public (deactivate-song (song-id uint))
  (let
    (
      (song (unwrap! (get-song song-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set songs
      { song-id: song-id }
      (merge song { is-active: false })
    ))
  )
)

;; Admin: Update platform fee percentage
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u50) err-invalid-percentage) ;; Max 50% fee
    (ok (var-set platform-fee-percentage new-fee))
  )
)


;; title: play-tracking-and-attribution
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

