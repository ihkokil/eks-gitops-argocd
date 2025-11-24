package main

import (
	"encoding/json"
	"fmt"
	"log"
	"net/http"
	"os"
)

type RootResponse struct {
	Status   string `json:"status"`
	Env      string `json:"env"`
	Version  string `json:"version"`
	Hostname string `json:"hostname"`
}

type HealthResponse struct {
	Healthy bool `json:"healthy"`
}

type ReadyResponse struct {
	Ready bool `json:"ready"`
}

func getEnvOrDefault(key, fallback string) string {
	if val := os.Getenv(key); val != "" {
		return val
	}
	return fallback
}

func main() {
	env := getEnvOrDefault("ENV", "development")
	version := getEnvOrDefault("VERSION", "1.0.0")
	hostname, err := os.Hostname()
	if err != nil {
		hostname = "unknown"
	}

	http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/" {
			http.NotFound(w, r)
			return
		}
		resp := RootResponse{
			Status:   "ok",
			Env:      env,
			Version:  version,
			Hostname: hostname,
		}
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(resp)
	})

	http.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		resp := HealthResponse{Healthy: true}
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(resp)
	})

	http.HandleFunc("/ready", func(w http.ResponseWriter, r *http.Request) {
		resp := ReadyResponse{Ready: true}
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusOK)
		json.NewEncoder(w).Encode(resp)
	})

	port := getEnvOrDefault("PORT", "8080")
	log.Printf("Starting myapp HTTP server on :%s (env=%s, version=%s)...", port, env, version)
	if err := http.ListenAndServe(fmt.Sprintf(":%s", port), nil); err != nil {
		log.Fatalf("Server failed to start: %v", err)
	}
}
