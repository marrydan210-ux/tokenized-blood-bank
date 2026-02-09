;; Tokenized Blood Bank Management System
;; A comprehensive smart contract for managing blood donations, inventory, and transfusions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-donor-not-found (err u102))
(define-constant err-donor-already-exists (err u103))
(define-constant err-donor-not-eligible (err u104))
(define-constant err-invalid-blood-type (err u105))
(define-constant err-blood-unit-not-found (err u106))
(define-constant err-blood-unit-already-exists (err u107))
(define-constant err-blood-unit-not-available (err u108))
(define-constant err-blood-unit-expired (err u109))
(define-constant err-invalid-volume (err u110))
(define-constant err-transfusion-not-found (err u111))
(define-constant err-invalid-date (err u112))
(define-constant err-staff-already-authorized (err u113))
(define-constant err-staff-not-authorized (err u114))
(define-constant err-invalid-threshold (err u115))

;; Blood type constants
(define-constant BLOOD-TYPE-A-POS u1)
(define-constant BLOOD-TYPE-A-NEG u2)
(define-constant BLOOD-TYPE-B-POS u3)
(define-constant BLOOD-TYPE-B-NEG u4)
(define-constant BLOOD-TYPE-AB-POS u5)
(define-constant BLOOD-TYPE-AB-NEG u6)
(define-constant BLOOD-TYPE-O-POS u7)
(define-constant BLOOD-TYPE-O-NEG u8)

;; Blood unit status constants
(define-constant STATUS-AVAILABLE u1)
(define-constant STATUS-RESERVED u2)
(define-constant STATUS-USED u3)
(define-constant STATUS-EXPIRED u4)

;; Data Variables
(define-data-var next-donor-id uint u1)
(define-data-var next-blood-unit-id uint u1)
(define-data-var next-transfusion-id uint u1)
(define-data-var minimum-stock-threshold uint u10)
(define-data-var contract-paused bool false)

;; Data Maps

;; Donor records
(define-map donors
  { donor-id: uint }
  {
    donor-address: principal,
    name: (string-ascii 100),
    blood-type: uint,
    total-donations: uint,
    last-donation-date: uint,
    is-eligible: bool,
    registration-date: uint,
    is-blacklisted: bool
  }
)

;; Donor address to ID mapping
(define-map donor-address-to-id
  { donor-address: principal }
  { donor-id: uint }
)

;; Blood unit records
(define-map blood-units
  { unit-id: uint }
  {
    blood-type: uint,
    volume-ml: uint,
    donor-id: uint,
    collection-date: uint,
    expiration-date: uint,
    status: uint,
    location: (string-ascii 100)
  }
)

;; Transfusion records
(define-map transfusions
  { transfusion-id: uint }
  {
    blood-unit-id: uint,
    patient-id: (string-ascii 100),
    hospital: (string-ascii 100),
    transfusion-date: uint,
    administered-by: principal,
    notes: (string-ascii 200)
  }
)

;; Inventory tracking by blood type
(define-map blood-inventory
  { blood-type: uint }
  {
    available-units: uint,
    reserved-units: uint,
    total-volume-ml: uint
  }
)

;; Authorized staff members
(define-map authorized-staff
  { staff-address: principal }
  { is-authorized: bool, authorization-date: uint }
)

;; Private Functions

;; Check if blood type is valid
(define-private (is-valid-blood-type (blood-type uint))
  (and (>= blood-type u1) (<= blood-type u8))
)

;; Check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

;; Check if caller is authorized staff
(define-private (is-authorized-staff)
  (default-to false (get is-authorized (map-get? authorized-staff { staff-address: tx-sender })))
)

;; Check if caller is owner or authorized staff
(define-private (is-owner-or-staff)
  (or (is-contract-owner) (is-authorized-staff))
)

;; Initialize inventory for a blood type if not exists
(define-private (initialize-inventory (blood-type uint))
  (if (is-none (map-get? blood-inventory { blood-type: blood-type }))
    (map-set blood-inventory
      { blood-type: blood-type }
      { available-units: u0, reserved-units: u0, total-volume-ml: u0 }
    )
    true
  )
)

;; Update inventory when adding a blood unit
(define-private (increment-inventory (blood-type uint) (volume uint))
  (let
    (
      (current-inventory (default-to 
        { available-units: u0, reserved-units: u0, total-volume-ml: u0 }
        (map-get? blood-inventory { blood-type: blood-type })
      ))
    )
    (map-set blood-inventory
      { blood-type: blood-type }
      {
        available-units: (+ (get available-units current-inventory) u1),
        reserved-units: (get reserved-units current-inventory),
        total-volume-ml: (+ (get total-volume-ml current-inventory) volume)
      }
    )
  )
)

;; Update inventory when removing a blood unit
(define-private (decrement-inventory (blood-type uint) (volume uint))
  (let
    (
      (current-inventory (unwrap-panic (map-get? blood-inventory { blood-type: blood-type })))
    )
    (map-set blood-inventory
      { blood-type: blood-type }
      {
        available-units: (if (> (get available-units current-inventory) u0)
                           (- (get available-units current-inventory) u1)
                           u0),
        reserved-units: (get reserved-units current-inventory),
        total-volume-ml: (if (>= (get total-volume-ml current-inventory) volume)
                           (- (get total-volume-ml current-inventory) volume)
                           u0)
      }
    )
  )
)

;; Public Functions

;; Register a new blood donor
(define-public (register-donor (name (string-ascii 100)) (blood-type uint))
  (let
    (
      (donor-id (var-get next-donor-id))
      (existing-donor (map-get? donor-address-to-id { donor-address: tx-sender }))
    )
    (asserts! (is-valid-blood-type blood-type) err-invalid-blood-type)
    (asserts! (is-none existing-donor) err-donor-already-exists)
    
    (map-set donors
      { donor-id: donor-id }
      {
        donor-address: tx-sender,
        name: name,
        blood-type: blood-type,
        total-donations: u0,
        last-donation-date: u0,
        is-eligible: true,
        registration-date: burn-block-height,
        is-blacklisted: false
      }
    )
    
    (map-set donor-address-to-id
      { donor-address: tx-sender }
      { donor-id: donor-id }
    )
    
    (var-set next-donor-id (+ donor-id u1))
    (ok donor-id)
  )
)

;; Record a blood donation
(define-public (record-donation (donor-id uint) (volume-ml uint) (collection-date uint) (expiration-date uint) (location (string-ascii 100)))
  (let
    (
      (unit-id (var-get next-blood-unit-id))
      (donor (unwrap! (map-get? donors { donor-id: donor-id }) err-donor-not-found))
    )
    (asserts! (is-owner-or-staff) err-not-authorized)
    (asserts! (> volume-ml u0) err-invalid-volume)
    (asserts! (> expiration-date collection-date) err-invalid-date)
    (asserts! (get is-eligible donor) err-donor-not-eligible)
    (asserts! (not (get is-blacklisted donor)) err-donor-not-eligible)
    
    ;; Initialize inventory if needed
    (initialize-inventory (get blood-type donor))
    
    ;; Create blood unit record
    (map-set blood-units
      { unit-id: unit-id }
      {
        blood-type: (get blood-type donor),
        volume-ml: volume-ml,
        donor-id: donor-id,
        collection-date: collection-date,
        expiration-date: expiration-date,
        status: STATUS-AVAILABLE,
        location: location
      }
    )
    
    ;; Update donor record
    (map-set donors
      { donor-id: donor-id }
      (merge donor {
        total-donations: (+ (get total-donations donor) u1),
        last-donation-date: collection-date
      })
    )
    
    ;; Update inventory
    (increment-inventory (get blood-type donor) volume-ml)
    
    (var-set next-blood-unit-id (+ unit-id u1))
    (ok unit-id)
  )
)

;; Reserve a blood unit for scheduled transfusion
(define-public (reserve-blood-unit (unit-id uint))
  (let
    (
      (blood-unit (unwrap! (map-get? blood-units { unit-id: unit-id }) err-blood-unit-not-found))
    )
    (asserts! (is-owner-or-staff) err-not-authorized)
    (asserts! (is-eq (get status blood-unit) STATUS-AVAILABLE) err-blood-unit-not-available)
    (asserts! (> (get expiration-date blood-unit) burn-block-height) err-blood-unit-expired)
    
    (map-set blood-units
      { unit-id: unit-id }
      (merge blood-unit { status: STATUS-RESERVED })
    )
    
    ;; Update inventory counts
    (let
      (
        (blood-type (get blood-type blood-unit))
        (current-inventory (unwrap-panic (map-get? blood-inventory { blood-type: blood-type })))
      )
      (map-set blood-inventory
        { blood-type: blood-type }
        {
          available-units: (if (> (get available-units current-inventory) u0)
                             (- (get available-units current-inventory) u1)
                             u0),
          reserved-units: (+ (get reserved-units current-inventory) u1),
          total-volume-ml: (get total-volume-ml current-inventory)
        }
      )
    )
    
    (ok true)
  )
)

;; Record a transfusion
(define-public (record-transfusion (unit-id uint) (patient-id (string-ascii 100)) (hospital (string-ascii 100)) (notes (string-ascii 200)))
  (let
    (
      (transfusion-id (var-get next-transfusion-id))
      (blood-unit (unwrap! (map-get? blood-units { unit-id: unit-id }) err-blood-unit-not-found))
    )
    (asserts! (is-owner-or-staff) err-not-authorized)
    (asserts! (or (is-eq (get status blood-unit) STATUS-AVAILABLE) 
                  (is-eq (get status blood-unit) STATUS-RESERVED)) 
              err-blood-unit-not-available)
    (asserts! (> (get expiration-date blood-unit) burn-block-height) err-blood-unit-expired)
    
    ;; Create transfusion record
    (map-set transfusions
      { transfusion-id: transfusion-id }
      {
        blood-unit-id: unit-id,
        patient-id: patient-id,
        hospital: hospital,
        transfusion-date: burn-block-height,
        administered-by: tx-sender,
        notes: notes
      }
    )
    
    ;; Update blood unit status
    (map-set blood-units
      { unit-id: unit-id }
      (merge blood-unit { status: STATUS-USED })
    )
    
    ;; Update inventory
    (let
      (
        (blood-type (get blood-type blood-unit))
        (volume (get volume-ml blood-unit))
        (current-inventory (unwrap-panic (map-get? blood-inventory { blood-type: blood-type })))
        (was-reserved (is-eq (get status blood-unit) STATUS-RESERVED))
      )
      (map-set blood-inventory
        { blood-type: blood-type }
        {
          available-units: (if was-reserved 
                             (get available-units current-inventory)
                             (if (> (get available-units current-inventory) u0)
                               (- (get available-units current-inventory) u1)
                               u0)),
          reserved-units: (if was-reserved
                            (if (> (get reserved-units current-inventory) u0)
                              (- (get reserved-units current-inventory) u1)
                              u0)
                            (get reserved-units current-inventory)),
          total-volume-ml: (if (>= (get total-volume-ml current-inventory) volume)
                             (- (get total-volume-ml current-inventory) volume)
                             u0)
        }
      )
    )
    
    (var-set next-transfusion-id (+ transfusion-id u1))
    (ok transfusion-id)
  )
)

;; Mark blood unit as expired
(define-public (mark-unit-expired (unit-id uint))
  (let
    (
      (blood-unit (unwrap! (map-get? blood-units { unit-id: unit-id }) err-blood-unit-not-found))
    )
    (asserts! (is-owner-or-staff) err-not-authorized)
    (asserts! (<= (get expiration-date blood-unit) burn-block-height) err-invalid-date)
    (asserts! (not (is-eq (get status blood-unit) STATUS-USED)) err-blood-unit-not-available)
    
    (map-set blood-units
      { unit-id: unit-id }
      (merge blood-unit { status: STATUS-EXPIRED })
    )
    
    ;; Update inventory based on previous status
    (let
      (
        (blood-type (get blood-type blood-unit))
        (volume (get volume-ml blood-unit))
        (current-inventory (unwrap-panic (map-get? blood-inventory { blood-type: blood-type })))
        (was-available (is-eq (get status blood-unit) STATUS-AVAILABLE))
        (was-reserved (is-eq (get status blood-unit) STATUS-RESERVED))
      )
      (map-set blood-inventory
        { blood-type: blood-type }
        {
          available-units: (if was-available
                             (if (> (get available-units current-inventory) u0)
                               (- (get available-units current-inventory) u1)
                               u0)
                             (get available-units current-inventory)),
          reserved-units: (if was-reserved
                            (if (> (get reserved-units current-inventory) u0)
                              (- (get reserved-units current-inventory) u1)
                              u0)
                            (get reserved-units current-inventory)),
          total-volume-ml: (if (>= (get total-volume-ml current-inventory) volume)
                             (- (get total-volume-ml current-inventory) volume)
                             u0)
        }
      )
    )
    
    (ok true)
  )
)

;; Update donor eligibility status
(define-public (update-donor-eligibility (donor-id uint) (is-eligible bool))
  (let
    (
      (donor (unwrap! (map-get? donors { donor-id: donor-id }) err-donor-not-found))
    )
    (asserts! (is-owner-or-staff) err-not-authorized)
    
    (map-set donors
      { donor-id: donor-id }
      (merge donor { is-eligible: is-eligible })
    )
    
    (ok true)
  )
)

;; Blacklist a donor
(define-public (blacklist-donor (donor-id uint))
  (let
    (
      (donor (unwrap! (map-get? donors { donor-id: donor-id }) err-donor-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    
    (map-set donors
      { donor-id: donor-id }
      (merge donor { is-blacklisted: true, is-eligible: false })
    )
    
    (ok true)
  )
)

;; Authorize staff member
(define-public (authorize-staff (staff-address principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? authorized-staff { staff-address: staff-address })) 
              err-staff-already-authorized)
    
    (map-set authorized-staff
      { staff-address: staff-address }
      { is-authorized: true, authorization-date: burn-block-height }
    )
    
    (ok true)
  )
)

;; Revoke staff authorization
(define-public (revoke-staff (staff-address principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-some (map-get? authorized-staff { staff-address: staff-address })) 
              err-staff-not-authorized)
    
    (map-delete authorized-staff { staff-address: staff-address })
    
    (ok true)
  )
)

;; Set minimum stock threshold
(define-public (set-minimum-threshold (threshold uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> threshold u0) err-invalid-threshold)
    
    (var-set minimum-stock-threshold threshold)
    (ok true)
  )
)

;; Read-only Functions

;; Get donor information
(define-read-only (get-donor (donor-id uint))
  (map-get? donors { donor-id: donor-id })
)

;; Get donor ID by address
(define-read-only (get-donor-id-by-address (donor-address principal))
  (map-get? donor-address-to-id { donor-address: donor-address })
)

;; Get blood unit information
(define-read-only (get-blood-unit (unit-id uint))
  (map-get? blood-units { unit-id: unit-id })
)

;; Get transfusion record
(define-read-only (get-transfusion (transfusion-id uint))
  (map-get? transfusions { transfusion-id: transfusion-id })
)

;; Get blood inventory for a specific type
(define-read-only (get-blood-inventory (blood-type uint))
  (map-get? blood-inventory { blood-type: blood-type })
)

;; Check if blood type is critically low
(define-read-only (is-critically-low (blood-type uint))
  (let
    (
      (inventory (default-to 
        { available-units: u0, reserved-units: u0, total-volume-ml: u0 }
        (map-get? blood-inventory { blood-type: blood-type })
      ))
      (threshold (var-get minimum-stock-threshold))
    )
    (< (get available-units inventory) threshold)
  )
)

;; Get total number of donors
(define-read-only (get-total-donors)
  (var-get next-donor-id)
)

;; Get total number of blood units
(define-read-only (get-total-blood-units)
  (var-get next-blood-unit-id)
)

;; Get total number of transfusions
(define-read-only (get-total-transfusions)
  (var-get next-transfusion-id)
)

;; Check if staff is authorized
(define-read-only (is-staff-authorized (staff-address principal))
  (default-to false (get is-authorized (map-get? authorized-staff { staff-address: staff-address })))
)

;; Get minimum stock threshold
(define-read-only (get-minimum-threshold)
  (var-get minimum-stock-threshold)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  contract-owner
)

;; title: blood-bank-system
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

