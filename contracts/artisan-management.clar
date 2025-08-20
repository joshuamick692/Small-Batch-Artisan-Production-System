;; Artisan Management Contract
;; Manages artisan qualifications and traditional technique verification

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ARTISAN-NOT-FOUND (err u201))
(define-constant ERR-ARTISAN-EXISTS (err u202))
(define-constant ERR-INVALID-INPUT (err u203))
(define-constant ERR-CERTIFICATION-NOT-FOUND (err u204))
(define-constant ERR-INVALID-RATING (err u205))
(define-constant ERR-TECHNIQUE-NOT-FOUND (err u206))

;; Data Variables
(define-data-var next-artisan-id uint u1)
(define-data-var next-certification-id uint u1)
(define-data-var next-technique-id uint u1)

;; Data Maps
(define-map artisans principal {
  id: uint,
  name: (string-ascii 100),
  specialties: (list 5 (string-ascii 50)),
  certifications: (list 10 uint),
  reputation-score: uint,
  total-ratings: uint,
  active: bool,
  joined-at: uint,
  bio: (string-ascii 500),
  location: (string-ascii 100)
})

(define-map certifications uint {
  id: uint,
  name: (string-ascii 100),
  description: (string-ascii 300),
  issuer: principal,
  artisan: principal,
  technique-id: (optional uint),
  issued-at: uint,
  expires-at: (optional uint),
  verified: bool,
  verification-data: (string-ascii 200)
})

(define-map traditional-techniques uint {
  id: uint,
  name: (string-ascii 100),
  description: (string-ascii 500),
  origin: (string-ascii 100),
  difficulty-level: uint,
  required-tools: (list 10 (string-ascii 50)),
  time-to-master: uint,
  documented-by: principal,
  created-at: uint,
  verified: bool
})

(define-map artisan-ratings {artisan: principal, rater: principal} {
  rating: uint,
  comment: (string-ascii 200),
  product-id: (optional uint),
  created-at: uint
})

(define-map technique-practitioners uint (list 50 principal))

(define-map artisan-specialization {artisan: principal, technique: uint} {
  proficiency-level: uint,
  years-experience: uint,
  certified: bool,
  last-updated: uint
})

;; Private Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER))

(define-private (is-registered-artisan (artisan principal))
  (is-some (map-get? artisans artisan)))

(define-private (calculate-reputation-score (artisan principal))
  (match (map-get? artisans artisan)
    artisan-data
    (if (> (get total-ratings artisan-data) u0)
      (/ (get reputation-score artisan-data) (get total-ratings artisan-data))
      u0)
    u0))

;; Public Functions

;; Register a new artisan
(define-public (register-artisan
  (name (string-ascii 100))
  (specialties (list 5 (string-ascii 50)))
  (bio (string-ascii 500))
  (location (string-ascii 100)))
  (let ((artisan-id (var-get next-artisan-id)))
    (asserts! (not (is-registered-artisan tx-sender)) ERR-ARTISAN-EXISTS)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len specialties) u0) ERR-INVALID-INPUT)

    (map-set artisans tx-sender {
      id: artisan-id,
      name: name,
      specialties: specialties,
      certifications: (list),
      reputation-score: u0,
      total-ratings: u0,
      active: true,
      joined-at: block-height,
      bio: bio,
      location: location
    })

    (var-set next-artisan-id (+ artisan-id u1))
    (ok artisan-id)))

;; Document a traditional technique
(define-public (document-technique
  (name (string-ascii 100))
  (description (string-ascii 500))
  (origin (string-ascii 100))
  (difficulty-level uint)
  (required-tools (list 10 (string-ascii 50)))
  (time-to-master uint))
  (let ((technique-id (var-get next-technique-id)))
    (asserts! (is-registered-artisan tx-sender) ERR-ARTISAN-NOT-FOUND)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)
    (asserts! (and (>= difficulty-level u1) (<= difficulty-level u10)) ERR-INVALID-INPUT)

    (map-set traditional-techniques technique-id {
      id: technique-id,
      name: name,
      description: description,
      origin: origin,
      difficulty-level: difficulty-level,
      required-tools: required-tools,
      time-to-master: time-to-master,
      documented-by: tx-sender,
      created-at: block-height,
      verified: false
    })

    (var-set next-technique-id (+ technique-id u1))
    (ok technique-id)))

;; Issue certification to artisan
(define-public (issue-certification
  (artisan principal)
  (name (string-ascii 100))
  (description (string-ascii 300))
  (technique-id (optional uint))
  (expires-at (optional uint))
  (verification-data (string-ascii 200)))
  (let ((cert-id (var-get next-certification-id))
        (artisan-data (unwrap! (map-get? artisans artisan) ERR-ARTISAN-NOT-FOUND)))
    (asserts! (is-registered-artisan tx-sender) ERR-ARTISAN-NOT-FOUND)
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)

    ;; Verify technique exists if provided
    (match technique-id
      tech-id (asserts! (is-some (map-get? traditional-techniques tech-id)) ERR-TECHNIQUE-NOT-FOUND)
      true)

    (map-set certifications cert-id {
      id: cert-id,
      name: name,
      description: description,
      issuer: tx-sender,
      artisan: artisan,
      technique-id: technique-id,
      issued-at: block-height,
      expires-at: expires-at,
      verified: false,
      verification-data: verification-data
    })

    ;; Add certification to artisan's list
    (let ((current-certs (get certifications artisan-data)))
      (map-set artisans artisan (merge artisan-data {
        certifications: (unwrap! (as-max-len? (append current-certs cert-id) u10) ERR-INVALID-INPUT)
      })))

    (var-set next-certification-id (+ cert-id u1))
    (ok cert-id)))

;; Verify certification (contract owner only)
(define-public (verify-certification (cert-id uint))
  (let ((cert (unwrap! (map-get? certifications cert-id) ERR-CERTIFICATION-NOT-FOUND)))
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (map-set certifications cert-id (merge cert {verified: true}))
    (ok true)))

;; Rate an artisan
(define-public (rate-artisan
  (artisan principal)
  (rating uint)
  (comment (string-ascii 200))
  (product-id (optional uint)))
  (let ((artisan-data (unwrap! (map-get? artisans artisan) ERR-ARTISAN-NOT-FOUND))
        (rating-key {artisan: artisan, rater: tx-sender}))
    (asserts! (not (is-eq tx-sender artisan)) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)

    ;; Check if already rated
    (let ((existing-rating (map-get? artisan-ratings rating-key))
          (new-total-score (+ (get reputation-score artisan-data) rating))
          (new-total-ratings (+ (get total-ratings artisan-data) u1)))

      (match existing-rating
        existing
        ;; Update existing rating
        (let ((old-rating (get rating existing))
              (adjusted-score (+ (- (get reputation-score artisan-data) old-rating) rating)))
          (map-set artisan-ratings rating-key {
            rating: rating,
            comment: comment,
            product-id: product-id,
            created-at: block-height
          })
          (map-set artisans artisan (merge artisan-data {
            reputation-score: adjusted-score
          })))
        ;; New rating
        (begin
          (map-set artisan-ratings rating-key {
            rating: rating,
            comment: comment,
            product-id: product-id,
            created-at: block-height
          })
          (map-set artisans artisan (merge artisan-data {
            reputation-score: new-total-score,
            total-ratings: new-total-ratings
          }))))

      (ok true))))

;; Add technique specialization
(define-public (add-technique-specialization
  (technique-id uint)
  (proficiency-level uint)
  (years-experience uint))
  (let ((technique (unwrap! (map-get? traditional-techniques technique-id) ERR-TECHNIQUE-NOT-FOUND))
        (spec-key {artisan: tx-sender, technique: technique-id}))
    (asserts! (is-registered-artisan tx-sender) ERR-ARTISAN-NOT-FOUND)
    (asserts! (and (>= proficiency-level u1) (<= proficiency-level u10)) ERR-INVALID-INPUT)

    (map-set artisan-specialization spec-key {
      proficiency-level: proficiency-level,
      years-experience: years-experience,
      certified: false,
      last-updated: block-height
    })

    ;; Add to technique practitioners list
    (let ((current-practitioners (default-to (list) (map-get? technique-practitioners technique-id))))
      (map-set technique-practitioners technique-id
        (unwrap! (as-max-len? (append current-practitioners tx-sender) u50) ERR-INVALID-INPUT)))

    (ok true)))

;; Update artisan profile
(define-public (update-artisan-profile
  (name (string-ascii 100))
  (bio (string-ascii 500))
  (location (string-ascii 100)))
  (let ((artisan-data (unwrap! (map-get? artisans tx-sender) ERR-ARTISAN-NOT-FOUND)))
    (asserts! (> (len name) u0) ERR-INVALID-INPUT)

    (map-set artisans tx-sender (merge artisan-data {
      name: name,
      bio: bio,
      location: location
    }))
    (ok true)))

;; Read-only Functions

;; Get artisan details
(define-read-only (get-artisan (artisan principal))
  (map-get? artisans artisan))

;; Get certification details
(define-read-only (get-certification (cert-id uint))
  (map-get? certifications cert-id))

;; Get traditional technique details
(define-read-only (get-traditional-technique (technique-id uint))
  (map-get? traditional-techniques technique-id))

;; Get artisan rating
(define-read-only (get-artisan-rating (artisan principal) (rater principal))
  (map-get? artisan-ratings {artisan: artisan, rater: rater}))

;; Get artisan specialization
(define-read-only (get-artisan-specialization (artisan principal) (technique-id uint))
  (map-get? artisan-specialization {artisan: artisan, technique: technique-id}))

;; Get technique practitioners
(define-read-only (get-technique-practitioners (technique-id uint))
  (default-to (list) (map-get? technique-practitioners technique-id)))

;; Calculate average rating
(define-read-only (get-artisan-average-rating (artisan principal))
  (ok (calculate-reputation-score artisan)))

;; Check if artisan is certified for technique
(define-read-only (is-artisan-certified (artisan principal) (technique-id uint))
  (match (map-get? artisan-specialization {artisan: artisan, technique: technique-id})
    spec (get certified spec)
    false))

;; Get artisan certifications
(define-read-only (get-artisan-certifications (artisan principal))
  (match (map-get? artisans artisan)
    artisan-data (get certifications artisan-data)
    (list)))

;; Get next IDs
(define-read-only (get-next-artisan-id)
  (var-get next-artisan-id))

(define-read-only (get-next-certification-id)
  (var-get next-certification-id))

(define-read-only (get-next-technique-id)
  (var-get next-technique-id))
