package main

import (
	"crypto/subtle"
	"crypto/tls"
	"errors"
	"log"
	"net/http"
	"net/http/httputil"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"time"
)

func main() {
	directory, address := os.Args[1], os.Args[2]
	token, err := os.ReadFile(filepath.Join(directory, "route"))
	if err != nil {
		log.Fatal(err)
	}
	backend, err := url.Parse("http://127.0.0.1:55321")
	if err != nil {
		log.Fatal(err)
	}
	proxy := httputil.NewSingleHostReverseProxy(backend)
	handler := http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		segment, remaining, ok := strings.Cut(strings.TrimPrefix(r.URL.Path, "/"), "/")
		if !ok || subtle.ConstantTimeCompare([]byte(segment), token) != 1 {
			http.NotFound(w, r)
			return
		}
		switch strings.SplitN(remaining, "/", 2)[0] {
		case "auth", "rest", "realtime", "functions", "storage":
			r.URL.Path = "/" + remaining
			r.URL.RawPath = ""
			r.Host = backend.Host
			proxy.ServeHTTP(w, r)
		default:
			http.NotFound(w, r)
		}
	})
	server := &http.Server{
		Addr:              address,
		Handler:           handler,
		ReadHeaderTimeout: 5 * time.Second,
		TLSConfig:         &tls.Config{MinVersion: tls.VersionTLS12},
	}
	log.Print("Private Taallam relay listening on ", address)
	err = server.ListenAndServeTLS(filepath.Join(directory, "tls.pem"), filepath.Join(directory, "tls.key"))
	if !errors.Is(err, http.ErrServerClosed) {
		log.Fatal(err)
	}
}
