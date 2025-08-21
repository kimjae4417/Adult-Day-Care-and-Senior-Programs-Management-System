;; Adult Day Care Communication Hub Contract
;; Facilitates secure communication between families, staff, and healthcare providers

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-MESSAGE-NOT-FOUND (err u501))
(define-constant ERR-REPORT-NOT-FOUND (err u502))
(define-constant ERR-INVALID-RECIPIENT (err u503))
(define-constant ERR-NOTIFICATION-NOT-FOUND (err u504))

;; Data Variables
(define-data-var message-counter uint u0)
(define-data-var report-counter uint u0)
(define-data-var notification-counter uint u0)

;; Data Maps
(define-map messages
  { message-id: uint }
  {
    sender: principal,
    recipient: principal,
    participant-id: uint,
    subject: (string-ascii 200),
    content: (string-ascii 1000),
    message-type: (string-ascii 50),
    priority: (string-ascii 20),
    timestamp: uint,
    read: bool,
    archived: bool
  }
)

(define-map daily-reports
  { report-id: uint }
  {
    participant-id: uint,
    report-date: uint,
    activities-participated: (list 10 uint),
    meals-consumed: (string-ascii 200),
    mood-rating: uint,
    health-notes: (string-ascii 500),
    behavioral-notes: (string-ascii 500),
    medication-administered: (list 5 uint),
    incidents: (string-ascii 500),
    generated-by: principal,
    shared-with-family: bool
  }
)

(define-map progress-reports
  { report-id: uint }
  {
    participant-id: uint,
    reporting-period-start: uint,
    reporting-period-end: uint,
    goals-achieved: (list 10 (string-ascii 200)),
    areas-of-improvement: (list 5 (string-ascii 200)),
    recommendations: (string-ascii 1000),
    next-period-goals: (list 10 (string-ascii 200)),
    generated-by: principal,
    approved-by: principal
  }
)

(define-map notifications
  { notification-id: uint }
  {
    recipient: principal,
    participant-id: uint,
    notification-type: (string-ascii 50),
    title: (string-ascii 200),
    content: (string-ascii 500),
    priority: (string-ascii 20),
    timestamp: uint,
    read: bool,
    action-required: bool
  }
)

(define-map family-contacts
  { participant-id: uint }
  {
    primary-contact: principal,
    secondary-contact: principal,
    emergency-contact: principal,
    preferred-communication: (string-ascii 50),
    notification-preferences: (list 10 (string-ascii 50))
  }
)

(define-map authorized-staff principal bool)
(define-map family-members principal (list 10 uint))

;; Authorization Functions
(define-public (add-staff (staff principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (ok (map-set authorized-staff staff true))
  )
)

(define-public (register-family-member (family-member principal) (participant-ids (list 10 uint)))
  (begin
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)
    (ok (map-set family-members family-member participant-ids))
  )
)

(define-private (is-authorized)
  (or
    (is-eq tx-sender CONTRACT-OWNER)
    (default-to false (map-get? authorized-staff tx-sender))
  )
)

(define-private (is-family-member (participant-id uint))
  (let
    (
      (participant-list (default-to (list) (map-get? family-members tx-sender)))
    )
    (is-some (index-of participant-list participant-id))
  )
)

;; Messaging Functions
(define-public (send-message
  (recipient principal)
  (participant-id uint)
  (subject (string-ascii 200))
  (content (string-ascii 1000))
  (message-type (string-ascii 50))
  (priority (string-ascii 20))
)
  (let
    (
      (message-id (+ (var-get message-counter) u1))
    )
    (asserts! (or (is-authorized) (is-family-member participant-id)) ERR-NOT-AUTHORIZED)

    (map-set messages
      { message-id: message-id }
      {
        sender: tx-sender,
        recipient: recipient,
        participant-id: participant-id,
        subject: subject,
        content: content,
        message-type: message-type,
        priority: priority,
        timestamp: block-height,
        read: false,
        archived: false
      }
    )
    (var-set message-counter message-id)
    (ok message-id)
  )
)

(define-public (mark-message-read (message-id uint))
  (let
    (
      (message (unwrap! (map-get? messages { message-id: message-id }) ERR-MESSAGE-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get recipient message)) ERR-NOT-AUTHORIZED)

    (map-set messages
      { message-id: message-id }
      (merge message { read: true })
    )
    (ok true)
  )
)

;; Reporting Functions
(define-public (create-daily-report
  (participant-id uint)
  (activities-participated (list 10 uint))
  (meals-consumed (string-ascii 200))
  (mood-rating uint)
  (health-notes (string-ascii 500))
  (behavioral-notes (string-ascii 500))
  (medication-administered (list 5 uint))
  (incidents (string-ascii 500))
)
  (let
    (
      (report-id (+ (var-get report-counter) u1))
    )
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)

    (map-set daily-reports
      { report-id: report-id }
      {
        participant-id: participant-id,
        report-date: block-height,
        activities-participated: activities-participated,
        meals-consumed: meals-consumed,
        mood-rating: mood-rating,
        health-notes: health-notes,
        behavioral-notes: behavioral-notes,
        medication-administered: medication-administered,
        incidents: incidents,
        generated-by: tx-sender,
        shared-with-family: false
      }
    )
    (var-set report-counter report-id)
    (ok report-id)
  )
)

(define-public (share-daily-report-with-family (report-id uint))
  (let
    (
      (report (unwrap! (map-get? daily-reports { report-id: report-id }) ERR-REPORT-NOT-FOUND))
    )
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)

    (map-set daily-reports
      { report-id: report-id }
      (merge report { shared-with-family: true })
    )
    (ok true)
  )
)

;; Notification Functions
(define-public (create-notification
  (recipient principal)
  (participant-id uint)
  (notification-type (string-ascii 50))
  (title (string-ascii 200))
  (content (string-ascii 500))
  (priority (string-ascii 20))
  (action-required bool)
)
  (let
    (
      (notification-id (+ (var-get notification-counter) u1))
    )
    (asserts! (is-authorized) ERR-NOT-AUTHORIZED)

    (map-set notifications
      { notification-id: notification-id }
      {
        recipient: recipient,
        participant-id: participant-id,
        notification-type: notification-type,
        title: title,
        content: content,
        priority: priority,
        timestamp: block-height,
        read: false,
        action-required: action-required
      }
    )
    (var-set notification-counter notification-id)
    (ok notification-id)
  )
)

;; Read-only Functions
(define-read-only (get-message (message-id uint))
  (map-get? messages { message-id: message-id })
)

(define-read-only (get-daily-report (report-id uint))
  (map-get? daily-reports { report-id: report-id })
)

(define-read-only (get-notification (notification-id uint))
  (map-get? notifications { notification-id: notification-id })
)

(define-read-only (get-unread-message-count (recipient principal))
  (fold count-unread-messages (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) u0)
)

(define-private (count-unread-messages (message-id uint) (count uint))
  (let
    (
      (message (map-get? messages { message-id: message-id }))
    )
    (match message
      message-data (if (and (is-eq (get recipient message-data) tx-sender) (not (get read message-data)))
                     (+ count u1)
                     count)
      count
    )
  )
)

(define-read-only (get-family-contacts (participant-id uint))
  (map-get? family-contacts { participant-id: participant-id })
)
