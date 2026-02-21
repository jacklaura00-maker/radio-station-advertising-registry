;; title: radio_station_advertising_registry
;; version: 1.0.0
;; summary: Smart contract for Radio Station Advertising Registry

;; Error codes
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-DUPLICATE-AD u409)
(define-constant ERR-EXPIRED u410)

;; Data structures
(define-map advertisements
  { ad-id: uint }
  {
    advertiser: principal,
    station-id: uint,
    duration-blocks: uint,
    created-at: uint,
    spots-remaining: uint,
    price-per-spot: uint,
    status: (string-ascii 20)
  }
)

(define-map radio-stations
  { station-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    total-spots: uint,
    booked-spots: uint,
    created-at: uint
  }
)

(define-map advertisement-bookings
  { booking-id: uint }
  {
    ad-id: uint,
    booker: principal,
    booked-at: uint,
    spot-time: uint
  }
)

(define-data-var next-ad-id uint u0)
(define-data-var next-station-id uint u0)
(define-data-var next-booking-id uint u0)

;; Register a new radio station
(define-public (register-station (name (string-ascii 100)) (total-spots uint))
  (let ((station-id (var-get next-station-id)))
    (map-set radio-stations
      { station-id: station-id }
      {
        owner: tx-sender,
        name: name,
        total-spots: total-spots,
        booked-spots: u0,
        created-at: burn-block-height
      }
    )
    (var-set next-station-id (+ station-id u1))
    (ok station-id)
  )
)

;; Submit new advertisement
(define-public (submit-advertisement (station-id uint) (duration-blocks uint) (price-per-spot uint))
  (let ((ad-id (var-get next-ad-id)))
    (match (map-get? radio-stations { station-id: station-id })
      station (begin
        (map-set advertisements
          { ad-id: ad-id }
          {
            advertiser: tx-sender,
            station-id: station-id,
            duration-blocks: duration-blocks,
            created-at: burn-block-height,
            spots-remaining: (get total-spots station),
            price-per-spot: price-per-spot,
            status: "active"
          }
        )
        (var-set next-ad-id (+ ad-id u1))
        (ok ad-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Book an advertisement spot
(define-public (book-advertisement-spot (ad-id uint) (spot-time uint))
  (match (map-get? advertisements { ad-id: ad-id })
    ad (if (> (get spots-remaining ad) u0)
      (let ((booking-id (var-get next-booking-id)))
        (map-set advertisement-bookings
          { booking-id: booking-id }
          {
            ad-id: ad-id,
            booker: tx-sender,
            booked-at: burn-block-height,
            spot-time: spot-time
          }
        )
        (map-set advertisements
          { ad-id: ad-id }
          (merge ad { spots-remaining: (- (get spots-remaining ad) u1) })
        )
        (var-set next-booking-id (+ booking-id u1))
        (ok booking-id)
      )
      (err ERR-EXPIRED)
    )
    (err ERR-NOT-FOUND)
  )
)

;; Cancel advertisement
(define-public (cancel-advertisement (ad-id uint))
  (match (map-get? advertisements { ad-id: ad-id })
    ad (if (is-eq (get advertiser ad) tx-sender)
      (begin
        (map-set advertisements
          { ad-id: ad-id }
          (merge ad { status: "cancelled" })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

;; Get advertisement details
(define-read-only (get-advertisement (ad-id uint))
  (map-get? advertisements { ad-id: ad-id })
)

;; Get radio station details
(define-read-only (get-station (station-id uint))
  (map-get? radio-stations { station-id: station-id })
)

;; Get booking details
(define-read-only (get-booking (booking-id uint))
  (map-get? advertisement-bookings { booking-id: booking-id })
)
