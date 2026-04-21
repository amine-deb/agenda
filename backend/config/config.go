package config

import (
	"fmt"
	"os"
	"strconv"
)

// Config holds all application configuration.
type Config struct {
	AppEnv   string
	HTTPPort string

	// Database
	DBHost     string
	DBPort     string
	DBName     string
	DBUser     string
	DBPassword string
	DBSSLMode  string

	// Cache
	MemcachedHost string
	MemcachedPort string

	// Auth
	JWTSecret string

	// CORS
	CORSOrigins string
}

// Load reads config from environment variables.
func Load() *Config {
	return &Config{
		AppEnv:        getEnv("APP_ENV", "development"),
		HTTPPort:      getEnv("HTTP_PORT", "8080"),
		DBHost:        getEnv("POSTGRES_HOST", "localhost"),
		DBPort:        getEnv("POSTGRES_PORT", "5432"),
		DBName:        getEnv("POSTGRES_DB", "agenda"),
		DBUser:        getEnv("POSTGRES_USER", "agenda_user"),
		DBPassword:    getEnv("POSTGRES_PASSWORD", "agenda_secret"),
		DBSSLMode:     getEnv("POSTGRES_SSLMODE", "disable"),
		MemcachedHost: getEnv("MEMCACHED_HOST", "localhost"),
		MemcachedPort: getEnv("MEMCACHED_PORT", "11211"),
		JWTSecret:     getEnv("JWT_SECRET", "change_me"),
		CORSOrigins:   getEnv("CORS_ORIGINS", "http://localhost:3000"),
	}
}

// DSN returns the PostgreSQL connection string.
func (c *Config) DSN() string {
	return fmt.Sprintf(
		"host=%s port=%s user=%s password=%s dbname=%s sslmode=%s",
		c.DBHost, c.DBPort, c.DBUser, c.DBPassword, c.DBName, c.DBSSLMode,
	)
}

// MemcachedAddr returns host:port for the memcached server.
func (c *Config) MemcachedAddr() string {
	return fmt.Sprintf("%s:%s", c.MemcachedHost, c.MemcachedPort)
}

// IsProduction returns true when running in production mode.
func (c *Config) IsProduction() bool {
	return c.AppEnv == "production"
}

func getEnv(key, fallback string) string {
	if v, ok := os.LookupEnv(key); ok {
		return v
	}
	return fallback
}

func getEnvInt(key string, fallback int) int {
	if v, ok := os.LookupEnv(key); ok {
		if i, err := strconv.Atoi(v); err == nil {
			return i
		}
	}
	return fallback
}
