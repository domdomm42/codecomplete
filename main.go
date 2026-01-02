package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net/http"
	"os"

	"github.com/joho/godotenv"
)

type ChatMessage struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

type ChatRequest struct {
	Model    string        `json:"model"`
	Messages []ChatMessage `json:"messages"`
}

type completionContext struct {
	Filename       string
	Language       string
	FileContent    string
	CursorPosition int
}

type ChatCompletion struct {
	ID      string   `json:"id"`
	Model   string   `json:"model"`
	Choices []Choice `json:"choices"`
	// everything else is simply ignored
}

type Choice struct {
	Message Message `json:"message"`
}

type Message struct {
	Role    string `json:"role"`
	Content string `json:"content"`
}

func main() {
	http.HandleFunc("/complete", handleComplete)
	fmt.Println("server is running on port 8000")
	http.ListenAndServe(":8000", nil)
}

func handleComplete(w http.ResponseWriter, r *http.Request) {
	posturl := "https://api.groq.com/openai/v1/chat/completions"
	err := godotenv.Load(".env")
	if err != nil {
		log.Fatal("Failed to load the env variables", err)
	}

	aiAPI := os.Getenv("GROQ_API_KEY")

	log.Print("Api key is", aiAPI)

	// Read and parse request body
	var ctx completionContext
	if err := json.NewDecoder(r.Body).Decode(&ctx); err != nil {
		http.Error(w, "Invalid request body", http.StatusBadRequest)
		log.Printf("Failed to decode request: %v", err)
		return
	}
	defer r.Body.Close()

	data := ChatRequest{
		Model: "llama-3.3-70b-versatile",
		Messages: []ChatMessage{
			{
				Role:    "user",
				Content: buildPrompt(ctx),
			},
		},
	}

	jsonData, err := json.Marshal(data)
	if err != nil {
		log.Fatal("Failed at formating data to json", err)
	}

	req, err := http.NewRequest("POST", posturl, bytes.NewReader(jsonData))
	if err != nil {
		log.Fatal("Failed at setting up the post request", err)
	}

	req.Header.Set("Content-Type", "application/json")
	Bearer := "Bearer " + aiAPI
	req.Header.Set("Authorization", Bearer)

	client := http.Client{}
	res, err := client.Do(req)
	if err != nil {
		log.Fatal("Failed at sending the post request", err)
	}

	resBody, err := io.ReadAll(res.Body)
	if err != nil {
		log.Fatal("impossible to read all res body", err)
	}

	var unmarshalledResponse ChatCompletion
	unmarshalError := json.Unmarshal(resBody, &unmarshalledResponse)

	if unmarshalError != nil {
		log.Fatal("Theres an error unmarshalling the response", unmarshalledResponse)
	}

	msg := unmarshalledResponse.Choices[0].Message.Content

	w.Header().Set("Content-Type", "application/json ")
	json.NewEncoder(w).Encode(msg)

	fmt.Println("msg", msg)
	defer res.Body.Close()
}

func buildPrompt(req completionContext) string {
	prefix := req.FileContent[:req.CursorPosition]
	suffix := req.FileContent[req.CursorPosition:]

	return fmt.Sprintf(`You are a code completion assistant. Complete the code at <CURSOR>

Language: %s
Filename: %s
		

%s<CURSOR>%s

Rules:
- Return ONLY the code that replaces <CURSOR>
- No markdown, no backticks, no explanation
- Match the existing style and indentation`,
		req.Language,
		req.Filename,
		prefix,
		suffix,
	)
}
