;; IdentityVault - Decentralized Identity Management
;; Self-sovereign identity, verifiable credentials, and privacy-preserving verification

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-revoked (err u103))
(define-constant err-expired (err u104))
(define-constant err-already-verified (err u105))

(define-data-var next-credential-id uint u1)
(define-data-var next-verification-id uint u1)
(define-data-var total-identities uint u0)

(define-map identities
  principal
  {
    did: (string-ascii 128),
    public-key-hash: (string-ascii 64),
    recovery-address: (optional principal),
    created-at: uint,
    last-updated: uint,
    verified: bool
  }
)

(define-map credentials
  uint
  {
    subject: principal,
    issuer: principal,
    credential-type: (string-ascii 64),
    claims-hash: (string-ascii 64),
    issued-at: uint,
    expires-at: (optional uint),
    revoked: bool,
    revoked-at: (optional uint)
  }
)

(define-map user-credentials
  principal
  (list 50 uint)
)

(define-map verifiers
  principal
  {
    organization: (string-ascii 128),
    verified: bool,
    credentials-issued: uint,
    reputation: uint
  }
)

(define-map verification-requests
  uint
  {
    subject: principal,
    verifier: principal,
    credential-types: (list 5 (string-ascii 64)),
    status: (string-ascii 16),
    requested-at: uint,
    completed-at: (optional uint)
  }
)

(define-map trusted-issuers
  {credential-type: (string-ascii 64), issuer: principal}
  {
    approved: bool,
    approved-by: principal,
    approved-at: uint
  }
)

(define-map privacy-settings
  principal
  {
    public-profile: bool,
    discoverable: bool,
    allowed-verifiers: (list 20 principal)
  }
)

(define-public (create-identity
    (did (string-ascii 128))
    (public-key-hash (string-ascii 64))
    (recovery-address (optional principal)))
  (begin
    (asserts! (is-none (map-get? identities tx-sender)) err-already-verified)

    (map-set identities tx-sender {
      did: did,
      public-key-hash: public-key-hash,
      recovery-address: recovery-address,
      created-at: block-height,
      last-updated: block-height,
      verified: false
    })

    (var-set total-identities (+ (var-get total-identities) u1))

    (print {event: "identity-created", subject: tx-sender})
    (ok true)
  )
)

(define-public (register-verifier (organization (string-ascii 128)))
  (begin
    (map-set verifiers tx-sender {
      organization: organization,
      verified: false,
      credentials-issued: u0,
      reputation: u100
    })

    (print {event: "verifier-registered", verifier: tx-sender})
    (ok true)
  )
)

(define-public (issue-credential
    (subject principal)
    (credential-type (string-ascii 64))
    (claims-hash (string-ascii 64))
    (expiry-blocks (optional uint)))
  (let (
    (credential-id (var-get next-credential-id))
    (existing-credentials (default-to (list) (map-get? user-credentials subject)))
  )
    (asserts! (is-some (map-get? verifiers tx-sender)) err-unauthorized)
    (asserts! (is-some (map-get? identities subject)) err-not-found)

    (map-set credentials credential-id {
      subject: subject,
      issuer: tx-sender,
      credential-type: credential-type,
      claims-hash: claims-hash,
      issued-at: block-height,
      expires-at: (match expiry-blocks
        blocks (some (+ block-height blocks))
        none),
      revoked: false,
      revoked-at: none
    })

    (map-set user-credentials subject
      (unwrap-panic (as-max-len? (append existing-credentials credential-id) u50)))

    (var-set next-credential-id (+ credential-id u1))

    (let ((verifier (unwrap! (map-get? verifiers tx-sender) err-not-found)))
      (map-set verifiers tx-sender
        (merge verifier {credentials-issued: (+ (get credentials-issued verifier) u1)}))
    )

    (print {event: "credential-issued", credential-id: credential-id, subject: subject})
    (ok credential-id)
  )
)

(define-public (revoke-credential (credential-id uint))
  (let ((credential (unwrap! (map-get? credentials credential-id) err-not-found)))
    (asserts! (is-eq (get issuer credential) tx-sender) err-unauthorized)
    (asserts! (not (get revoked credential)) err-revoked)

    (map-set credentials credential-id
      (merge credential {
        revoked: true,
        revoked-at: (some block-height)
      }))

    (print {event: "credential-revoked", credential-id: credential-id})
    (ok true)
  )
)

(define-public (request-verification
    (verifier principal)
    (credential-types (list 5 (string-ascii 64))))
  (let ((verification-id (var-get next-verification-id)))
    (asserts! (is-some (map-get? identities tx-sender)) err-not-found)
    (asserts! (is-some (map-get? verifiers verifier)) err-not-found)

    (map-set verification-requests verification-id {
      subject: tx-sender,
      verifier: verifier,
      credential-types: credential-types,
      status: "pending",
      requested-at: block-height,
      completed-at: none
    })

    (var-set next-verification-id (+ verification-id u1))

    (print {event: "verification-requested", verification-id: verification-id, verifier: verifier})
    (ok verification-id)
  )
)

(define-public (complete-verification (verification-id uint) (approved bool))
  (let ((request (unwrap! (map-get? verification-requests verification-id) err-not-found)))
    (asserts! (is-eq (get verifier request) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status request) "pending") err-already-verified)

    (map-set verification-requests verification-id
      (merge request {
        status: (if approved "approved" "rejected"),
        completed-at: (some block-height)
      }))

    (if approved
      (let ((identity (unwrap! (map-get? identities (get subject request)) err-not-found)))
        (map-set identities (get subject request)
          (merge identity {verified: true, last-updated: block-height}))
      )
      true
    )

    (print {event: "verification-completed", verification-id: verification-id, approved: approved})
    (ok true)
  )
)

(define-public (approve-issuer
    (credential-type (string-ascii 64))
    (issuer principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set trusted-issuers {credential-type: credential-type, issuer: issuer} {
      approved: true,
      approved-by: tx-sender,
      approved-at: block-height
    })

    (print {event: "issuer-approved", credential-type: credential-type, issuer: issuer})
    (ok true)
  )
)

(define-public (update-privacy-settings
    (public-profile bool)
    (discoverable bool)
    (allowed-verifiers (list 20 principal)))
  (begin
    (asserts! (is-some (map-get? identities tx-sender)) err-not-found)

    (map-set privacy-settings tx-sender {
      public-profile: public-profile,
      discoverable: discoverable,
      allowed-verifiers: allowed-verifiers
    })

    (print {event: "privacy-updated", subject: tx-sender})
    (ok true)
  )
)

(define-public (update-identity
    (new-public-key-hash (string-ascii 64))
    (new-recovery-address (optional principal)))
  (let ((identity (unwrap! (map-get? identities tx-sender) err-not-found)))
    (map-set identities tx-sender
      (merge identity {
        public-key-hash: new-public-key-hash,
        recovery-address: new-recovery-address,
        last-updated: block-height
      }))

    (print {event: "identity-updated", subject: tx-sender})
    (ok true)
  )
)

(define-public (recover-identity (old-address principal))
  (let ((identity (unwrap! (map-get? identities old-address) err-not-found)))
    (asserts! (is-eq (unwrap-panic (get recovery-address identity)) tx-sender) err-unauthorized)

    (map-delete identities old-address)

    (map-set identities tx-sender
      (merge identity {
        recovery-address: none,
        last-updated: block-height
      }))

    (print {event: "identity-recovered", old-address: old-address, new-address: tx-sender})
    (ok true)
  )
)

(define-read-only (get-identity (subject principal))
  (map-get? identities subject)
)

(define-read-only (get-credential (credential-id uint))
  (map-get? credentials credential-id)
)

(define-read-only (get-user-credentials (subject principal))
  (ok (default-to (list) (map-get? user-credentials subject)))
)

(define-read-only (get-verifier (verifier principal))
  (map-get? verifiers verifier)
)

(define-read-only (get-verification-request (verification-id uint))
  (map-get? verification-requests verification-id)
)

(define-read-only (is-credential-valid (credential-id uint))
  (match (map-get? credentials credential-id)
    credential (ok (and
      (not (get revoked credential))
      (match (get expires-at credential)
        expiry (< block-height expiry)
        true
      )
    ))
    err-not-found
  )
)

(define-read-only (is-issuer-trusted (credential-type (string-ascii 64)) (issuer principal))
  (match (map-get? trusted-issuers {credential-type: credential-type, issuer: issuer})
    entry (ok (get approved entry))
    (ok false)
  )
)

(define-read-only (get-privacy-settings (subject principal))
  (map-get? privacy-settings subject)
)

(define-read-only (get-platform-stats)
  (ok {
    total-identities: (var-get total-identities),
    total-credentials: (- (var-get next-credential-id) u1)
  })
)
