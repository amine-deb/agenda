package models

import (
	"time"

	"github.com/google/uuid"
)

// ─── User ─────────────────────────────────────────────────────────────────────

type User struct {
	ID           uuid.UUID  `db:"id"            json:"id"`
	Name         string     `db:"name"          json:"name"`
	Email        string     `db:"email"         json:"email"`
	PasswordHash string     `db:"password_hash" json:"-"`
	AvatarURL    string     `db:"avatar_url"    json:"avatar_url"`
	CreatedAt    time.Time  `db:"created_at"    json:"created_at"`
	UpdatedAt    time.Time  `db:"updated_at"    json:"updated_at"`
	DeletedAt    *time.Time `db:"deleted_at"    json:"-"`
}

type RegisterRequest struct {
	Name     string `json:"name"     binding:"required,min=2,max=100"`
	Email    string `json:"email"    binding:"required,email"`
	Password string `json:"password" binding:"required,min=8"`
}

type LoginRequest struct {
	Email    string `json:"email"    binding:"required,email"`
	Password string `json:"password" binding:"required"`
}

type AuthResponse struct {
	Token string `json:"token"`
	User  User   `json:"user"`
}

// ─── Event ────────────────────────────────────────────────────────────────────

type RecurrenceRule string

const (
	RecurrenceNone    RecurrenceRule = "none"
	RecurrenceDaily   RecurrenceRule = "daily"
	RecurrenceWeekly  RecurrenceRule = "weekly"
	RecurrenceMonthly RecurrenceRule = "monthly"
	RecurrenceYearly  RecurrenceRule = "yearly"
)

type EventPriority string

const (
	PriorityLow    EventPriority = "low"
	PriorityMedium EventPriority = "medium"
	PriorityHigh   EventPriority = "high"
)

type Event struct {
	ID             uuid.UUID      `db:"id"              json:"id"`
	UserID         uuid.UUID      `db:"user_id"         json:"user_id"`
	Title          string         `db:"title"           json:"title"`
	Description    string         `db:"description"     json:"description"`
	Location       string         `db:"location"        json:"location"`
	Color          string         `db:"color"           json:"color"`
	Priority       EventPriority  `db:"priority"        json:"priority"`
	StartAt        time.Time      `db:"start_at"        json:"start_at"`
	EndAt          time.Time      `db:"end_at"          json:"end_at"`
	AllDay         bool           `db:"all_day"         json:"all_day"`
	Recurrence     RecurrenceRule `db:"recurrence"      json:"recurrence"`
	RecurrenceEnd  *time.Time     `db:"recurrence_end"  json:"recurrence_end,omitempty"`
	ReminderMin    int            `db:"reminder_min"    json:"reminder_min"`
	Tags           []string       `db:"tags"            json:"tags"`
	CreatedAt      time.Time      `db:"created_at"      json:"created_at"`
	UpdatedAt      time.Time      `db:"updated_at"      json:"updated_at"`
	DeletedAt      *time.Time     `db:"deleted_at"      json:"-"`
}

type CreateEventRequest struct {
	Title         string         `json:"title"          binding:"required,min=1,max=255"`
	Description   string         `json:"description"`
	Location      string         `json:"location"`
	Color         string         `json:"color"`
	Priority      EventPriority  `json:"priority"`
	StartAt       time.Time      `json:"start_at"       binding:"required"`
	EndAt         time.Time      `json:"end_at"         binding:"required"`
	AllDay        bool           `json:"all_day"`
	Recurrence    RecurrenceRule `json:"recurrence"`
	RecurrenceEnd *time.Time     `json:"recurrence_end"`
	ReminderMin   int            `json:"reminder_min"`
	Tags          []string       `json:"tags"`
}

type UpdateEventRequest struct {
	Title         *string        `json:"title"`
	Description   *string        `json:"description"`
	Location      *string        `json:"location"`
	Color         *string        `json:"color"`
	Priority      *EventPriority `json:"priority"`
	StartAt       *time.Time     `json:"start_at"`
	EndAt         *time.Time     `json:"end_at"`
	AllDay        *bool          `json:"all_day"`
	Recurrence    *RecurrenceRule `json:"recurrence"`
	RecurrenceEnd *time.Time     `json:"recurrence_end"`
	ReminderMin   *int           `json:"reminder_min"`
	Tags          []string       `json:"tags"`
}

type EventFilter struct {
	From     *time.Time
	To       *time.Time
	Tags     []string
	Priority *EventPriority
	Search   string
	Page     int
	Limit    int
}

// ─── Calendar ─────────────────────────────────────────────────────────────────

type Calendar struct {
	ID          uuid.UUID  `db:"id"          json:"id"`
	UserID      uuid.UUID  `db:"user_id"     json:"user_id"`
	Name        string     `db:"name"        json:"name"`
	Description string     `db:"description" json:"description"`
	Color       string     `db:"color"       json:"color"`
	IsDefault   bool       `db:"is_default"  json:"is_default"`
	CreatedAt   time.Time  `db:"created_at"  json:"created_at"`
	UpdatedAt   time.Time  `db:"updated_at"  json:"updated_at"`
}

// ─── Pagination ───────────────────────────────────────────────────────────────

type PaginatedResponse struct {
	Data       interface{} `json:"data"`
	Page       int         `json:"page"`
	Limit      int         `json:"limit"`
	Total      int64       `json:"total"`
	TotalPages int         `json:"total_pages"`
}
