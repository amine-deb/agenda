package handlers

import (
	"errors"
	"math"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"github.com/yourusername/agenda/internal/cache"
	"github.com/yourusername/agenda/internal/middleware"
	"github.com/yourusername/agenda/internal/models"
	"github.com/yourusername/agenda/internal/repository"
	"golang.org/x/crypto/bcrypt"
)

// ─── Auth Handler ─────────────────────────────────────────────────────────────

type AuthHandler struct {
	users     *repository.UserRepository
	cache     *cache.Cache
	jwtSecret string
}

func NewAuthHandler(u *repository.UserRepository, c *cache.Cache, secret string) *AuthHandler {
	return &AuthHandler{users: u, cache: c, jwtSecret: secret}
}

func (h *AuthHandler) Register(c *gin.Context) {
	var req models.RegisterRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "could not hash password"})
		return
	}

	user := &models.User{
		ID:           uuid.New(),
		Name:         req.Name,
		Email:        req.Email,
		PasswordHash: string(hash),
		CreatedAt:    time.Now(),
		UpdatedAt:    time.Now(),
	}

	if err := h.users.Create(c.Request.Context(), user); err != nil {
		if errors.Is(err, repository.ErrDuplicate) {
			c.JSON(http.StatusConflict, gin.H{"error": "email already registered"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": "could not create user"})
		return
	}

	token, err := middleware.GenerateToken(user.ID, h.jwtSecret, 72*time.Hour)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "could not generate token"})
		return
	}
	c.JSON(http.StatusCreated, models.AuthResponse{Token: token, User: *user})
}

func (h *AuthHandler) Login(c *gin.Context) {
	var req models.LoginRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	user, err := h.users.FindByEmail(c.Request.Context(), req.Email)
	if err != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "invalid credentials"})
		return
	}

	if err := bcrypt.CompareHashAndPassword([]byte(user.PasswordHash), []byte(req.Password)); err != nil {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "invalid credentials"})
		return
	}

	token, err := middleware.GenerateToken(user.ID, h.jwtSecret, 72*time.Hour)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "could not generate token"})
		return
	}
	c.JSON(http.StatusOK, models.AuthResponse{Token: token, User: *user})
}

func (h *AuthHandler) Me(c *gin.Context) {
	userID := middleware.GetUserID(c)

	var user models.User
	cacheKey := cache.UserKey(userID.String())
	if err := h.cache.Get(cacheKey, &user); err == nil {
		c.JSON(http.StatusOK, user)
		return
	}

	u, err := h.users.FindByID(c.Request.Context(), userID)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "user not found"})
		return
	}
	_ = h.cache.Set(cacheKey, *u, cache.ShortTTL)
	c.JSON(http.StatusOK, u)
}

// ─── Event Handler ────────────────────────────────────────────────────────────

type EventHandler struct {
	events *repository.EventRepository
	cache  *cache.Cache
}

func NewEventHandler(e *repository.EventRepository, c *cache.Cache) *EventHandler {
	return &EventHandler{events: e, cache: c}
}

func (h *EventHandler) Create(c *gin.Context) {
	userID := middleware.GetUserID(c)
	var req models.CreateEventRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}
	if req.EndAt.Before(req.StartAt) {
		c.JSON(http.StatusBadRequest, gin.H{"error": "end_at must be after start_at"})
		return
	}

	recurrence := req.Recurrence
	if recurrence == "" {
		recurrence = models.RecurrenceNone
	}
	priority := req.Priority
	if priority == "" {
		priority = models.PriorityMedium
	}

	event := &models.Event{
		ID:            uuid.New(),
		UserID:        userID,
		Title:         req.Title,
		Description:   req.Description,
		Location:      req.Location,
		Color:         req.Color,
		Priority:      priority,
		StartAt:       req.StartAt,
		EndAt:         req.EndAt,
		AllDay:        req.AllDay,
		Recurrence:    recurrence,
		RecurrenceEnd: req.RecurrenceEnd,
		ReminderMin:   req.ReminderMin,
		Tags:          req.Tags,
		CreatedAt:     time.Now(),
		UpdatedAt:     time.Now(),
	}
	if event.Tags == nil {
		event.Tags = []string{}
	}

	if err := h.events.Create(c.Request.Context(), event); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "could not create event"})
		return
	}

	_ = h.cache.Delete(cache.EventListKey(userID.String()))
	c.JSON(http.StatusCreated, event)
}

func (h *EventHandler) List(c *gin.Context) {
	userID := middleware.GetUserID(c)

	filter := models.EventFilter{Page: 1, Limit: 50}
	if from := c.Query("from"); from != "" {
		t, _ := time.Parse(time.RFC3339, from)
		filter.From = &t
	}
	if to := c.Query("to"); to != "" {
		t, _ := time.Parse(time.RFC3339, to)
		filter.To = &t
	}
	if s := c.Query("search"); s != "" {
		filter.Search = s
	}
	if p := c.Query("priority"); p != "" {
		pr := models.EventPriority(p)
		filter.Priority = &pr
	}

	events, total, err := h.events.List(c.Request.Context(), userID, filter)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "could not list events"})
		return
	}

	c.JSON(http.StatusOK, models.PaginatedResponse{
		Data:       events,
		Page:       filter.Page,
		Limit:      filter.Limit,
		Total:      total,
		TotalPages: int(math.Ceil(float64(total) / float64(filter.Limit))),
	})
}

func (h *EventHandler) Get(c *gin.Context) {
	userID := middleware.GetUserID(c)
	eventID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid event id"})
		return
	}

	var event models.Event
	cacheKey := cache.EventKey(eventID.String())
	if err := h.cache.Get(cacheKey, &event); err == nil {
		c.JSON(http.StatusOK, event)
		return
	}

	e, err := h.events.FindByID(c.Request.Context(), eventID, userID)
	if err != nil {
		if errors.Is(err, repository.ErrNotFound) {
			c.JSON(http.StatusNotFound, gin.H{"error": "event not found"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": "could not retrieve event"})
		return
	}
	_ = h.cache.Set(cacheKey, *e, cache.DefaultTTL)
	c.JSON(http.StatusOK, e)
}

func (h *EventHandler) Update(c *gin.Context) {
	userID := middleware.GetUserID(c)
	eventID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid event id"})
		return
	}

	e, err := h.events.FindByID(c.Request.Context(), eventID, userID)
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "event not found"})
		return
	}

	var req models.UpdateEventRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	if req.Title != nil {
		e.Title = *req.Title
	}
	if req.Description != nil {
		e.Description = *req.Description
	}
	if req.Location != nil {
		e.Location = *req.Location
	}
	if req.Color != nil {
		e.Color = *req.Color
	}
	if req.Priority != nil {
		e.Priority = *req.Priority
	}
	if req.StartAt != nil {
		e.StartAt = *req.StartAt
	}
	if req.EndAt != nil {
		e.EndAt = *req.EndAt
	}
	if req.AllDay != nil {
		e.AllDay = *req.AllDay
	}
	if req.Recurrence != nil {
		e.Recurrence = *req.Recurrence
	}
	if req.RecurrenceEnd != nil {
		e.RecurrenceEnd = req.RecurrenceEnd
	}
	if req.ReminderMin != nil {
		e.ReminderMin = *req.ReminderMin
	}
	if req.Tags != nil {
		e.Tags = req.Tags
	}

	if err := h.events.Update(c.Request.Context(), e); err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "could not update event"})
		return
	}

	_ = h.cache.Delete(cache.EventKey(eventID.String()))
	_ = h.cache.Delete(cache.EventListKey(userID.String()))
	c.JSON(http.StatusOK, e)
}

func (h *EventHandler) Delete(c *gin.Context) {
	userID := middleware.GetUserID(c)
	eventID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "invalid event id"})
		return
	}

	if err := h.events.Delete(c.Request.Context(), eventID, userID); err != nil {
		if errors.Is(err, repository.ErrNotFound) {
			c.JSON(http.StatusNotFound, gin.H{"error": "event not found"})
			return
		}
		c.JSON(http.StatusInternalServerError, gin.H{"error": "could not delete event"})
		return
	}

	_ = h.cache.Delete(cache.EventKey(eventID.String()))
	_ = h.cache.Delete(cache.EventListKey(userID.String()))
	c.JSON(http.StatusNoContent, nil)
}
