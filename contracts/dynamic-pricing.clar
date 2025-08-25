;; Dynamic Pricing Contract
;; Calculates real-time pricing based on demand, location, and time-based factors

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-INVALID-ZONE (err u301))
(define-constant ERR-INVALID-MULTIPLIER (err u302))
(define-constant ERR-INVALID-TIME (err u303))

;; Base pricing constants
(define-constant BASE-HOURLY-RATE u100) ;; Base rate in micro-STX
(define-constant MAX-DEMAND-MULTIPLIER u500) ;; Maximum 5x multiplier
(define-constant MIN-DEMAND-MULTIPLIER u50)  ;; Minimum 0.5x multiplier

;; Data Variables
(define-data-var peak-hours-start uint u8)  ;; 8 AM
(define-data-var peak-hours-end uint u18)   ;; 6 PM
(define-data-var peak-multiplier uint u150) ;; 1.5x during peak hours

;; Data Maps
(define-map zone-pricing
  { zone: (string-ascii 20) }
  {
    base-rate: uint,
    location-multiplier: uint,
    current-demand: uint,
    demand-multiplier: uint,
    last-updated: uint
  }
)

(define-map pricing-history
  { zone: (string-ascii 20), timestamp: uint }
  {
    hourly-rate: uint,
    demand-level: uint,
    occupancy-rate: uint
  }
)

(define-map time-based-multipliers
  { hour: uint }
  { multiplier: uint }
)

(define-map special-events
  { event-id: uint }
  {
    zone: (string-ascii 20),
    start-time: uint,
    end-time: uint,
    price-multiplier: uint,
    description: (string-ascii 100)
  }
)

;; Public Functions

;; Initialize zone pricing
(define-public (initialize-zone-pricing (zone (string-ascii 20)) (base-rate uint) (location-multiplier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> base-rate u0) ERR-INVALID-ZONE)
    (asserts! (and (>= location-multiplier u50) (<= location-multiplier u300)) ERR-INVALID-MULTIPLIER)

    (map-set zone-pricing
      { zone: zone }
      {
        base-rate: base-rate,
        location-multiplier: location-multiplier,
        current-demand: u0,
        demand-multiplier: u100,
        last-updated: block-height
      }
    )

    (ok true)
  )
)

;; Update demand for a zone
(define-public (update-zone-demand (zone (string-ascii 20)) (total-spaces uint) (occupied-spaces uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (>= total-spaces occupied-spaces) ERR-INVALID-ZONE)

    (match (map-get? zone-pricing { zone: zone })
      zone-data
      (let ((occupancy-rate (if (> total-spaces u0) (/ (* occupied-spaces u100) total-spaces) u0))
            (new-demand-multiplier (calculate-demand-multiplier occupancy-rate)))

        (map-set zone-pricing
          { zone: zone }
          (merge zone-data {
            current-demand: occupancy-rate,
            demand-multiplier: new-demand-multiplier,
            last-updated: block-height
          })
        )

        ;; Record pricing history
        (map-set pricing-history
          { zone: zone, timestamp: block-height }
          {
            hourly-rate: (calculate-current-price zone),
            demand-level: occupancy-rate,
            occupancy-rate: occupancy-rate
          }
        )

        (ok new-demand-multiplier)
      )
      ERR-INVALID-ZONE
    )
  )
)

;; Set time-based multiplier for specific hour
(define-public (set-time-multiplier (hour uint) (multiplier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (< hour u24) ERR-INVALID-TIME)
    (asserts! (and (>= multiplier u50) (<= multiplier u300)) ERR-INVALID-MULTIPLIER)

    (map-set time-based-multipliers
      { hour: hour }
      { multiplier: multiplier }
    )

    (ok true)
  )
)

;; Create special event pricing
(define-public (create-special-event (event-id uint) (zone (string-ascii 20)) (start-time uint) (end-time uint) (price-multiplier uint) (description (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (< start-time end-time) ERR-INVALID-TIME)
    (asserts! (and (>= price-multiplier u100) (<= price-multiplier u500)) ERR-INVALID-MULTIPLIER)

    (map-set special-events
      { event-id: event-id }
      {
        zone: zone,
        start-time: start-time,
        end-time: end-time,
        price-multiplier: price-multiplier,
        description: description
      }
    )

    (ok true)
  )
)

;; Update peak hours configuration
(define-public (update-peak-hours (start-hour uint) (end-hour uint) (multiplier uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (and (< start-hour u24) (< end-hour u24)) ERR-INVALID-TIME)
    (asserts! (< start-hour end-hour) ERR-INVALID-TIME)
    (asserts! (and (>= multiplier u100) (<= multiplier u300)) ERR-INVALID-MULTIPLIER)

    (var-set peak-hours-start start-hour)
    (var-set peak-hours-end end-hour)
    (var-set peak-multiplier multiplier)

    (ok true)
  )
)

;; Private Functions

;; Calculate demand multiplier based on occupancy rate
(define-private (calculate-demand-multiplier (occupancy-rate uint))
  (if (<= occupancy-rate u30)
    u80   ;; Low demand: 0.8x
    (if (<= occupancy-rate u60)
      u100  ;; Normal demand: 1.0x
      (if (<= occupancy-rate u80)
        u150  ;; High demand: 1.5x
        (if (<= occupancy-rate u95)
          u200  ;; Very high demand: 2.0x
          u300  ;; Critical demand: 3.0x
        )
      )
    )
  )
)

;; Calculate time-based multiplier
(define-private (get-time-multiplier (current-hour uint))
  (match (map-get? time-based-multipliers { hour: current-hour })
    time-data (get multiplier time-data)
    (if (and (>= current-hour (var-get peak-hours-start))
             (< current-hour (var-get peak-hours-end)))
      (var-get peak-multiplier)
      u100  ;; Default 1.0x multiplier
    )
  )
)

;; Check for active special events
(define-private (get-event-multiplier (zone (string-ascii 20)) (current-time uint))
  ;; This is a simplified version - in practice, you'd iterate through events
  ;; For now, return default multiplier
  u100
)

;; Read-only Functions

;; Calculate current price for a zone
(define-read-only (calculate-current-price (zone (string-ascii 20)))
  (match (map-get? zone-pricing { zone: zone })
    zone-data
    (let ((base-rate (get base-rate zone-data))
          (location-mult (get location-multiplier zone-data))
          (demand-mult (get demand-multiplier zone-data))
          (time-mult (get-time-multiplier (mod block-height u24)))
          (event-mult (get-event-multiplier zone block-height)))

      ;; Calculate final price: base * location * demand * time * event / 100^4
      (/ (* (* (* (* base-rate location-mult) demand-mult) time-mult) event-mult) u100000000)
    )
    u0
  )
)

;; Get zone pricing information
(define-read-only (get-zone-pricing (zone (string-ascii 20)))
  (map-get? zone-pricing { zone: zone })
)

;; Get pricing history for a zone at specific time
(define-read-only (get-pricing-history (zone (string-ascii 20)) (timestamp uint))
  (map-get? pricing-history { zone: zone, timestamp: timestamp })
)

;; Get time-based multiplier for specific hour
(define-read-only (get-time-based-multiplier (hour uint))
  (match (map-get? time-based-multipliers { hour: hour })
    time-data (get multiplier time-data)
    u100
  )
)

;; Get special event details
(define-read-only (get-special-event (event-id uint))
  (map-get? special-events { event-id: event-id })
)

;; Get current peak hours configuration
(define-read-only (get-peak-hours-config)
  {
    start-hour: (var-get peak-hours-start),
    end-hour: (var-get peak-hours-end),
    multiplier: (var-get peak-multiplier)
  }
)

;; Calculate price for specific duration
(define-read-only (calculate-price-for-duration (zone (string-ascii 20)) (duration-hours uint))
  (let ((hourly-rate (calculate-current-price zone)))
    (* hourly-rate duration-hours)
  )
)

;; Get demand level for zone
(define-read-only (get-zone-demand (zone (string-ascii 20)))
  (match (map-get? zone-pricing { zone: zone })
    zone-data (get current-demand zone-data)
    u0
  )
)
