package repository

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/google/uuid"
	"github.com/jmoiron/sqlx"
	"github.com/lib/pq"
	"github.com/yourusername/agenda/internal/models"
)

var ErrNotFound = errors.New("record not found")
var ErrDuplicate = errors.New("duplicate record")

// ─── User Repository ──────────────────────────────────────────────────────────

type UserRepository struct{ db *sqlx.DB }

func NewUserRepository(db *sqlx.DB) *UserRepository { return &UserRepository{db: db} }

func (r *UserRepository) Create(ctx context.Context, u *models.User) error {
	query := `
		INSERT INTO users (id, name, email, password_hash, avatar_url, created_at, updated_at)
		VALUES (:id, :name, :email, :password_hash, :avatar_url, :created_at, :updated_at)`
	_, err := r.db.NamedExecContext(ctx, query, u)
	if pgErr, ok := err.(*pq.Error); ok && pgErr.Code == "23505" {
		return ErrDuplicate
	}
	return err
}

func (r *UserRepository) FindByEmail(ctx context.Context, email string) (*models.User, error) {
	var u models.User
	err := r.db.GetContext(ctx, &u, `SELECT * FROM users WHERE email=$1 AND deleted_at IS NULL`, email)
	if errors.Is(err, sql.ErrNoRows) {
		return nil, ErrNotFound
	}
	return &u, err
}

func (r *UserRepository) FindByID(ctx context.Context, id uuid.UUID) (*models.User, error) {
	var u models.User
	err := r.db.GetContext(ctx, &u, `SELECT * FROM users WHERE id=$1 AND deleted_at IS NULL`, id)
	if errors.Is(err, sql.ErrNoRows) {
		return nil, ErrNotFound
	}
	return &u, err
}

func (r *UserRepository) Update(ctx context.Context, u *models.User) error {
	u.UpdatedAt = time.Now()
	_, err := r.db.NamedExecContext(ctx, `
		UPDATE users SET name=:name, avatar_url=:avatar_url, updated_at=:updated_at
		WHERE id=:id`, u)
	return err
}

// ─── Event Repository ─────────────────────────────────────────────────────────

type EventRepository struct{ db *sqlx.DB }

func NewEventRepository(db *sqlx.DB) *EventRepository { return &EventRepository{db: db} }

func (r *EventRepository) Create(ctx context.Context, e *models.Event) error {
	query := `
		INSERT INTO events
		  (id,user_id,title,description,location,color,priority,
		   start_at,end_at,all_day,recurrence,recurrence_end,reminder_min,tags,created_at,updated_at)
		VALUES
		  (:id,:user_id,:title,:description,:location,:color,:priority,
		   :start_at,:end_at,:all_day,:recurrence,:recurrence_end,:reminder_min,:tags,:created_at,:updated_at)`
	_, err := r.db.NamedExecContext(ctx, query, e)
	return err
}

func (r *EventRepository) FindByID(ctx context.Context, id uuid.UUID, userID uuid.UUID) (*models.Event, error) {
	var e models.Event
	err := r.db.GetContext(ctx, &e,
		`SELECT * FROM events WHERE id=$1 AND user_id=$2 AND deleted_at IS NULL`, id, userID)
	if errors.Is(err, sql.ErrNoRows) {
		return nil, ErrNotFound
	}
	return &e, err
}

func (r *EventRepository) List(ctx context.Context, userID uuid.UUID, f models.EventFilter) ([]models.Event, int64, error) {
	conds := []string{"user_id = $1", "deleted_at IS NULL"}
	args := []interface{}{userID}
	idx := 2

	if f.From != nil {
		conds = append(conds, fmt.Sprintf("start_at >= $%d", idx))
		args = append(args, *f.From)
		idx++
	}
	if f.To != nil {
		conds = append(conds, fmt.Sprintf("end_at <= $%d", idx))
		args = append(args, *f.To)
		idx++
	}
	if f.Search != "" {
		conds = append(conds, fmt.Sprintf("(title ILIKE $%d OR description ILIKE $%d)", idx, idx))
		args = append(args, "%"+f.Search+"%")
		idx++
	}
	if f.Priority != nil {
		conds = append(conds, fmt.Sprintf("priority = $%d", idx))
		args = append(args, *f.Priority)
		idx++
	}

	where := "WHERE " + strings.Join(conds, " AND ")

	var total int64
	countQ := "SELECT COUNT(*) FROM events " + where
	if err := r.db.GetContext(ctx, &total, countQ, args...); err != nil {
		return nil, 0, err
	}

	limit := f.Limit
	if limit <= 0 {
		limit = 50
	}
	page := f.Page
	if page <= 0 {
		page = 1
	}
	offset := (page - 1) * limit

	dataQ := fmt.Sprintf(`SELECT * FROM events %s ORDER BY start_at ASC LIMIT $%d OFFSET $%d`,
		where, idx, idx+1)
	args = append(args, limit, offset)

	var events []models.Event
	if err := r.db.SelectContext(ctx, &events, dataQ, args...); err != nil {
		return nil, 0, err
	}
	return events, total, nil
}

func (r *EventRepository) Update(ctx context.Context, e *models.Event) error {
	e.UpdatedAt = time.Now()
	_, err := r.db.NamedExecContext(ctx, `
		UPDATE events SET
		  title=:title, description=:description, location=:location, color=:color,
		  priority=:priority, start_at=:start_at, end_at=:end_at, all_day=:all_day,
		  recurrence=:recurrence, recurrence_end=:recurrence_end, reminder_min=:reminder_min,
		  tags=:tags, updated_at=:updated_at
		WHERE id=:id AND user_id=:user_id`, e)
	return err
}

func (r *EventRepository) Delete(ctx context.Context, id uuid.UUID, userID uuid.UUID) error {
	now := time.Now()
	res, err := r.db.ExecContext(ctx,
		`UPDATE events SET deleted_at=$1 WHERE id=$2 AND user_id=$3 AND deleted_at IS NULL`,
		now, id, userID)
	if err != nil {
		return err
	}
	rows, _ := res.RowsAffected()
	if rows == 0 {
		return ErrNotFound
	}
	return nil
}
