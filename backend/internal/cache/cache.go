package cache

import (
	"encoding/json"
	"fmt"
	"time"

	"github.com/bradfitz/gomemcache/memcache"
)

const (
	DefaultTTL  = 5 * time.Minute
	ShortTTL    = 1 * time.Minute
	LongTTL     = 30 * time.Minute
)

// Cache wraps a memcache client with helper methods.
type Cache struct {
	client *memcache.Client
}

// New creates a new Cache connected to the given server address.
func New(addr string) *Cache {
	client := memcache.New(addr)
	client.Timeout = 500 * time.Millisecond
	client.MaxIdleConns = 100
	return &Cache{client: client}
}

// Ping checks connectivity to the memcached server.
func (c *Cache) Ping() error {
	return c.client.Ping()
}

// Set stores a JSON-serialised value with the given TTL.
func (c *Cache) Set(key string, value interface{}, ttl time.Duration) error {
	data, err := json.Marshal(value)
	if err != nil {
		return fmt.Errorf("cache marshal: %w", err)
	}
	return c.client.Set(&memcache.Item{
		Key:        sanitiseKey(key),
		Value:      data,
		Expiration: int32(ttl.Seconds()),
	})
}

// Get retrieves and JSON-deserialises a cached value.
// Returns ErrCacheMiss if the key is absent.
func (c *Cache) Get(key string, dest interface{}) error {
	item, err := c.client.Get(sanitiseKey(key))
	if err == memcache.ErrCacheMiss {
		return ErrCacheMiss
	}
	if err != nil {
		return fmt.Errorf("cache get: %w", err)
	}
	if err := json.Unmarshal(item.Value, dest); err != nil {
		return fmt.Errorf("cache unmarshal: %w", err)
	}
	return nil
}

// Delete removes a key from the cache (idempotent).
func (c *Cache) Delete(key string) error {
	err := c.client.Delete(sanitiseKey(key))
	if err == memcache.ErrCacheMiss {
		return nil
	}
	return err
}

// DeletePattern deletes all keys that were stored with keys matching the prefix.
// Note: memcache has no native scan; use this when you track keys by pattern externally.
func (c *Cache) DeleteMulti(keys []string) error {
	for _, k := range keys {
		if err := c.Delete(k); err != nil {
			return err
		}
	}
	return nil
}

// ─── Key Helpers ──────────────────────────────────────────────────────────────

func UserKey(userID string) string       { return "user:" + userID }
func EventKey(eventID string) string     { return "event:" + eventID }
func EventListKey(userID string) string  { return "events:list:" + userID }

// sanitiseKey replaces spaces with underscores (memcache requirement).
func sanitiseKey(k string) string {
	out := make([]byte, len(k))
	for i := range k {
		if k[i] == ' ' {
			out[i] = '_'
		} else {
			out[i] = k[i]
		}
	}
	return string(out)
}

// ─── Sentinel Errors ──────────────────────────────────────────────────────────

type CacheMissError struct{}

func (e CacheMissError) Error() string { return "cache miss" }

var ErrCacheMiss = CacheMissError{}
