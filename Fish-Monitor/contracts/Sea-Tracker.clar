;; Marine Fisheries Sustainability Tracker Smart Contract
;; A blockchain-based certification and monitoring system for sustainable commercial fishing operations.
;; This contract enables transparent tracking of fishing activities, enforces catch quotas, validates
;; sustainability practices, and incentivizes responsible fishing through a reward mechanism.
;; It provides regulatory authorities and fishers with a tamper-proof record of marine resource management.

;; The authorized administrator principal who manages regulatory rules and certification issuance
(define-constant administrative-authority tx-sender)

;; Authorization and entity validation error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-FISHER-NOT-FOUND (err u101))
(define-constant ERR-FISHER-ALREADY-REGISTERED (err u102))
(define-constant ERR-CERTIFICATION-NOT-FOUND (err u106))
(define-constant ERR-CERTIFICATION-EXPIRED (err u107))

;; Input parameter validation error codes
(define-constant ERR-INVALID-COORDINATES (err u103))
(define-constant ERR-INVALID-CATCH-AMOUNT (err u104))
(define-constant ERR-INVALID-SPECIES-NAME (err u111))
(define-constant ERR-INVALID-DATA (err u114))

;; Business logic enforcement error codes
(define-constant ERR-QUOTA-EXCEEDED (err u105))
(define-constant ERR-INSUFFICIENT-SUSTAINABILITY-SCORE (err u108))
(define-constant ERR-REWARD-CALCULATION-FAILED (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))
(define-constant ERR-SEASON-CLOSED (err u112))
(define-constant ERR-EQUIPMENT-NOT-APPROVED (err u113))

;; Minimum sustainability score required for certification eligibility
(define-constant minimum-certification-threshold u70)

;; Maximum possible sustainability score that can be achieved
(define-constant maximum-sustainability-rating u100)

;; Number of blocks a certification remains valid before expiration
(define-constant certification-duration-blocks u365)

;; Multiplier applied when calculating fisher rewards based on performance
(define-constant sustainability-reward-factor u10)

;; Geographic boundary constraints for latitude validation
(define-constant maximum-latitude-degrees 90)
(define-constant minimum-latitude-degrees -90)

;; Geographic boundary constraints for longitude validation
(define-constant maximum-longitude-degrees 180)
(define-constant minimum-longitude-degrees -180)

;; Maximum allowable annual catch quota for any species
(define-constant maximum-yearly-quota-limit u1000000)

;; Maximum catch amount allowed per individual fishing trip
(define-constant maximum-single-trip-catch u10000)

;; Maximum environmental impact score for fishing equipment
(define-constant maximum-environmental-impact u100)

;; Comprehensive profile data for each registered commercial fisher
(define-map commercial-fisher-registry
    { fisher-address: principal }
    {
        fisher-full-name: (string-ascii 50),
        vessel-registration-name: (string-ascii 50),
        commercial-license-id: (string-ascii 20),
        initial-registration-block: uint,
        active-status: bool,
        cumulative-catch-weight: uint,
        current-sustainability-rating: uint,
        most-recent-activity-block: uint
    }
)

;; Registry of all sustainability certifications issued to fishers
(define-map sustainability-certification-records
    { certification-identifier: uint }
    {
        certified-fisher-address: principal,
        certification-issue-block: uint,
        certification-expiration-block: uint,
        certification-category: (string-ascii 30),
        certification-score-value: uint,
        certification-issuing-authority: principal,
        certification-active-status: bool
    }
)

;; Detailed log of all fishing activities for audit and compliance purposes
(define-map fishing-activity-log
    { activity-log-identifier: uint }
    {
        fisher-address: principal,
        activity-recorded-block: uint,
        caught-species-name: (string-ascii 30),
        total-catch-weight: uint,
        fishing-location-latitude: int,
        fishing-location-longitude: int,
        fishing-equipment-used: (string-ascii 30),
        trip-sustainability-score: uint
    }
)

;; Regulatory quota limits and seasonal restrictions for fish species
(define-map species-quota-regulations
    { regulated-species-name: (string-ascii 30) }
    {
        allocated-annual-quota: uint,
        consumed-quota-amount: uint,
        fishing-season-opening-block: uint,
        fishing-season-closing-block: uint,
        minimum-legal-size-centimeters: uint
    }
)

;; Approved fishing equipment catalog with sustainability assessments
(define-map approved-fishing-equipment
    { equipment-type-name: (string-ascii 30) }
    {
        equipment-sustainability-score: uint,
        regulatory-approval-status: bool,
        equipment-environmental-impact: uint
    }
)

;; Sequential counter for generating unique certification identifiers
(define-data-var certification-id-counter uint u1)

;; Sequential counter for generating unique activity log identifiers
(define-data-var activity-log-id-counter uint u1)

;; Total count of fishers registered in the certification system
(define-data-var registered-fishers-total uint u0)

;; Cumulative sum of all sustainability rewards distributed to fishers
(define-data-var cumulative-rewards-distributed uint u0)

;; Validates that a standard text field contains at least one character
(define-private (validate-text-field-not-empty (input-text (string-ascii 50)))
    (> (len input-text) u0)
)

;; Validates that a short text field is not an empty string
(define-private (validate-short-text-not-empty (input-text (string-ascii 30)))
    (> (len input-text) u0)
)

;; Validates that a license identifier is properly formatted and non-empty
(define-private (validate-license-format (license-input (string-ascii 20)))
    (> (len license-input) u0)
)

;; Validates that a principal address is not the designated burn address
(define-private (validate-principal-not-burn-address (address-input principal))
    (not (is-eq address-input 'SP000000000000000000002Q6VF78))
)

;; Validates that a sustainability score meets minimum certification requirements
(define-private (validate-sustainability-score-range (score-value uint))
    (and (>= score-value minimum-certification-threshold) (<= score-value maximum-sustainability-rating))
)

;; Validates that a quota allocation is within acceptable operational limits
(define-private (validate-quota-within-limits (quota-amount uint))
    (and (> quota-amount u0) (<= quota-amount maximum-yearly-quota-limit))
)

;; Validates that a catch amount is positive and within per-trip restrictions
(define-private (validate-catch-amount-acceptable (catch-weight uint))
    (and (> catch-weight u0) (<= catch-weight maximum-single-trip-catch))
)

;; Validates that an environmental impact assessment score is within valid range
(define-private (validate-impact-score-range (impact-value uint))
    (<= impact-value maximum-environmental-impact)
)

;; Registers a new commercial fisher with vessel and licensing credentials
(define-public (register-new-fisher (fisher-name (string-ascii 50)) 
                                     (vessel-name (string-ascii 50)) 
                                     (license-number (string-ascii 20)))
    (let ((registering-fisher-address tx-sender))
        ;; Validate all registration input parameters are properly formatted
        (asserts! (validate-text-field-not-empty fisher-name) ERR-INVALID-DATA)
        (asserts! (validate-text-field-not-empty vessel-name) ERR-INVALID-DATA)
        (asserts! (validate-license-format license-number) ERR-INVALID-DATA)
        (asserts! (is-none (map-get? commercial-fisher-registry { fisher-address: registering-fisher-address })) ERR-FISHER-ALREADY-REGISTERED)
        
        ;; Initialize new fisher profile with default sustainability metrics
        (map-set commercial-fisher-registry 
            { fisher-address: registering-fisher-address }
            {
                fisher-full-name: fisher-name,
                vessel-registration-name: vessel-name,
                commercial-license-id: license-number,
                initial-registration-block: block-height,
                active-status: true,
                cumulative-catch-weight: u0,
                current-sustainability-rating: u0,
                most-recent-activity-block: block-height
            }
        )
        (var-set registered-fishers-total (+ (var-get registered-fishers-total) u1))
        (ok registering-fisher-address)
    )
)

;; Issues a sustainability certification to a fisher who meets qualification criteria
(define-public (grant-sustainability-certification (recipient-fisher-address principal) 
                                                    (certification-type (string-ascii 30)) 
                                                    (awarded-score uint))
    (let ((new-certification-id (var-get certification-id-counter))
          (current-block-height block-height)
          (calculated-expiration-block (+ block-height certification-duration-blocks)))
        ;; Verify the caller has administrative authority to issue certifications
        (asserts! (is-eq tx-sender administrative-authority) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-not-burn-address recipient-fisher-address) ERR-INVALID-DATA)
        (asserts! (validate-short-text-not-empty certification-type) ERR-INVALID-DATA)
        (asserts! (validate-sustainability-score-range awarded-score) ERR-INSUFFICIENT-SUSTAINABILITY-SCORE)
        (asserts! (is-some (map-get? commercial-fisher-registry { fisher-address: recipient-fisher-address })) ERR-FISHER-NOT-FOUND)
        
        ;; Create new certification record with validity period tracking
        (map-set sustainability-certification-records
            { certification-identifier: new-certification-id }
            {
                certified-fisher-address: recipient-fisher-address,
                certification-issue-block: current-block-height,
                certification-expiration-block: calculated-expiration-block,
                certification-category: certification-type,
                certification-score-value: awarded-score,
                certification-issuing-authority: tx-sender,
                certification-active-status: true
            }
        )
        (var-set certification-id-counter (+ new-certification-id u1))
        (ok new-certification-id)
    )
)

;; Records a completed fishing trip with comprehensive catch and location information
(define-public (record-completed-fishing-trip (species-caught (string-ascii 30))
                                               (catch-weight-amount uint)
                                               (latitude-coordinate int)
                                               (longitude-coordinate int)
                                               (equipment-type-used (string-ascii 30)))
    (let ((new-activity-log-id (var-get activity-log-id-counter))
          (fisher-profile-data (unwrap! (map-get? commercial-fisher-registry { fisher-address: tx-sender }) ERR-FISHER-NOT-FOUND))
          (species-quota-data (map-get? species-quota-regulations { regulated-species-name: species-caught }))
          (equipment-approval-data (map-get? approved-fishing-equipment { equipment-type-name: equipment-type-used })))
        
        ;; Verify all fishing trip data meets regulatory validation requirements
        (asserts! (validate-short-text-not-empty species-caught) ERR-INVALID-DATA)
        (asserts! (validate-catch-amount-acceptable catch-weight-amount) ERR-INVALID-CATCH-AMOUNT)
        (asserts! (validate-short-text-not-empty equipment-type-used) ERR-INVALID-DATA)
        
        ;; Verify geographic coordinates fall within acceptable fishing zone boundaries
        (asserts! (and (<= latitude-coordinate maximum-latitude-degrees) (>= latitude-coordinate minimum-latitude-degrees)) ERR-INVALID-COORDINATES)
        (asserts! (and (<= longitude-coordinate maximum-longitude-degrees) (>= longitude-coordinate minimum-longitude-degrees)) ERR-INVALID-COORDINATES)
        
        ;; Ensure catch amount does not exceed remaining species quota allocation
        (match species-quota-data
            quota-record (asserts! (<= (+ (get consumed-quota-amount quota-record) catch-weight-amount) (get allocated-annual-quota quota-record)) ERR-QUOTA-EXCEEDED)
            true
        )
        
        ;; Verify fishing equipment is approved for regulatory compliance
        (match equipment-approval-data
            equipment-record (asserts! (get regulatory-approval-status equipment-record) ERR-EQUIPMENT-NOT-APPROVED)
            false
        )
        
        ;; Calculate sustainability score for trip based on approved equipment rating
        (let ((calculated-trip-sustainability-score (match equipment-approval-data
                                                       equipment-record (get equipment-sustainability-score equipment-record)
                                                       u50)))
            
            ;; Store comprehensive fishing trip details in activity log
            (map-set fishing-activity-log
                { activity-log-identifier: new-activity-log-id }
                {
                    fisher-address: tx-sender,
                    activity-recorded-block: block-height,
                    caught-species-name: species-caught,
                    total-catch-weight: catch-weight-amount,
                    fishing-location-latitude: latitude-coordinate,
                    fishing-location-longitude: longitude-coordinate,
                    fishing-equipment-used: equipment-type-used,
                    trip-sustainability-score: calculated-trip-sustainability-score
                }
            )
            
            ;; Update fisher profile with new cumulative statistics and recalculated sustainability rating
            (map-set commercial-fisher-registry
                { fisher-address: tx-sender }
                (merge fisher-profile-data {
                    cumulative-catch-weight: (+ (get cumulative-catch-weight fisher-profile-data) catch-weight-amount),
                    current-sustainability-rating: (/ (+ (* (get current-sustainability-rating fisher-profile-data) (get cumulative-catch-weight fisher-profile-data))
                                                        (* calculated-trip-sustainability-score catch-weight-amount))
                                                     (+ (get cumulative-catch-weight fisher-profile-data) catch-weight-amount)),
                    most-recent-activity-block: block-height
                })
            )
            
            ;; Update species quota consumption tracking for regulatory monitoring
            (match species-quota-data
                quota-record (map-set species-quota-regulations
                               { regulated-species-name: species-caught }
                               (merge quota-record {
                                   consumed-quota-amount: (+ (get consumed-quota-amount quota-record) catch-weight-amount)
                               }))
                true
            )
            
            (var-set activity-log-id-counter (+ new-activity-log-id u1))
            (ok new-activity-log-id)
        )
    )
)

;; Calculates sustainability reward amount based on fisher performance metrics
(define-public (compute-fisher-sustainability-reward (fisher-to-evaluate principal))
    (let ((fisher-profile-data (unwrap! (map-get? commercial-fisher-registry { fisher-address: fisher-to-evaluate }) ERR-FISHER-NOT-FOUND))
          (fisher-sustainability-score (get current-sustainability-rating fisher-profile-data))
          (fisher-total-catch (get cumulative-catch-weight fisher-profile-data)))
        ;; Verify fisher address is valid and meets minimum sustainability criteria
        (asserts! (validate-principal-not-burn-address fisher-to-evaluate) ERR-INVALID-DATA)
        (asserts! (>= fisher-sustainability-score minimum-certification-threshold) ERR-INSUFFICIENT-SUSTAINABILITY-SCORE)
        
        ;; Calculate reward based on catch volume weighted by sustainability performance
        (let ((calculated-reward-amount (* (* fisher-total-catch fisher-sustainability-score) sustainability-reward-factor)))
            (asserts! (> calculated-reward-amount u0) ERR-REWARD-CALCULATION-FAILED)
            (var-set cumulative-rewards-distributed (+ (var-get cumulative-rewards-distributed) calculated-reward-amount))
            (ok calculated-reward-amount)
        )
    )
)

;; Establishes regulatory catch limits and seasonal restrictions for a fish species
(define-public (establish-species-quota-regulations (target-species (string-ascii 30))
                                                     (annual-quota-limit uint)
                                                     (season-opening-block uint)
                                                     (season-closing-block uint)
                                                     (minimum-size-requirement uint))
    (begin
        ;; Verify caller possesses regulatory authority to set quota parameters
        (asserts! (is-eq tx-sender administrative-authority) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-short-text-not-empty target-species) ERR-INVALID-DATA)
        (asserts! (validate-quota-within-limits annual-quota-limit) ERR-INVALID-DATA)
        (asserts! (> season-closing-block season-opening-block) ERR-INVALID-DATA)
        (asserts! (> minimum-size-requirement u0) ERR-INVALID-DATA)
        
        ;; Create or update quota regulations with seasonal management parameters
        (map-set species-quota-regulations
            { regulated-species-name: target-species }
            {
                allocated-annual-quota: annual-quota-limit,
                consumed-quota-amount: u0,
                fishing-season-opening-block: season-opening-block,
                fishing-season-closing-block: season-closing-block,
                minimum-legal-size-centimeters: minimum-size-requirement
            }
        )
        (ok true)
    )
)

;; Registers fishing equipment with sustainability rating and environmental assessment
(define-public (register-approved-fishing-gear (gear-equipment-name (string-ascii 30))
                                                (sustainability-rating-score uint)
                                                (environmental-impact-score uint))
    (begin
        ;; Verify caller possesses regulatory authority to approve equipment
        (asserts! (is-eq tx-sender administrative-authority) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-short-text-not-empty gear-equipment-name) ERR-INVALID-DATA)
        (asserts! (validate-sustainability-score-range sustainability-rating-score) ERR-INVALID-DATA)
        (asserts! (validate-impact-score-range environmental-impact-score) ERR-INVALID-DATA)
        
        ;; Add equipment to approved registry with sustainability metrics
        (map-set approved-fishing-equipment
            { equipment-type-name: gear-equipment-name }
            {
                equipment-sustainability-score: sustainability-rating-score,
                regulatory-approval-status: true,
                equipment-environmental-impact: environmental-impact-score
            }
        )
        (ok true)
    )
)

;; Revokes a previously issued certification due to compliance violations
(define-public (revoke-fisher-certification (certification-id-to-revoke uint))
    (let ((certification-record (unwrap! (map-get? sustainability-certification-records { certification-identifier: certification-id-to-revoke }) ERR-CERTIFICATION-NOT-FOUND)))
        ;; Verify caller possesses regulatory authority to revoke certifications
        (asserts! (is-eq tx-sender administrative-authority) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> certification-id-to-revoke u0) ERR-INVALID-DATA)
        
        ;; Invalidate certification while preserving historical audit trail
        (map-set sustainability-certification-records
            { certification-identifier: certification-id-to-revoke }
            (merge certification-record { certification-active-status: false })
        )
        (ok true)
    )
)

;; Determines whether a fisher currently holds any valid active certifications
(define-read-only (verify-fisher-has-active-certification (fisher-to-check principal))
    (let ((maximum-certification-id (var-get certification-id-counter)))
        (or 
            (check-single-certification-validity fisher-to-check u1 maximum-certification-id)
            (check-single-certification-validity fisher-to-check u2 maximum-certification-id)
            (check-single-certification-validity fisher-to-check u3 maximum-certification-id)
            (check-single-certification-validity fisher-to-check u4 maximum-certification-id)
            (check-single-certification-validity fisher-to-check u5 maximum-certification-id)
            (check-single-certification-validity fisher-to-check u6 maximum-certification-id)
            (check-single-certification-validity fisher-to-check u7 maximum-certification-id)
            (check-single-certification-validity fisher-to-check u8 maximum-certification-id)
            (check-single-certification-validity fisher-to-check u9 maximum-certification-id)
            (check-single-certification-validity fisher-to-check u10 maximum-certification-id)
        )
    )
)

;; Helper function verifying validity of a specific certification for a fisher
(define-private (check-single-certification-validity (fisher-address principal) (certification-id-to-check uint) (maximum-id-value uint))
    (if (>= certification-id-to-check maximum-id-value)
        false
        (match (map-get? sustainability-certification-records { certification-identifier: certification-id-to-check })
            certification-data (and (is-eq (get certified-fisher-address certification-data) fisher-address)
                                   (get certification-active-status certification-data)
                                   (> (get certification-expiration-block certification-data) block-height))
            false
        )
    )
)

;; Validates a specific certification identifier for a given fisher address
(define-read-only (validate-specific-fisher-certification (fisher-to-validate principal) (certification-id-to-validate uint))
    (match (map-get? sustainability-certification-records { certification-identifier: certification-id-to-validate })
        certification-data (and (is-eq (get certified-fisher-address certification-data) fisher-to-validate)
                               (get certification-active-status certification-data)
                               (> (get certification-expiration-block certification-data) block-height))
        false
    )
)

;; Retrieves complete profile information for a registered fisher
(define-read-only (retrieve-fisher-profile-data (fisher-lookup-address principal))
    (map-get? commercial-fisher-registry { fisher-address: fisher-lookup-address })
)

;; Retrieves detailed information for a specific certification record
(define-read-only (retrieve-certification-details (certification-lookup-id uint))
    (map-get? sustainability-certification-records { certification-identifier: certification-lookup-id })
)

;; Retrieves detailed information for a specific fishing activity record
(define-read-only (retrieve-activity-log-details (activity-lookup-id uint))
    (map-get? fishing-activity-log { activity-log-identifier: activity-lookup-id })
)

;; Retrieves quota regulations and current status for a fish species
(define-read-only (retrieve-species-quota-data (species-lookup-name (string-ascii 30)))
    (map-get? species-quota-regulations { regulated-species-name: species-lookup-name })
)

;; Retrieves approval status and ratings for fishing equipment
(define-read-only (retrieve-equipment-approval-data (equipment-lookup-name (string-ascii 30)))
    (map-get? approved-fishing-equipment { equipment-type-name: equipment-lookup-name })
)

;; Retrieves comprehensive system-wide operational statistics and metrics
(define-read-only (retrieve-system-statistics)
    {
        total-registered-fishers: (var-get registered-fishers-total),
        next-certification-id: (var-get certification-id-counter),
        next-activity-log-id: (var-get activity-log-id-counter),
        total-rewards-distributed: (var-get cumulative-rewards-distributed),
        system-administrator: administrative-authority
    }
)