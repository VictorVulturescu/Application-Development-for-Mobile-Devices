// Local echo server for ADMD Lab 6. Run from this directory with go run .
package main

import (
	"log"
	"net/http"

	"github.com/gorilla/websocket"
)

var upgrader = websocket.Upgrader{}

func echo(w http.ResponseWriter, r *http.Request) {
	conn, err := upgrader.Upgrade(w, r, nil)
	if err != nil {
		log.Printf("upgrade failed: %v", err)
		return
	}
	log.Printf("connected: %s", r.RemoteAddr)
	defer func() {
		conn.Close()
		log.Printf("disconnected: %s", r.RemoteAddr)
	}()
	conn.SetReadLimit(64 * 1024)
	for {
		messageType, message, err := conn.ReadMessage()
		if err != nil {
			log.Printf("connection ended: %v", err)
			return
		}
		log.Printf("received from %s: %q", r.RemoteAddr, message)
		if err := conn.WriteMessage(messageType, message); err != nil {
			log.Printf("echo failed: %v", err)
			return
		}
		log.Printf("echoed to %s: %q", r.RemoteAddr, message)
	}
}

func main() {
	http.HandleFunc("/echo", echo)
	log.Print("Echo server listening on :8080/echo (Ctrl+C to stop)")
	log.Fatal(http.ListenAndServe(":8080", nil))
}
