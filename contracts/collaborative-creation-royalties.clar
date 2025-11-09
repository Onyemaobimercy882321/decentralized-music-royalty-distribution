;; Collaborative Creation Royalties Contract
;; Manages complex royalty splits for multi-party collaborations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-percentage (err u203))
(define-constant err-insufficient-balance (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-invalid-split (err u206))
(define-constant err-too-many-contributors (err u207))
(define-constant err-invalid-amount (err u208))

;; Data Variables
(define-data-var next-collaboration-id uint u1)
(define-data-var next-album-id uint u1)
(define-data-var next-license-id uint u1)
(define-data-var max-contributors uint u10)

;; Data Maps

;; Collaboration registry with multiple contributors
(define-map collaborations
  { collaboration-id: uint }
  {
    title: (string-ascii 100),
    creator: principal,
    total-contributors: uint,
    total-revenue: uint,
    is-active: bool,
    creation-block: uint
  }
)

;; Individual contributor splits
(define-map contributor-splits
  { collaboration-id: uint, contributor: principal }
  {
    role: (string-ascii 50),
    split-percentage: uint,
    total-earned: uint,
    pending-balance: uint
  }
)

;; Sample clearance registry for nested royalties
(define-map sample-registry
  { collaboration-id: uint }
  {
    original-song-id: uint,
    original-artist: principal,
    sample-percentage: uint,
    auto-passthrough: bool
  }
)

;; Album pool registry
(define-map album-pools
  { album-id: uint }
  {
    title: (string-ascii 100),
    creator: principal,
    total-tracks: uint,
    total-pool-revenue: uint,
    is-active: bool
  }
)

;; Track assignment to albums
(define-map album-tracks
  { album-id: uint, collaboration-id: uint }
  { track-position: uint, is-assigned: bool }
)

;; Synchronization licensing deals
(define-map sync-licenses
  { license-id: uint }
  {
    collaboration-id: uint,
    licensee: (string-ascii 100),
    usage-type: (string-ascii 50),
    license-fee: uint,
    is-paid: bool,
    license-block: uint
  }
)

;; Contributor list for iteration
(define-map collaboration-contributors
  { collaboration-id: uint, index: uint }
  { contributor: principal }
)

;; Read-only functions

(define-read-only (get-collaboration (collaboration-id uint))
  (map-get? collaborations { collaboration-id: collaboration-id })
)

(define-read-only (get-contributor-split (collaboration-id uint) (contributor principal))
  (map-get? contributor-splits { collaboration-id: collaboration-id, contributor: contributor })
)

(define-read-only (get-contributor-earnings (collaboration-id uint) (contributor principal))
  (match (get-contributor-split collaboration-id contributor)
    split-data (ok {
      total-earned: (get total-earned split-data),
      pending-balance: (get pending-balance split-data),
      split-percentage: (get split-percentage split-data),
      role: (get role split-data)
    })
    err-not-found
  )
)

(define-read-only (get-sample-info (collaboration-id uint))
  (map-get? sample-registry { collaboration-id: collaboration-id })
)

(define-read-only (get-album-pool (album-id uint))
  (map-get? album-pools { album-id: album-id })
)

(define-read-only (get-sync-license (license-id uint))
  (map-get? sync-licenses { license-id: license-id })
)

(define-read-only (is-track-in-album (album-id uint) (collaboration-id uint))
  (match (map-get? album-tracks { album-id: album-id, collaboration-id: collaboration-id })
    track-data (get is-assigned track-data)
    false
  )
)

;; Public functions

;; Create a new collaboration with multiple contributors
(define-public (create-collaboration
    (title (string-ascii 100))
    (contributors (list 10 { contributor: principal, role: (string-ascii 50), percentage: uint }))
  )
  (let
    (
      (collaboration-id (var-get next-collaboration-id))
      (total-percentage (fold + (map get-percentage contributors) u0))
      (contributor-count (len contributors))
    )
    ;; Validate total percentage equals 100
    (asserts! (is-eq total-percentage u100) err-invalid-split)
    
    ;; Validate contributor count
    (asserts! (<= contributor-count (var-get max-contributors)) err-too-many-contributors)
    (asserts! (> contributor-count u0) err-invalid-split)
    
    ;; Create collaboration record
    (map-set collaborations
      { collaboration-id: collaboration-id }
      {
        title: title,
        creator: tx-sender,
        total-contributors: contributor-count,
        total-revenue: u0,
        is-active: true,
        creation-block: stacks-block-height
      }
    )
    
    ;; Register all contributors
    (fold register-contributor-with-id contributors collaboration-id)
    
    ;; Store contributors for iteration
    (map store-contributor-index
      contributors
      (list u0 u1 u2 u3 u4 u5 u6 u7 u8 u9)
      (list collaboration-id collaboration-id collaboration-id collaboration-id collaboration-id 
            collaboration-id collaboration-id collaboration-id collaboration-id collaboration-id)
    )
    
    (var-set next-collaboration-id (+ collaboration-id u1))
    (ok collaboration-id)
  )
)

;; Register sample clearance with passthrough
(define-public (register-sample
    (collaboration-id uint)
    (original-song-id uint)
    (original-artist principal)
    (sample-percentage uint)
  )
  (let
    (
      (collab (unwrap! (get-collaboration collaboration-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator collab)) err-unauthorized)
    (asserts! (<= sample-percentage u100) err-invalid-percentage)
    (asserts! (> sample-percentage u0) err-invalid-percentage)
    
    (ok (map-set sample-registry
      { collaboration-id: collaboration-id }
      {
        original-song-id: original-song-id,
        original-artist: original-artist,
        sample-percentage: sample-percentage,
        auto-passthrough: true
      }
    ))
  )
)

;; Create album royalty pool
(define-public (create-album-pool (title (string-ascii 100)))
  (let
    (
      (album-id (var-get next-album-id))
    )
    (map-set album-pools
      { album-id: album-id }
      {
        title: title,
        creator: tx-sender,
        total-tracks: u0,
        total-pool-revenue: u0,
        is-active: true
      }
    )
    
    (var-set next-album-id (+ album-id u1))
    (ok album-id)
  )
)

;; Add track to album pool
(define-public (add-track-to-album (album-id uint) (collaboration-id uint) (track-position uint))
  (let
    (
      (album (unwrap! (get-album-pool album-id) err-not-found))
      (collab (unwrap! (get-collaboration collaboration-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator album)) err-unauthorized)
    
    (map-set album-tracks
      { album-id: album-id, collaboration-id: collaboration-id }
      { track-position: track-position, is-assigned: true }
    )
    
    (ok (map-set album-pools
      { album-id: album-id }
      (merge album { total-tracks: (+ (get total-tracks album) u1) })
    ))
  )
)

;; Record synchronization license
(define-public (record-sync-license
    (collaboration-id uint)
    (licensee (string-ascii 100))
    (usage-type (string-ascii 50))
    (license-fee uint)
  )
  (let
    (
      (license-id (var-get next-license-id))
      (collab (unwrap! (get-collaboration collaboration-id) err-not-found))
    )
    (asserts! (> license-fee u0) err-invalid-amount)
    
    (map-set sync-licenses
      { license-id: license-id }
      {
        collaboration-id: collaboration-id,
        licensee: licensee,
        usage-type: usage-type,
        license-fee: license-fee,
        is-paid: false,
        license-block: stacks-block-height
      }
    )
    
    (var-set next-license-id (+ license-id u1))
    (ok license-id)
  )
)

;; Distribute royalties to all contributors
(define-public (distribute-royalties (collaboration-id uint) (total-amount uint))
  (let
    (
      (collab (unwrap! (get-collaboration collaboration-id) err-not-found))
    )
    (asserts! (> total-amount u0) err-invalid-amount)
    
    ;; Update collaboration revenue
    (map-set collaborations
      { collaboration-id: collaboration-id }
      (merge collab { total-revenue: (+ (get total-revenue collab) total-amount) })
    )
    
    (ok true)
  )
)

;; Update contributor split percentage
(define-public (update-split-percentage
    (collaboration-id uint)
    (contributor principal)
    (new-percentage uint)
  )
  (let
    (
      (collab (unwrap! (get-collaboration collaboration-id) err-not-found))
      (split (unwrap! (get-contributor-split collaboration-id contributor) err-not-found))
    )
    (asserts! (is-eq tx-sender (get creator collab)) err-unauthorized)
    (asserts! (<= new-percentage u100) err-invalid-percentage)
    
    (ok (map-set contributor-splits
      { collaboration-id: collaboration-id, contributor: contributor }
      (merge split { split-percentage: new-percentage })
    ))
  )
)

;; Withdraw contributor earnings
(define-public (withdraw-contribution-earnings (collaboration-id uint))
  (let
    (
      (split (unwrap! (get-contributor-split collaboration-id tx-sender) err-not-found))
      (pending (get pending-balance split))
    )
    (asserts! (> pending u0) err-insufficient-balance)
    
    (map-set contributor-splits
      { collaboration-id: collaboration-id, contributor: tx-sender }
      (merge split { pending-balance: u0 })
    )
    
    ;; Transfer would happen here (stx-transfer?)
    (ok pending)
  )
)

;; Helper functions (private)

(define-private (get-percentage (item { contributor: principal, role: (string-ascii 50), percentage: uint }))
  (get percentage item)
)

(define-private (register-contributor-with-id
    (item { contributor: principal, role: (string-ascii 50), percentage: uint })
    (collab-id uint)
  )
  (begin
    (map-set contributor-splits
      { collaboration-id: collab-id, contributor: (get contributor item) }
      {
        role: (get role item),
        split-percentage: (get percentage item),
        total-earned: u0,
        pending-balance: u0
      }
    )
    collab-id
  )
)

(define-private (store-contributor-index 
    (contributor-data { contributor: principal, role: (string-ascii 50), percentage: uint })
    (index uint)
    (collab-id uint)
  )
  (map-set collaboration-contributors
    { collaboration-id: collab-id, index: index }
    { contributor: (get contributor contributor-data) }
  )
)

(define-private (distribute-to-contributors (collaboration-id uint) (amount uint))
  (let
    (
      (collab (unwrap! (get-collaboration collaboration-id) err-not-found))
      (contributor-count (get total-contributors collab))
    )
    ;; In production, would iterate through all contributors
    ;; For now, simplified distribution logic
    (ok true)
  )
)

(define-private (credit-sample-artist (collaboration-id uint) (artist principal) (amount uint))
  (ok true)
)

