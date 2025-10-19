;; Maritime Port Operations Manager Smart Contract
;; A comprehensive blockchain-based system for managing port infrastructure, vessel traffic, 
;; cargo operations, and berth allocation with role-based access control and audit trails

;; Error codes for operation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-BERTH-NOT-FOUND (err u101))
(define-constant ERR-BERTH-ALREADY-OCCUPIED (err u102))
(define-constant ERR-BERTH-NOT-OCCUPIED (err u103))
(define-constant ERR-INVALID-VESSEL-ID (err u104))
(define-constant ERR-VESSEL-ALREADY-EXISTS (err u105))
(define-constant ERR-VESSEL-NOT-FOUND (err u106))
(define-constant ERR-CARGO-NOT-FOUND (err u107))
(define-constant ERR-CARGO-ALREADY-EXISTS (err u108))
(define-constant ERR-INVALID-CARGO-STATUS (err u109))
(define-constant ERR-BERTH-ALREADY-EXISTS (err u110))
(define-constant ERR-INSUFFICIENT-BERTH-CAPACITY (err u111))
(define-constant ERR-INVALID-TIME-SLOT (err u112))
(define-constant ERR-BOOKING-NOT-FOUND (err u113))
(define-constant ERR-BOOKING-ALREADY-EXISTS (err u114))
(define-constant ERR-INVALID-BOOKING-STATUS (err u115))
(define-constant ERR-INVALID-INPUT (err u116))
(define-constant ERR-INVALID-DIMENSIONS (err u117))
(define-constant ERR-INVALID-FEE (err u118))
(define-constant ERR-INVALID-WEIGHT (err u119))
(define-constant ERR-INVALID-VOLUME (err u120))
(define-constant ERR-AUTHORITY-ALREADY-EXISTS (err u121))
(define-constant ERR-AUTHORITY-NOT-FOUND (err u122))

;; System configuration constants
(define-constant contract-owner tx-sender)
(define-constant max-berth-capacity u10000)
(define-constant min-booking-duration u1)
(define-constant max-booking-duration u168)
(define-constant max-dock-fee u1000000)
(define-constant max-dimensions u50000)
(define-constant max-weight u1000000000)
(define-constant max-volume u10000000)
(define-constant max-insurance-value u1000000000000)

;; Berth status indicators
(define-constant berth-status-available u1)
(define-constant berth-status-occupied u2)
(define-constant berth-status-maintenance u3)

;; Vessel status indicators
(define-constant vessel-status-docked u1)
(define-constant vessel-status-anchored u2)
(define-constant vessel-status-departed u3)

;; Cargo status indicators
(define-constant cargo-status-pending u1)
(define-constant cargo-status-loading u2)
(define-constant cargo-status-loaded u3)
(define-constant cargo-status-unloading u4)
(define-constant cargo-status-unloaded u5)
(define-constant cargo-status-cleared u6)

;; Booking status indicators
(define-constant booking-status-pending u1)
(define-constant booking-status-confirmed u2)
(define-constant booking-status-active u3)
(define-constant booking-status-completed u4)
(define-constant booking-status-cancelled u5)

;; Storage for berth infrastructure information
(define-map berths
  { berth-identifier: uint }
  {
    berth-name: (string-ascii 50),
    maximum-capacity: uint,
    current-status: uint,
    assigned-vessel-id: (optional uint),
    hourly-docking-fee: uint,
    berth-classification: (string-ascii 20),
    water-depth: uint,
    berth-length: uint,
    berth-width: uint,
    creation-timestamp: uint,
    modification-timestamp: uint
  }
)

;; Storage for vessel registration and tracking
(define-map vessels
  { vessel-identifier: uint }
  {
    vessel-name: (string-ascii 100),
    international-maritime-org-number: (string-ascii 20),
    vessel-owner: principal,
    vessel-classification: (string-ascii 30),
    vessel-length: uint,
    vessel-beam: uint,
    vessel-draft: uint,
    vessel-gross-tonnage: uint,
    current-status: uint,
    assigned-berth-id: (optional uint),
    port-arrival-timestamp: (optional uint),
    port-departure-timestamp: (optional uint),
    registration-timestamp: uint,
    status-update-timestamp: uint
  }
)

;; Storage for cargo manifest and tracking
(define-map cargo
  { cargo-identifier: uint }
  {
    cargo-description: (string-ascii 200),
    cargo-weight: uint,
    cargo-volume: uint,
    cargo-classification: (string-ascii 50),
    shipping-party: principal,
    receiving-party: principal,
    transporting-vessel-id: uint,
    current-status: uint,
    storage-berth-id: (optional uint),
    customs-clearance-status: bool,
    declared-insurance-value: uint,
    special-handling-instructions: (string-ascii 300),
    manifest-creation-timestamp: uint,
    manifest-update-timestamp: uint
  }
)

;; Storage for berth reservation system
(define-map berth-bookings
  { booking-identifier: uint }
  {
    reserved-berth-id: uint,
    reserved-for-vessel-id: uint,
    booking-party: principal,
    reservation-start-time: uint,
    reservation-end-time: uint,
    calculated-total-fee: uint,
    booking-status: uint,
    additional-requirements: (string-ascii 200),
    booking-creation-timestamp: uint,
    booking-update-timestamp: uint
  }
)

;; Storage for port authority access control
(define-map port-authorities
  { authority-principal: principal }
  {
    authority-role: (string-ascii 50),
    permission-level: uint,
    is-active: bool,
    assignment-timestamp: uint
  }
)

;; Storage for operation audit trail
(define-map operation-logs
  { log-identifier: uint }
  {
    operation-category: (string-ascii 50),
    affected-entity-id: uint,
    affected-entity-type: (string-ascii 20),
    operating-principal: principal,
    operation-details: (string-ascii 500),
    operation-timestamp: uint
  }
)

;; State tracking variables for ID generation
(define-data-var next-berth-identifier uint u1)
(define-data-var next-vessel-identifier uint u1)
(define-data-var next-cargo-identifier uint u1)
(define-data-var next-booking-identifier uint u1)
(define-data-var next-log-identifier uint u1)
(define-data-var total-registered-berths uint u0)
(define-data-var total-registered-vessels uint u0)
(define-data-var total-cargo-entries uint u0)
(define-data-var is-port-operational bool true)

;; Verify if caller is the contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Verify if caller has port authority privileges
(define-private (is-port-authority)
  (match (map-get? port-authorities { authority-principal: tx-sender })
    authority-record (get is-active authority-record)
    false
  )
)

;; Verify if caller has administrative privileges
(define-private (is-admin)
  (or (is-contract-owner) (is-port-authority))
)

;; Validate berth status code
(define-private (is-valid-berth-status (status-code uint))
  (or (is-eq status-code berth-status-available)
      (is-eq status-code berth-status-occupied)
      (is-eq status-code berth-status-maintenance))
)

;; Validate vessel status code
(define-private (is-valid-vessel-status (status-code uint))
  (or (is-eq status-code vessel-status-docked)
      (is-eq status-code vessel-status-anchored)
      (is-eq status-code vessel-status-departed))
)

;; Validate cargo status code
(define-private (is-valid-cargo-status (status-code uint))
  (or (is-eq status-code cargo-status-pending)
      (is-eq status-code cargo-status-loading)
      (is-eq status-code cargo-status-loaded)
      (is-eq status-code cargo-status-unloading)
      (is-eq status-code cargo-status-unloaded)
      (is-eq status-code cargo-status-cleared))
)

;; Validate booking status code
(define-private (is-valid-booking-status (status-code uint))
  (or (is-eq status-code booking-status-pending)
      (is-eq status-code booking-status-confirmed)
      (is-eq status-code booking-status-active)
      (is-eq status-code booking-status-completed)
      (is-eq status-code booking-status-cancelled))
)

;; Validate booking time window
(define-private (is-valid-booking-duration (start-timestamp uint) (end-timestamp uint))
  (let ((duration-hours (- end-timestamp start-timestamp)))
    (and (>= duration-hours min-booking-duration)
         (<= duration-hours max-booking-duration)
         (> end-timestamp start-timestamp)))
)

;; Validate string is not empty
(define-private (is-valid-string (input-string (string-ascii 500)))
  (> (len input-string) u0)
)

;; Validate dimension value within acceptable range
(define-private (is-valid-dimension (dimension-value uint))
  (and (> dimension-value u0) (<= dimension-value max-dimensions))
)

;; Validate capacity value within acceptable range
(define-private (is-valid-capacity (capacity-value uint))
  (and (> capacity-value u0) (<= capacity-value max-berth-capacity))
)

;; Validate docking fee within acceptable range
(define-private (is-valid-dock-fee (fee-amount uint))
  (<= fee-amount max-dock-fee)
)

;; Validate weight within acceptable range
(define-private (is-valid-weight (weight-value uint))
  (and (> weight-value u0) (<= weight-value max-weight))
)

;; Validate volume within acceptable range
(define-private (is-valid-volume (volume-value uint))
  (and (> volume-value u0) (<= volume-value max-volume))
)

;; Validate insurance value within acceptable range
(define-private (is-valid-insurance-value (insurance-amount uint))
  (<= insurance-amount max-insurance-value)
)

;; Validate ID is non-zero
(define-private (is-valid-id (identifier uint))
  (> identifier u0)
)

;; Validate permission level value
(define-private (is-valid-permissions (permission-value uint))
  (> permission-value u0)
)

;; Validate principal is not the contract itself
(define-private (is-valid-principal (address principal))
  (not (is-eq address (as-contract tx-sender)))
)

;; Validate authority principal meets requirements
(define-private (is-valid-authority-principal (authority-address principal))
  (and (not (is-eq authority-address contract-owner))
       (not (is-eq authority-address (as-contract tx-sender)))
       (is-valid-principal authority-address))
)

;; Retrieve current blockchain timestamp
(define-private (get-current-time)
  block-height
)

;; Record operation in audit trail
(define-private (log-operation (operation-type (string-ascii 50)) (entity-id uint) (entity-type (string-ascii 20)) (details (string-ascii 500)))
  (let ((log-id (var-get next-log-identifier)))
    (map-set operation-logs
      { log-identifier: log-id }
      {
        operation-category: operation-type,
        affected-entity-id: entity-id,
        affected-entity-type: entity-type,
        operating-principal: tx-sender,
        operation-details: details,
        operation-timestamp: (get-current-time)
      }
    )
    (var-set next-log-identifier (+ log-id u1))
    (ok log-id))
)

;; Create new berth with specified parameters
(define-public (create-berth (name (string-ascii 50)) (capacity uint) (dock-fee-per-hour uint) 
                           (berth-type (string-ascii 20)) (depth uint) (length uint) (width uint))
  (let ((berth-id (var-get next-berth-identifier)))
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-string name) ERR-INVALID-INPUT)
    (asserts! (is-valid-capacity capacity) ERR-INSUFFICIENT-BERTH-CAPACITY)
    (asserts! (is-valid-dock-fee dock-fee-per-hour) ERR-INVALID-FEE)
    (asserts! (is-valid-string berth-type) ERR-INVALID-INPUT)
    (asserts! (is-valid-dimension depth) ERR-INVALID-DIMENSIONS)
    (asserts! (is-valid-dimension length) ERR-INVALID-DIMENSIONS)
    (asserts! (is-valid-dimension width) ERR-INVALID-DIMENSIONS)
    (asserts! (is-none (map-get? berths { berth-identifier: berth-id })) ERR-BERTH-ALREADY-EXISTS)
    
    (map-set berths
      { berth-identifier: berth-id }
      {
        berth-name: name,
        maximum-capacity: capacity,
        current-status: berth-status-available,
        assigned-vessel-id: none,
        hourly-docking-fee: dock-fee-per-hour,
        berth-classification: berth-type,
        water-depth: depth,
        berth-length: length,
        berth-width: width,
        creation-timestamp: (get-current-time),
        modification-timestamp: (get-current-time)
      }
    )
    
    (var-set next-berth-identifier (+ berth-id u1))
    (var-set total-registered-berths (+ (var-get total-registered-berths) u1))
    
    (unwrap-panic (log-operation "CREATE_BERTH" berth-id "BERTH" "New berth created"))
    (ok berth-id))
)

;; Update berth operational status
(define-public (update-berth-status (berth-id uint) (new-status uint))
  (let ((berth-data (unwrap! (map-get? berths { berth-identifier: berth-id }) ERR-BERTH-NOT-FOUND)))
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id berth-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-berth-status new-status) ERR-INVALID-CARGO-STATUS)
    
    (map-set berths
      { berth-identifier: berth-id }
      (merge berth-data { current-status: new-status, modification-timestamp: (get-current-time) })
    )
    
    (unwrap-panic (log-operation "UPDATE_BERTH_STATUS" berth-id "BERTH" "Berth status updated"))
    (ok true))
)

;; Assign berth to vessel
(define-public (allocate-berth (berth-id uint) (vessel-id uint))
  (let ((berth-data (unwrap! (map-get? berths { berth-identifier: berth-id }) ERR-BERTH-NOT-FOUND))
        (vessel-data (unwrap! (map-get? vessels { vessel-identifier: vessel-id }) ERR-VESSEL-NOT-FOUND)))
    
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id berth-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-id vessel-id) ERR-INVALID-INPUT)
    (asserts! (is-eq (get current-status berth-data) berth-status-available) ERR-BERTH-ALREADY-OCCUPIED)
    (asserts! (is-none (get assigned-berth-id vessel-data)) ERR-BERTH-ALREADY-OCCUPIED)
    
    (map-set berths
      { berth-identifier: berth-id }
      (merge berth-data {
        current-status: berth-status-occupied,
        assigned-vessel-id: (some vessel-id),
        modification-timestamp: (get-current-time)
      })
    )
    
    (map-set vessels
      { vessel-identifier: vessel-id }
      (merge vessel-data {
        current-status: vessel-status-docked,
        assigned-berth-id: (some berth-id),
        port-arrival-timestamp: (some (get-current-time)),
        status-update-timestamp: (get-current-time)
      })
    )
    
    (unwrap-panic (log-operation "ALLOCATE_BERTH" berth-id "BERTH" "Berth allocated to vessel"))
    (ok true))
)

;; Release berth from vessel
(define-public (deallocate-berth (berth-id uint))
  (let ((berth-data (unwrap! (map-get? berths { berth-identifier: berth-id }) ERR-BERTH-NOT-FOUND))
        (vessel-id (unwrap! (get assigned-vessel-id berth-data) ERR-BERTH-NOT-OCCUPIED)))
    
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id berth-id) ERR-INVALID-INPUT)
    (asserts! (is-eq (get current-status berth-data) berth-status-occupied) ERR-BERTH-NOT-OCCUPIED)
    
    (let ((vessel-data (unwrap! (map-get? vessels { vessel-identifier: vessel-id }) ERR-VESSEL-NOT-FOUND)))
      (map-set berths
        { berth-identifier: berth-id }
        (merge berth-data {
          current-status: berth-status-available,
          assigned-vessel-id: none,
          modification-timestamp: (get-current-time)
        })
      )
      
      (map-set vessels
        { vessel-identifier: vessel-id }
        (merge vessel-data {
          current-status: vessel-status-departed,
          assigned-berth-id: none,
          port-departure-timestamp: (some (get-current-time)),
          status-update-timestamp: (get-current-time)
        })
      )
      
      (unwrap-panic (log-operation "DEALLOCATE_BERTH" berth-id "BERTH" "Berth deallocated from vessel"))
      (ok true)))
)

;; Register new vessel in system
(define-public (register-vessel (name (string-ascii 100)) (imo-number (string-ascii 20)) (vessel-type (string-ascii 30))
                               (length uint) (beam uint) (draft uint) (gross-tonnage uint))
  (let ((vessel-id (var-get next-vessel-identifier)))
    (asserts! (is-valid-string name) ERR-INVALID-INPUT)
    (asserts! (is-valid-string imo-number) ERR-INVALID-INPUT)
    (asserts! (is-valid-string vessel-type) ERR-INVALID-INPUT)
    (asserts! (is-valid-dimension length) ERR-INVALID-DIMENSIONS)
    (asserts! (is-valid-dimension beam) ERR-INVALID-DIMENSIONS)
    (asserts! (is-valid-dimension draft) ERR-INVALID-DIMENSIONS)
    (asserts! (> gross-tonnage u0) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? vessels { vessel-identifier: vessel-id })) ERR-VESSEL-ALREADY-EXISTS)
    
    (map-set vessels
      { vessel-identifier: vessel-id }
      {
        vessel-name: name,
        international-maritime-org-number: imo-number,
        vessel-owner: tx-sender,
        vessel-classification: vessel-type,
        vessel-length: length,
        vessel-beam: beam,
        vessel-draft: draft,
        vessel-gross-tonnage: gross-tonnage,
        current-status: vessel-status-anchored,
        assigned-berth-id: none,
        port-arrival-timestamp: none,
        port-departure-timestamp: none,
        registration-timestamp: (get-current-time),
        status-update-timestamp: (get-current-time)
      }
    )
    
    (var-set next-vessel-identifier (+ vessel-id u1))
    (var-set total-registered-vessels (+ (var-get total-registered-vessels) u1))
    
    (unwrap-panic (log-operation "REGISTER_VESSEL" vessel-id "VESSEL" "New vessel registered"))
    (ok vessel-id))
)

;; Update vessel operational status
(define-public (update-vessel-status (vessel-id uint) (new-status uint))
  (let ((vessel-data (unwrap! (map-get? vessels { vessel-identifier: vessel-id }) ERR-VESSEL-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender (get vessel-owner vessel-data)) (is-admin)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id vessel-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-vessel-status new-status) ERR-INVALID-CARGO-STATUS)
    
    (map-set vessels
      { vessel-identifier: vessel-id }
      (merge vessel-data { current-status: new-status, status-update-timestamp: (get-current-time) })
    )
    
    (unwrap-panic (log-operation "UPDATE_VESSEL_STATUS" vessel-id "VESSEL" "Vessel status updated"))
    (ok true))
)

;; Create cargo manifest entry
(define-public (create-cargo (description (string-ascii 200)) (weight uint) (volume uint) (cargo-type (string-ascii 50))
                           (consignee principal) (vessel-id uint) (insurance-value uint) 
                           (handling-instructions (string-ascii 300)))
  (let ((cargo-id (var-get next-cargo-identifier)))
    (asserts! (is-valid-string description) ERR-INVALID-INPUT)
    (asserts! (is-valid-weight weight) ERR-INVALID-WEIGHT)
    (asserts! (is-valid-volume volume) ERR-INVALID-VOLUME)
    (asserts! (is-valid-string cargo-type) ERR-INVALID-INPUT)
    (asserts! (is-valid-principal consignee) ERR-INVALID-INPUT)
    (asserts! (is-valid-id vessel-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-insurance-value insurance-value) ERR-INVALID-INPUT)
    (asserts! (is-valid-string handling-instructions) ERR-INVALID-INPUT)
    (asserts! (is-some (map-get? vessels { vessel-identifier: vessel-id })) ERR-VESSEL-NOT-FOUND)
    (asserts! (is-none (map-get? cargo { cargo-identifier: cargo-id })) ERR-CARGO-ALREADY-EXISTS)
    
    (map-set cargo
      { cargo-identifier: cargo-id }
      {
        cargo-description: description,
        cargo-weight: weight,
        cargo-volume: volume,
        cargo-classification: cargo-type,
        shipping-party: tx-sender,
        receiving-party: consignee,
        transporting-vessel-id: vessel-id,
        current-status: cargo-status-pending,
        storage-berth-id: none,
        customs-clearance-status: false,
        declared-insurance-value: insurance-value,
        special-handling-instructions: handling-instructions,
        manifest-creation-timestamp: (get-current-time),
        manifest-update-timestamp: (get-current-time)
      }
    )
    
    (var-set next-cargo-identifier (+ cargo-id u1))
    (var-set total-cargo-entries (+ (var-get total-cargo-entries) u1))
    
    (unwrap-panic (log-operation "CREATE_CARGO" cargo-id "CARGO" "New cargo entry created"))
    (ok cargo-id))
)

;; Update cargo status
(define-public (update-cargo-status (cargo-id uint) (new-status uint))
  (let ((cargo-data (unwrap! (map-get? cargo { cargo-identifier: cargo-id }) ERR-CARGO-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender (get shipping-party cargo-data)) 
                  (is-eq tx-sender (get receiving-party cargo-data)) 
                  (is-admin)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id cargo-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-cargo-status new-status) ERR-INVALID-CARGO-STATUS)
    
    (map-set cargo
      { cargo-identifier: cargo-id }
      (merge cargo-data { current-status: new-status, manifest-update-timestamp: (get-current-time) })
    )
    
    (unwrap-panic (log-operation "UPDATE_CARGO_STATUS" cargo-id "CARGO" "Cargo status updated"))
    (ok true))
)

;; Process customs clearance for cargo
(define-public (clear-cargo-customs (cargo-id uint))
  (let ((cargo-data (unwrap! (map-get? cargo { cargo-identifier: cargo-id }) ERR-CARGO-NOT-FOUND)))
    (asserts! (is-admin) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id cargo-id) ERR-INVALID-INPUT)
    
    (map-set cargo
      { cargo-identifier: cargo-id }
      (merge cargo-data { customs-clearance-status: true, manifest-update-timestamp: (get-current-time) })
    )
    
    (unwrap-panic (log-operation "CLEAR_CUSTOMS" cargo-id "CARGO" "Cargo cleared through customs"))
    (ok true))
)

;; Create berth reservation
(define-public (create-berth-booking (berth-id uint) (vessel-id uint) (start-time uint) 
                                    (end-time uint) (special-requirements (string-ascii 200)))
  (let ((booking-id (var-get next-booking-identifier))
        (berth-data (unwrap! (map-get? berths { berth-identifier: berth-id }) ERR-BERTH-NOT-FOUND))
        (vessel-data (unwrap! (map-get? vessels { vessel-identifier: vessel-id }) ERR-VESSEL-NOT-FOUND)))
    
    (asserts! (is-valid-id berth-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-id vessel-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-booking-duration start-time end-time) ERR-INVALID-TIME-SLOT)
    (asserts! (> start-time (get-current-time)) ERR-INVALID-TIME-SLOT)
    (asserts! (is-valid-string special-requirements) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? berth-bookings { booking-identifier: booking-id })) ERR-BOOKING-ALREADY-EXISTS)
    
    (let ((duration (- end-time start-time))
          (total-fee (* duration (get hourly-docking-fee berth-data))))
      
      (map-set berth-bookings
        { booking-identifier: booking-id }
        {
          reserved-berth-id: berth-id,
          reserved-for-vessel-id: vessel-id,
          booking-party: tx-sender,
          reservation-start-time: start-time,
          reservation-end-time: end-time,
          calculated-total-fee: total-fee,
          booking-status: booking-status-pending,
          additional-requirements: special-requirements,
          booking-creation-timestamp: (get-current-time),
          booking-update-timestamp: (get-current-time)
        }
      )
      
      (var-set next-booking-identifier (+ booking-id u1))
      
      (unwrap-panic (log-operation "CREATE_BOOKING" booking-id "BOOKING" "New berth booking created"))
      (ok booking-id)))
)

;; Update booking status
(define-public (update-booking-status (booking-id uint) (new-status uint))
  (let ((booking-data (unwrap! (map-get? berth-bookings { booking-identifier: booking-id }) ERR-BOOKING-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender (get booking-party booking-data)) (is-admin)) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id booking-id) ERR-INVALID-INPUT)
    (asserts! (is-valid-booking-status new-status) ERR-INVALID-BOOKING-STATUS)
    
    (map-set berth-bookings
      { booking-identifier: booking-id }
      (merge booking-data { booking-status: new-status, booking-update-timestamp: (get-current-time) })
    )
    
    (unwrap-panic (log-operation "UPDATE_BOOKING_STATUS" booking-id "BOOKING" "Booking status updated"))
    (ok true))
)

;; Grant port authority access
(define-public (add-port-authority (authority principal) (role (string-ascii 50)) (permissions uint))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-authority-principal authority) ERR-INVALID-INPUT)
    (asserts! (is-valid-string role) ERR-INVALID-INPUT)
    (asserts! (is-valid-permissions permissions) ERR-INVALID-INPUT)
    (asserts! (is-none (map-get? port-authorities { authority-principal: authority })) ERR-AUTHORITY-ALREADY-EXISTS)
    
    (map-set port-authorities
      { authority-principal: authority }
      {
        authority-role: role,
        permission-level: permissions,
        is-active: true,
        assignment-timestamp: (get-current-time)
      }
    )
    
    (unwrap-panic (log-operation "ADD_AUTHORITY" u0 "AUTHORITY" "New port authority added"))
    (ok true))
)

;; Revoke port authority access
(define-public (remove-port-authority (authority principal))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-authority-principal authority) ERR-INVALID-INPUT)
    (asserts! (is-some (map-get? port-authorities { authority-principal: authority })) ERR-AUTHORITY-NOT-FOUND)
    
    (map-delete port-authorities { authority-principal: authority })
    
    (unwrap-panic (log-operation "REMOVE_AUTHORITY" u0 "AUTHORITY" "Port authority removed"))
    (ok true))
)

;; Update port authority active status
(define-public (update-authority-status (authority principal) (active bool))
  (let ((authority-data (unwrap! (map-get? port-authorities { authority-principal: authority }) ERR-AUTHORITY-NOT-FOUND)))
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-authority-principal authority) ERR-INVALID-INPUT)
    
    (map-set port-authorities
      { authority-principal: authority }
      (merge authority-data { is-active: active })
    )
    
    (unwrap-panic (log-operation "UPDATE_AUTHORITY_STATUS" u0 "AUTHORITY" "Port authority status updated"))
    (ok true))
)

;; Retrieve berth information by ID
(define-read-only (get-berth (berth-id uint))
  (map-get? berths { berth-identifier: berth-id })
)

;; Retrieve vessel information by ID
(define-read-only (get-vessel (vessel-id uint))
  (map-get? vessels { vessel-identifier: vessel-id })
)

;; Retrieve cargo information by ID
(define-read-only (get-cargo (cargo-id uint))
  (map-get? cargo { cargo-identifier: cargo-id })
)

;; Retrieve booking information by ID
(define-read-only (get-booking (booking-id uint))
  (map-get? berth-bookings { booking-identifier: booking-id })
)

;; Retrieve port authority information
(define-read-only (get-port-authority (authority principal))
  (map-get? port-authorities { authority-principal: authority })
)

;; Retrieve operation log entry
(define-read-only (get-operation-log (log-id uint))
  (map-get? operation-logs { log-identifier: log-id })
)

;; Get comprehensive port statistics
(define-read-only (get-port-stats)
  {
    total-berths: (var-get total-registered-berths),
    total-vessels: (var-get total-registered-vessels),
    total-cargo: (var-get total-cargo-entries),
    port-operational: (var-get is-port-operational),
    next-berth-id: (var-get next-berth-identifier),
    next-vessel-id: (var-get next-vessel-identifier),
    next-cargo-id: (var-get next-cargo-identifier),
    next-booking-id: (var-get next-booking-identifier)
  }
)

;; Check if berth is available for allocation
(define-read-only (is-berth-available (berth-id uint))
  (match (map-get? berths { berth-identifier: berth-id })
    berth-record (is-eq (get current-status berth-record) berth-status-available)
    false
  )
)

;; Get total cargo count for vessel
(define-read-only (get-vessel-cargo-count (vessel-id uint))
  (var-get total-cargo-entries)
)

;; Check if principal has authorization
(define-read-only (is-authorized (principal-addr principal))
  (or (is-eq principal-addr contract-owner)
      (match (map-get? port-authorities { authority-principal: principal-addr })
        authority-record (get is-active authority-record)
        false))
)

;; Get berth occupancy details
(define-read-only (get-berth-occupancy-status (berth-id uint))
  (match (map-get? berths { berth-identifier: berth-id })
    berth-data {
      berth-id: berth-id,
      status: (get current-status berth-data),
      vessel-id: (get assigned-vessel-id berth-data),
      occupied: (is-eq (get current-status berth-data) berth-status-occupied)
    }
    { berth-id: berth-id, status: u0, vessel-id: none, occupied: false }
  )
)

;; Get vessel location details
(define-read-only (get-vessel-location (vessel-id uint))
  (match (map-get? vessels { vessel-identifier: vessel-id })
    vessel-data {
      vessel-id: vessel-id,
      status: (get current-status vessel-data),
      current-berth: (get assigned-berth-id vessel-data),
      is-docked: (is-eq (get current-status vessel-data) vessel-status-docked)
    }
    { vessel-id: vessel-id, status: u0, current-berth: none, is-docked: false }
  )
)

;; Get cargo summary information
(define-read-only (get-cargo-summary (cargo-id uint))
  (match (map-get? cargo { cargo-identifier: cargo-id })
    cargo-data {
      cargo-id: cargo-id,
      vessel-id: (get transporting-vessel-id cargo-data),
      status: (get current-status cargo-data),
      customs-cleared: (get customs-clearance-status cargo-data),
      weight: (get cargo-weight cargo-data),
      volume: (get cargo-volume cargo-data)
    }
    { cargo-id: cargo-id, vessel-id: u0, status: u0, customs-cleared: false, weight: u0, volume: u0 }
  )
)

;; Set port operational status
(define-public (set-port-operational (operational bool))
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (var-set is-port-operational operational)
    (unwrap-panic (log-operation "SET_OPERATIONAL" u0 "PORT" "Port operational status changed"))
    (ok true))
)

;; Emergency berth release for critical situations
(define-public (emergency-release-berth (berth-id uint))
  (let ((berth-data (unwrap! (map-get? berths { berth-identifier: berth-id }) ERR-BERTH-NOT-FOUND)))
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (is-valid-id berth-id) ERR-INVALID-INPUT)
    
    (map-set berths
      { berth-identifier: berth-id }
      (merge berth-data {
        current-status: berth-status-available,
        assigned-vessel-id: none,
        modification-timestamp: (get-current-time)
      })
    )
    
    (unwrap-panic (log-operation "EMERGENCY_RELEASE" berth-id "BERTH" "Emergency berth release"))
    (ok true))
)

;; Pause all port operations
(define-public (pause-port-operations)
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (var-set is-port-operational false)
    (unwrap-panic (log-operation "PAUSE_OPERATIONS" u0 "PORT" "Port operations paused"))
    (ok true))
)

;; Resume all port operations
(define-public (resume-port-operations)
  (begin
    (asserts! (is-contract-owner) ERR-UNAUTHORIZED-ACCESS)
    (var-set is-port-operational true)
    (unwrap-panic (log-operation "RESUME_OPERATIONS" u0 "PORT" "Port operations resumed"))
    (ok true))
)